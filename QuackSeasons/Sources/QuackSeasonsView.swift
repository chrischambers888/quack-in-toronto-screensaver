import ScreenSaver
import AppKit
import QuartzCore

/// The screen saver itself. All of the picture lives in `TorontoScene`; this class only
/// deals with the host's lifecycle, which on recent macOS is less tidy than the documentation
/// suggests:
///
///  * `stopAnimation()` is only called for the System Settings preview, never when the real
///    saver is dismissed, and old view instances are kept alive rather than destroyed.
///    So the scene is torn down on the system-wide "screen saver will stop" notification,
///    leaving any forgotten instance holding nothing.
///  * `animateOneFrame()` is not relied on. Motion is Core Animation; a slow private timer
///    does the housekeeping.
@objc(QuackSeasonsView)
public final class QuackSeasonsView: ScreenSaverView {

    private var scene: TorontoScene?
    private var leaving: [TorontoScene] = []            // scenes being faded out under the new one
    private var ticker: Timer?
    private var builtSize = CGSize.zero
    private var builtKey = ""
    private var seenLook = 0
    private var giveUpWaiting: Date?                    // for the first weather report
    private lazy var options = OptionsSheet { [weak self] in self?.optionsChanged() }
    private var retired = false
    private var observers: [NSObjectProtocol] = []

    /// The host does not always report preview mode truthfully, so also go by size.
    private var looksLikePreview: Bool { isPreview || bounds.width <= 400 || bounds.height <= 300 }

    public override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        setUp()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        let host = CALayer()
        host.backgroundColor = CGColor(gray: 0, alpha: 1)
        layer = host
        wantsLayer = true
        animationTimeInterval = 1.0 / 4.0

        let center = DistributedNotificationCenter.default()
        observers.append(center.addObserver(forName: Notification.Name("com.apple.screensaver.willstop"), object: nil, queue: .main) { [weak self] _ in
            self?.screenSaverWillStop()
        })
        observers.append(center.addObserver(forName: Notification.Name("com.apple.screensaver.didstart"), object: nil, queue: .main) { [weak self] _ in
            self?.screenSaverDidStart()
        })
    }

    deinit {
        for o in observers { DistributedNotificationCenter.default().removeObserver(o) }
        ticker?.invalidate()
    }

    // MARK: Host callbacks

    public override func startAnimation() {
        super.startAnimation()
        retired = false
        Settings.load()
        startScene()
    }

    public override func stopAnimation() {
        super.stopAnimation()
        stopScene()
    }

    public override func animateOneFrame() {}
    public override func draw(_ rect: NSRect) {}
    public override var isOpaque: Bool { true }
    public override var hasConfigureSheet: Bool { true }
    public override var configureSheet: NSWindow? { options.open() }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil, !retired { startScene() }
    }

    public override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        if scene != nil || (isAnimating && !retired), newSize != builtSize { startScene() }
    }

    private func screenSaverWillStop() {
        guard !looksLikePreview else { return }
        retired = true
        stopScene()
    }

    /// Safety net: if the host ever reuses a retired instance without calling
    /// `startAnimation()`, bring the picture back as long as this view is really on screen.
    private func screenSaverDidStart() {
        guard retired else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            guard let self, self.retired, self.scene == nil,
                  let w = self.window, w.isVisible, w.occlusionState.contains(.visible) else { return }
            self.retired = false
            self.startScene()
        }
    }

    // MARK: Scene

    private func startScene() {
        guard bounds.width >= 16, bounds.height >= 16 else { return }
        if ticker == nil {
            let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
            t.tolerance = 0.1
            RunLoop.main.add(t, forMode: .common)
            ticker = t
            Settings.load()
            giveUpWaiting = Date().addingTimeInterval(1.5)
        }
        tick()
    }

    private func tick() {
        guard bounds.width >= 16, bounds.height >= 16 else { return }
        let outlook = Outlook.shared
        outlook.look(force: scene == nil)
        let looked = outlook.looks != seenLook
        seenLook = outlook.looks
        if scene == nil, outlook.waiting, let limit = giveUpWaiting, Date() < limit { return }      // rather than start with a guess and change it at once
        if scene == nil || builtSize != bounds.size || builtKey != Env.now.key {
            build()
        } else if looked {
            scene?.refreshCaption()
        }
        scene?.tick()
    }

    /// Draws the scene for things as they are now, and fades it in over whatever is there.
    private func build() {
        guard let host = layer else { return }
        let resized = builtSize != bounds.size
        let backing = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
        let env = ProcessInfo.processInfo.environment
        var options = SceneOptions(seed: UInt64(Date().timeIntervalSince1970 * 1000) ^ UInt64(UInt(bitPattern: ObjectIdentifier(self).hashValue)))
        if let s = env["QUACK_SEED"], let v = UInt64(s) { options.seed = v }
        if let s = env["QUACK_TIMESCALE"], let v = Float(s) { options.timeScale = v }
        if scene != nil && !resized { options.fadeIn = 4 }
        let s = TorontoScene(size: bounds.size, backingScale: backing, options: options)
        s.root.anchorPoint = .zero
        s.root.position = .zero
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let old = scene {
            if resized {
                old.root.removeFromSuperlayer()
            } else {                                    // it goes on moving by itself until it is covered up
                leaving.append(old)
                DispatchQueue.main.asyncAfter(deadline: .now() + options.fadeIn + 0.3) { [weak self] in
                    old.root.removeFromSuperlayer()
                    self?.leaving.removeAll { $0 === old }
                }
            }
        }
        host.addSublayer(s.root)
        CATransaction.commit()
        scene = s
        builtSize = bounds.size
        builtKey = Env.now.key
    }

    private func optionsChanged() {
        Outlook.shared.look(force: true)
        if scene != nil { build() }
    }

    private func stopScene() {
        ticker?.invalidate()
        ticker = nil
        for s in leaving + [scene].compactMap({ $0 }) { s.root.removeFromSuperlayer() }
        leaving = []
        scene = nil
        builtSize = .zero
        builtKey = ""
    }
}
