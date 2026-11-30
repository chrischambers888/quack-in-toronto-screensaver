import ScreenSaver
import AppKit
import QuartzCore
import Metal
import CoreText
import os

/// The Metal proof of concept. It draws every frame itself, so, unlike the layer-based saver,
/// it must be certain to stop. Four separate things each stop it:
///
///  1. the host calling `stopAnimation()` (the System Settings preview does);
///  2. the system-wide "screen saver will stop" notification (the real saver gets only this);
///  3. the view leaving its window;
///  4. a check made on every single frame: if this instance has been retired, or its window has
///     not been visible for a few seconds, the frame is not drawn and the frame source is shut off.
///
/// Everything it does is written to the system log under "local.screensaver.TorontoMetal".
@objc(TorontoMetalView)
public final class TorontoMetalView: ScreenSaverView, CAMetalDisplayLinkDelegate {

    private static let log = Logger(subsystem: "local.screensaver.TorontoMetal", category: "saver")
    private func note(_ s: String) {
        TorontoMetalView.log.notice("\(s, privacy: .public)")
        if env["METAL_VERBOSE"] != nil { print("[saver] " + s) }
    }

    private let env = ProcessInfo.processInfo.environment
    private var metalLayer = CAMetalLayer()
    private var renderer: Renderer?
    private var scene: MScene?
    private var builtSize = CGSize.zero
    private var builtBacking: CGFloat = 0
    private var retired = false
    private var observers: [NSObjectProtocol] = []
    private var occlusionObserver: NSObjectProtocol?

    // Frame sources, tried in this order until one delivers.
    private var viewLink: CADisplayLink?
    private var metalLink: CAMetalDisplayLink?
    private var timerSource: Timer?
    private var driverOrder = ["view", "metal", "timer"]
    private var driverIndex = -1
    private var framesAtDriverStart = 0
    private var driverName = "none"

    private var upkeep: Timer?
    private var stats = FrameStats()
    private var refresh = 60
    private var targetFPS = 60                          // what the saver asks for; normally the display's own rate
    private var origin: CFTimeInterval = 0              // media time at which scene time is zero
    private var timeScale = 1.0
    // Visibility. A signal is only acted on once it has been seen working in this run: if the host
    // never reports the window as visible, or never reports a frame as shown, that signal is ignored
    // rather than trusted to mean "hidden". A stuck signal must not be able to freeze the picture.
    private var seenVisible = false                     // the window has been reported unobscured at least once
    private var hiddenSince: CFTimeInterval?
    private var seenShown = false                       // a frame has been reported on screen at least once
    private var shownCount = 0
    private var shownChanged: CFTimeInterval = 0
    private var pausedAt: CFTimeInterval?
    private var pausedForFrames = false                 // paused because frames stopped arriving on screen
    private var shownAtPause = 0
    private var asleep = false                          // stopped altogether after staying hidden; wakes when seen again
    private var warnedUnconfirmed = false
    private var upkeepCount = 0
    private var lifetimeFramesAfterStop = 0
    private var lastWindow = FrameStats.Window()

    private var looksLikePreview: Bool { isPreview || bounds.width <= 400 || bounds.height <= 300 }
    private var running: Bool { scene != nil }

    public override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        setUp()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        metalLayer.backgroundColor = CGColor(gray: 0, alpha: 1)
        metalLayer.isOpaque = true
        metalLayer.pixelFormat = .bgra8Unorm
        metalLayer.framebufferOnly = true
        metalLayer.colorspace = CGColorSpace(name: CGColorSpace.sRGB)      // the art is sRGB; let the system map it to the panel
        layer = metalLayer
        wantsLayer = true
        animationTimeInterval = 1

        if let d = env["METAL_DRIVER"], driverOrder.contains(d) { driverOrder = [d] }
        if let s = env["METAL_TIMESCALE"], let v = Double(s), v > 0 { timeScale = v }

