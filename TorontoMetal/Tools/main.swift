// Test harness for the Metal proof of concept. Not part of the screen saver.
//
//   harness shot OUT.png [--size WxH] [--backing N] [--seed N] [--at SECONDS] [--snow K]
//       draws one frame straight to a picture; nothing appears on screen
//   harness run [--size WxH] [--seconds S] [--driver view|metal|timer] [--snow K] [--seed N]
//       shows the saver view in a window for S seconds and reports how smoothly it ran
//   harness bundle PATH.saver [--size WxH] [--seconds S]
//       the same, but loading the built bundle the way the system does

import AppKit
import QuartzCore
import ScreenSaver
import Metal
import ImageIO
import UniformTypeIdentifiers

var args = Array(CommandLine.arguments.dropFirst())
func option(_ name: String) -> String? {
    guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
    let v = args[i + 1]
    args.removeSubrange(i...(i + 1))
    return v
}

var size = CGSize(width: 1728, height: 1117)
if let s = option("--size") {
    let p = s.split(separator: "x").compactMap { Double($0) }
    if p.count == 2 { size = CGSize(width: p[0], height: p[1]) }
}
let backing = CGFloat(Double(option("--backing") ?? "1") ?? 1)
let seed = UInt64(option("--seed") ?? "7") ?? 7
let at = Double(option("--at") ?? "0") ?? 0
let seconds = Double(option("--seconds") ?? "10") ?? 10
let snow = Double(option("--snow") ?? "1") ?? 1
let driver = option("--driver")
let hideAt = Double(option("--hide-at") ?? "0") ?? 0
let front: Bool = {
    guard let i = args.firstIndex(of: "--front") else { return false }
    args.remove(at: i)
    return true
}()

guard let mode = args.first else {
    FileHandle.standardError.write("usage: harness shot OUT.png [...] | harness run [...] | harness bundle PATH.saver [...]\n".data(using: .utf8)!)
    exit(2)
}

func footprintMB() -> Double {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
    let kr = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
    }
    return kr == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : -1
}

if mode == "shot" {
    guard args.count >= 2, let device = MTLCreateSystemDefaultDevice(), let renderer = Renderer(device: device) else {
        print("FAIL: no Metal device, or the shaders did not build")
        exit(1)
    }
    let before = footprintMB()
    let t0 = CFAbsoluteTimeGetCurrent()
    let scene = MScene(size: size, backingScale: backing, seed: seed, device: device, snowMultiplier: snow)
    let built = CFAbsoluteTimeGetCurrent() - t0
    let afterBuild = footprintMB()
    if at > 0 {
        var t = 0.0
        while t < at {                                   // walk forward so every strip generates in order
            t = min(at, t + 2)
            scene.tick(time: t, sync: true)
        }
    }
    let pw = Int(size.width * backing), ph = Int(size.height * backing)
    let t1 = CFAbsoluteTimeGetCurrent()
    guard let img = renderer.image(scene: scene, time: at, width: pw, height: ph) else { print("FAIL: could not draw"); exit(1) }
    let drew = CFAbsoluteTimeGetCurrent() - t1
    print(String(format: "scene built in %.2f s (%.0f units wide); %d sprites in %d draw calls, %d flakes; frame drawn in %.1f ms",
                 built, scene.wu, renderer.lastSprites, renderer.lastDraws, scene.flakeCount, drew * 1000))
    print(String(format: "textures %.0f MB; process footprint %.0f MB with the scene built (was %.0f MB before it), %.0f MB after drawing the picture",
                 Double(Tex.liveBytes) / 1_048_576, afterBuild, before, footprintMB()))
    if let hold = ProcessInfo.processInfo.environment["HOLD"], let s = Double(hold) {
        print("pid \(getpid())")
        Thread.sleep(forTimeInterval: s)
    }
    guard let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, UTType.png.identifier as CFString, 1, nil) else { exit(1) }
    CGImageDestinationAddImage(dest, img, nil)
    print(CGImageDestinationFinalize(dest) ? "wrote \(args[1]) (\(pw)x\(ph))" : "FAIL: could not write \(args[1])")
    exit(0)
}

// On-screen modes.
setenv("METAL_SEED", String(seed), 1)
setenv("METAL_SNOW", String(snow), 1)
setenv("METAL_VERBOSE", "1", 1)
if let d = driver { setenv("METAL_DRIVER", d, 1) }

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let corner = NSScreen.main?.frame.origin ?? .zero
let window = NSWindow(contentRect: NSRect(x: corner.x, y: corner.y, width: size.width, height: size.height),
                      styleMask: .borderless, backing: .buffered, defer: false)
window.isReleasedWhenClosed = false

let view: ScreenSaverView
if mode == "bundle" {
    guard args.count >= 2, let bundle = Bundle(path: args[1]) else { print("FAIL: cannot open the bundle"); exit(1) }
    guard let cls = bundle.principalClass as? ScreenSaverView.Type else {
        print("FAIL: principal class missing or not a ScreenSaverView (\(String(describing: bundle.principalClass)))")
        exit(1)
    }
    print("bundle id: \(bundle.bundleIdentifier ?? "?")  principal class: \(NSStringFromClass(cls))")
    guard let v = cls.init(frame: NSRect(origin: .zero, size: size), isPreview: false) else { print("FAIL: init returned nil"); exit(1) }
    view = v
} else {
    guard let v = TorontoMetalView(frame: NSRect(origin: .zero, size: size), isPreview: false) else { print("FAIL: init returned nil"); exit(1) }
    view = v
}

func summary() -> String {
    (view.perform(NSSelectorFromString("debugSummary"))?.takeUnretainedValue() as? String) ?? "no summary"
}

if front {
    // Sit above everything, on whichever Space is showing, the way the real saver's window does.
    window.level = .screenSaver
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
}
/// Runs the application's own event loop, as the real host does, so window-system news (such as
/// "your window is now covered") is delivered.
func pump(_ s: Double) {
    let end = Date().addingTimeInterval(s)
    while Date() < end {
        if let e = app.nextEvent(matching: .any, until: min(end, Date().addingTimeInterval(0.05)), inMode: .default, dequeue: true) { app.sendEvent(e) }
    }
}
app.finishLaunching()
window.contentView = view
window.orderFrontRegardless()
view.startAnimation()
let cpu0 = clock()
if hideAt > 0, hideAt < seconds - 9 {
    // Hide the window part-way through, as if something covered the saver, then bring it back.
    pump(hideAt)
    print(">>> hiding the window for 6 s")
    window.orderOut(nil)
    pump(6)
    print(">>> showing the window again")
    window.orderFrontRegardless()
    pump(seconds - hideAt - 6)
} else {
    pump(min(1, seconds))
    print("window visible: \(window.isVisible), unobscured: \(window.occlusionState.contains(.visible)), on active Space: \(window.isOnActiveSpace), screen: \(window.screen?.localizedName ?? "none")")
    pump(max(0, seconds - 1))
}
let cpu = Double(clock() - cpu0) / Double(CLOCKS_PER_SEC)
print("RESULT  " + summary())
print(String(format: "process CPU: %.2f s over %.1f s (%.1f%% of one core); footprint %.0f MB", cpu, seconds, cpu / seconds * 100, footprintMB()))

// Now prove it stops: retire it the way the system does, then watch for stray frames.
view.stopAnimation()
let cpu1 = clock()
pump(2.5)
let idle = Double(clock() - cpu1) / Double(CLOCKS_PER_SEC)
print("AFTER STOP  " + summary())
print(String(format: "process CPU after stopping: %.3f s over 2.5 s; footprint %.0f MB", idle, footprintMB()))
exit(0)
