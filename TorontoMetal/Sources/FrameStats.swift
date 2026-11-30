import Foundation
import QuartzCore

/// Keeps count of what actually reached the screen. "Presented" figures come from the system's
/// own report of when each frame was shown, so they are the truth about smoothness rather than
/// a count of how often the saver tried.
final class FrameStats {
    private let lock = NSLock()

    // Written on the main thread only.
    private(set) var frames = 0
    var skipped = 0
    private var cpuSum = 0.0, cpuMax = 0.0
    private var winCpuSum = 0.0, winCpuMax = 0.0, winFrames = 0

    // Written from the presentation callback, under the lock.
    private var presented = 0, neverShown = 0, missed = 0
    private var lastShown = 0.0, worstGap = 0.0
    private var winPresented = 0, winMissed = 0, winWorst = 0.0

    var nominal = 1.0 / 60                  // one refresh of the display
    private var winStart = CACurrentMediaTime()
    let began = CACurrentMediaTime()

    func didRender(cpu: Double) {
        frames += 1
        cpuSum += cpu
        cpuMax = max(cpuMax, cpu)
        winFrames += 1
        winCpuSum += cpu
        winCpuMax = max(winCpuMax, cpu)
    }

    func didPresent(_ time: CFTimeInterval) {
        lock.lock()
        defer { lock.unlock() }
        guard time > 0 else { neverShown += 1; return }
        presented += 1
        winPresented += 1
        if lastShown > 0 {
            let gap = time - lastShown
            worstGap = max(worstGap, gap)
            winWorst = max(winWorst, gap)
            let lost = Int((gap / nominal).rounded()) - 1
            if lost > 0, gap < 1 {                      // a long silence is a pause, not a stutter
                missed += lost
                winMissed += lost
            }
        }
        lastShown = time
    }

    /// How many frames the display has actually shown.
    var presentedCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return presented
    }

    /// A break in rendering (the view was hidden) should not count as dropped frames.
    func notePause() {
        lock.lock()
        lastShown = 0
        lock.unlock()
    }

    struct Window {
        var fps = 0.0, missed = 0, worstGapMs = 0.0, cpuAvgMs = 0.0, cpuMaxMs = 0.0
    }

    /// Figures since the last call.
    func takeWindow() -> Window {
        let now = CACurrentMediaTime()
        lock.lock()
        let w = Window(fps: Double(winPresented) / max(0.001, now - winStart), missed: winMissed, worstGapMs: winWorst * 1000,
                       cpuAvgMs: winFrames > 0 ? winCpuSum / Double(winFrames) * 1000 : 0, cpuMaxMs: winCpuMax * 1000)
        winPresented = 0
        winMissed = 0
        winWorst = 0
        lock.unlock()
        winStart = now
        winFrames = 0
        winCpuSum = 0
        winCpuMax = 0
        return w
    }

    var totals: (presented: Int, missed: Int, neverShown: Int, worstGapMs: Double, cpuAvgMs: Double, cpuMaxMs: Double) {
        lock.lock()
        defer { lock.unlock() }
        return (presented, missed, neverShown, worstGap * 1000, frames > 0 ? cpuSum / Double(frames) * 1000 : 0, cpuMax * 1000)
    }

    func summary(refresh: Int) -> String {
        let t = totals
        let secs = max(0.001, CACurrentMediaTime() - began)
        return String(format: "%d frames shown in %.1f s (%.1f fps on a %d Hz display), %d refreshes missed, %d never shown, %d skipped, worst gap %.1f ms, CPU per frame %.2f ms avg / %.2f ms max",
                      t.presented, secs, Double(t.presented) / secs, refresh, t.missed, t.neverShown, skipped, t.worstGapMs, t.cpuAvgMs, t.cpuMaxMs)
    }
}