        let center = DistributedNotificationCenter.default()
        observers.append(center.addObserver(forName: Notification.Name("com.apple.screensaver.willstop"), object: nil, queue: .main) { [weak self] _ in
            guard let self, !self.looksLikePreview else { return }
            self.retired = true
            self.stop("the screen saver was dismissed")
        })
        observers.append(center.addObserver(forName: Notification.Name("com.apple.screensaver.didstart"), object: nil, queue: .main) { [weak self] _ in
            guard let self, self.retired else { return }
            // If the host reuses this instance without calling startAnimation(), come back, but only if really on screen.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                guard let self, self.retired, !self.running, let w = self.window, w.isVisible, w.occlusionState.contains(.visible) else { return }
                self.retired = false
                self.start()
            }
        })
    }

    deinit {
        for o in observers { DistributedNotificationCenter.default().removeObserver(o) }
        if let o = occlusionObserver { NotificationCenter.default.removeObserver(o) }
        viewLink?.invalidate()
        metalLink?.invalidate()
        timerSource?.invalidate()
        upkeep?.invalidate()
    }

    // MARK: Host callbacks

    public override func startAnimation() {
        super.startAnimation()
        retired = false
        start()
    }

    public override func stopAnimation() {
        super.stopAnimation()
        stop("the host asked it to stop")
    }

    public override func animateOneFrame() {}
    public override func draw(_ rect: NSRect) {}
    public override var isOpaque: Bool { true }
    public override var hasConfigureSheet: Bool { false }
    public override var configureSheet: NSWindow? { nil }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let o = occlusionObserver { NotificationCenter.default.removeObserver(o) }
        occlusionObserver = nil
        guard let w = window else {
            stop("the view left its window")
            return
        }
        occlusionObserver = NotificationCenter.default.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: w, queue: .main) { [weak self] _ in
            self?.visibilityChanged()
        }
        if !retired { start() }
    }

    public override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        if running, newSize != builtSize { rebuild() }
    }

    public override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        if running, let s = window?.backingScaleFactor, s != builtBacking { rebuild() }
    }

    // MARK: Starting and stopping

    private func rebuild() {
        let wasPaused = pausedAt != nil
        stop("the display changed size or density")
        if !retired && !wasPaused { start() } else if wasPaused { asleep = true }
    }

    private func start() {
        guard !running else { return }
        guard bounds.width >= 16, bounds.height >= 16, let w = window else { return }       // a window is needed to follow its display
        guard let device = MTLCreateSystemDefaultDevice(), let r = Renderer(device: device) else {
            note("FAILED to start: no Metal device or the shaders did not build")
            return
        }
        let backing = w.backingScaleFactor
        metalLayer.device = device
        metalLayer.contentsScale = backing
        metalLayer.drawableSize = CGSize(width: (bounds.width * backing).rounded(), height: (bounds.height * backing).rounded())
        metalLayer.maximumDrawableCount = 3

        let seed = env["METAL_SEED"].flatMap { UInt64($0) }
            ?? UInt64(Date().timeIntervalSince1970 * 1000) ^ UInt64(UInt(bitPattern: ObjectIdentifier(self).hashValue))
        let snowMult = env["METAL_SNOW"].flatMap { Double($0) } ?? 1
        let began = CACurrentMediaTime()
        let s = MScene(size: bounds.size, backingScale: backing, seed: seed, device: device, snowMultiplier: snowMult)
        renderer = r
        scene = s
        builtSize = bounds.size
        builtBacking = backing
        refresh = max(1, w.screen?.maximumFramesPerSecond ?? 60)
        targetFPS = min(refresh, env["METAL_FPS"].flatMap { Int($0) } ?? refresh)
        stats = FrameStats()
        stats.nominal = 1 / Double(targetFPS)
        origin = CACurrentMediaTime()
        hiddenSince = nil
        pausedAt = nil
        pausedForFrames = false
        seenVisible = false
        seenShown = false
        shownCount = 0
        shownChanged = origin
        asleep = false
        warnedUnconfirmed = false
        note(String(format: "started: %.0f×%.0f px on a %d Hz display, scene built in %.2f s, %d sprites, %d flakes, %.0f MB of textures%@",
                    Double(metalLayer.drawableSize.width), Double(metalLayer.drawableSize.height), refresh, CACurrentMediaTime() - began,
                    s.spriteCount, s.flakeCount, Double(Tex.liveBytes) / 1_048_576, looksLikePreview ? " (preview)" : ""))

        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.housekeeping() }
        t.tolerance = 0.05
        RunLoop.main.add(t, forMode: .common)
        upkeep = t
        startDriver(0)
    }

    private func stop(_ reason: String) {
        let was = running
        stopDriver()
        upkeep?.invalidate()
        upkeep = nil
        if was {
            note("stopped (\(reason)): " + stats.summary(refresh: refresh) + ", frame source: \(driverName)")
        }
        renderer = nil
        scene = nil
        asleep = false
        builtSize = .zero
        builtBacking = 0
        pausedAt = nil
        hiddenSince = nil
        if was {
            // Textures go when the last frame in flight has finished; report what is left a moment later.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.note(String(format: "after stopping: %.0f MB of textures still held, %d frames requested after the stop",
                                  Double(Tex.liveBytes) / 1_048_576, self?.lifetimeFramesAfterStop ?? 0))
            }
        }
    }

    // MARK: Frame sources

    private func startDriver(_ index: Int) {
        stopDriver()
        guard running, index < driverOrder.count else {
            if running { note("FAILED: no frame source delivered any frames") }
            return
        }
        driverIndex = index
        framesAtDriverStart = stats.frames + stats.skipped
        let fps = Float(targetFPS)
        switch driverOrder[index] {
        case "view":
            // Follows the display this view is on, and is suspended by the system when the view cannot be seen.
            let l = displayLink(target: self, selector: #selector(viewLinkFired(_:)))
            l.preferredFrameRateRange = CAFrameRateRange(minimum: fps, maximum: fps, preferred: fps)
            l.add(to: .main, forMode: .common)
            viewLink = l
            driverName = "view display link"
        case "metal":
            let l = CAMetalDisplayLink(metalLayer: metalLayer)
            l.delegate = self
            l.preferredFrameLatency = 2
            l.preferredFrameRateRange = CAFrameRateRange(minimum: fps, maximum: fps, preferred: fps)
            l.add(to: .main, forMode: .common)
            metalLink = l
            driverName = "Metal display link"
        default:
            let t = Timer(timeInterval: 1 / Double(targetFPS), repeats: true) { [weak self] _ in
                self?.frame(shownAt: CACurrentMediaTime() + 1 / Double(self?.targetFPS ?? 60), drawable: nil)
            }
            RunLoop.main.add(t, forMode: .common)
            timerSource = t
            driverName = "timer"
        }
        note("frame source: \(driverName)")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, self.running, self.pausedAt == nil, self.driverIndex == index,
                  self.stats.frames + self.stats.skipped == self.framesAtDriverStart,
                  let w = self.window, w.isVisible, w.occlusionState.contains(.visible) else { return }
            self.note("the \(self.driverName) delivered nothing in 1.5 s although the window is visible; trying the next source")
            self.startDriver(index + 1)
        }
    }

    private func stopDriver() {
        viewLink?.invalidate()
        viewLink = nil
        metalLink?.invalidate()
        metalLink = nil
        timerSource?.invalidate()
        timerSource = nil
    }

    @objc private func viewLinkFired(_ link: CADisplayLink) {
        frame(shownAt: link.targetTimestamp, drawable: nil)
    }

    public func metalDisplayLink(_ link: CAMetalDisplayLink, needsUpdate update: CAMetalDisplayLink.Update) {
        frame(shownAt: update.targetPresentationTimestamp, drawable: update.drawable)
    }

    private var windowUnobscured: Bool {
        guard let w = window else { return false }
        return w.isVisible && w.occlusionState.contains(.visible)
    }

    /// Every frame comes through here, whichever source asked for it.
    private func frame(shownAt target: CFTimeInterval, drawable: CAMetalDrawable?) {
        guard !retired, pausedAt == nil, let renderer, let scene else {
            // A frame nobody should be asking for. Count it, and make sure the source is off.
            lifetimeFramesAfterStop += 1
            stopDriver()
            return
        }
        let now = CACurrentMediaTime()

        // Signal one: the window system says the window is covered or off screen.
        if windowUnobscured {
            seenVisible = true
            hiddenSince = nil
        } else if seenVisible {
            if hiddenSince == nil { hiddenSince = now }
            if now - (hiddenSince ?? now) > 3 { pause("the window has been covered or off screen for 3 s", forFrames: false); return }
        }
        // Signal two: frames are being drawn but the display is not showing them.
        let shown = stats.presentedCount
        if shown != shownCount {
            shownCount = shown
            shownChanged = now
            seenShown = true
        } else if seenShown, now - shownChanged > 3 {
            pause("no frame has reached the screen for 3 s", forFrames: true)
            return
        }
        if !warnedUnconfirmed, !seenVisible, !seenShown, now - origin > 5 {
            warnedUnconfirmed = true
            note("WARNING: after 5 s this host has neither reported the window visible nor any frame shown; relying on the dismissal notification alone")
        }
        renderer.draw(scene: scene, time: (target - origin) * timeScale, layer: metalLayer, provided: drawable, stats: stats)
    }

    private func pause(_ why: String, forFrames: Bool) {
        guard running, pausedAt == nil else { return }
        pausedAt = CACurrentMediaTime()
        pausedForFrames = forFrames
        shownAtPause = stats.presentedCount
        stopDriver()
        note("paused: " + why)
    }

    private func resume() {
        guard running, !retired, let since = pausedAt else { return }
        origin += CACurrentMediaTime() - since               // the scene picks up exactly where it left off
        pausedAt = nil
        hiddenSince = nil
        shownChanged = CACurrentMediaTime()
        stats.notePause()
        note("resumed")
        startDriver(max(0, driverIndex))
    }

    private func visibilityChanged() {
        guard !retired, windowUnobscured else { return }
        if asleep, !running {
            asleep = false
            start()
        } else if pausedAt != nil, !pausedForFrames {
            resume()
        }
    }

    // MARK: Housekeeping, four times a second

    private func housekeeping() {
        guard let scene, let renderer else { return }
        if let since = pausedAt {
            upkeepCount += 1
            if CACurrentMediaTime() - since > 30 {
                stop("not on screen for 30 s")
                asleep = true                               // comes back if the window is ever seen again
            } else if pausedForFrames, upkeepCount % 4 == 0 {
                // Once a second, try a single frame; if the display takes it, carry on.
                if stats.presentedCount > shownAtPause { resume() }
                else { renderer.draw(scene: scene, time: (since - origin) * timeScale, layer: metalLayer, provided: nil, stats: stats) }
            } else if !pausedForFrames, windowUnobscured {
                resume()
            }
            return
        }
        scene.tick(time: (CACurrentMediaTime() - origin) * timeScale)
        upkeepCount += 1
        if upkeepCount % 4 == 0 {
            lastWindow = stats.takeWindow()
            if !looksLikePreview && env["METAL_NOHUD"] == nil { renderer.hud = makeReadout(scene: scene, renderer: renderer) }
        }
        if upkeepCount % 240 == 0 {
            note("running: " + stats.summary(refresh: refresh) + String(format: ", %.0f MB of textures", Double(Tex.liveBytes) / 1_048_576))
        }
    }

    /// The small readout in the corner: what is really reaching the screen.
    private func makeReadout(scene: MScene, renderer: Renderer) -> (tex: Tex, w: Float, h: Float)? {
        let t = stats.totals
        let up = Int(CACurrentMediaTime() - stats.began)
        let lines = [
            String(format: "Toronto Metal spike   %.0f×%.0f px   %d Hz display", Double(metalLayer.drawableSize.width), Double(metalLayer.drawableSize.height), refresh),
            String(format: "shown %.1f fps   missed %d in the last second, %d in total   worst gap %.1f ms", lastWindow.fps, lastWindow.missed, t.missed, lastWindow.worstGapMs),
            String(format: "CPU per frame %.2f ms avg, %.2f ms max   %d sprites in %d draw calls   %d flakes", lastWindow.cpuAvgMs, lastWindow.cpuMaxMs,
                   renderer.lastSprites, renderer.lastDraws, scene.flakeCount),
            String(format: "textures %.0f MB   source: %@   up %d:%02d", Double(Tex.liveBytes) / 1_048_576, driverName, up / 60, up % 60),
        ]
        let px = scene.unit                                  // pixels per design unit
        let fontPx = 11 * max(1, builtBacking)
        let font = CTFontCreateWithName("Menlo" as CFString, fontPx, nil)
        let lineH = (fontPx * 1.45).rounded()
        let wPx = (fontPx * 0.62 * CGFloat(lines.map { $0.count }.max() ?? 10) + fontPx * 1.6).rounded(.up)
        let hPx = (lineH * CGFloat(lines.count) + fontPx).rounded(.up)
        guard let ctx = CGContext(data: nil, width: Int(wPx), height: Int(hPx), bitsPerComponent: 8, bytesPerRow: 0, space: sRGBSpace, bitmapInfo: bitmapInfo) else { return nil }
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.55))
        ctx.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: wPx, height: hPx), cornerWidth: fontPx * 0.6, cornerHeight: fontPx * 0.6, transform: nil))
        ctx.fillPath()
        let attrs: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 1, alpha: 0.92),
        ]
        for (i, s) in lines.enumerated() {
            ctx.textPosition = CGPoint(x: fontPx * 0.8, y: hPx - fontPx * 0.5 - lineH * CGFloat(i + 1) + fontPx * 0.4)
            CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs)), ctx)
        }
        guard let img = ctx.makeImage(), let tex = TextureStore.make(device: renderer.device, image: img) else { return nil }
        return (tex, Float(wPx / px), Float(hPx / px))
    }

    // MARK: For the test harness

    @objc public func debugSummary() -> String {
        "\(stats.summary(refresh: refresh)); frame source: \(driverName); frames requested after a stop: \(lifetimeFramesAfterStop); textures \(Tex.liveBytes / 1_048_576) MB; running: \(running)"
    }
}
