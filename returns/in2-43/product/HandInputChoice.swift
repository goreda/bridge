// HandInputChoice.swift (in2-26, D1). Pure, Foundation only. Vision returns 0
// hands on the 640-wide copy buffer while the owner log shows ~10 hand frames/s:
// decide which buffer the hand request uses next, and format the two log lines.
// Per worker: a result for the copy buffer and for the full-size buffer (hand
// observation count, width, height). A buffer that was not run this frame is nil.
// Rule (stated, PROPOSAL where marked):
//   switch off (fullSizeSwitch false): the copy buffer, always. Default ON.
//   full has n > 0 and copy has n == 0: use full (the packet's rule).
//   copy has n > 0 and full has n == 0: use copy (PROPOSAL: the cheaper buffer wins when it works).
//   both n > 0: keep the current buffer, no flip-flop (PROPOSAL).
//   both n == 0, or one result missing: keep the current buffer. The first choice is copy.
// Refusal: a buffer result whose width or height is non-finite or <= 0, or whose count is negative,
// is refused with a reason and not used to decide; the other buffer decides alone, and when that is
// not enough the current buffer stays. A refused size never produces a log line.
// Logs (strings, no printing here):
//   '[hand] input=<w>x<h> orient=<o> mirrored=<b>'  once per worker, for the first buffer used
//        with a valid size; w and h print as whole numbers when they are whole.
//   '[hand] buffer=<copy|full> <w>x<h> n=<count>'    when the buffer used differs from the last one
//        logged for that worker (so the first decision and every switch; not every frame). PROPOSAL.
import Foundation

struct HandInputChoice {
    enum Buffer: String, Equatable { case copy, full }

    struct BufferResult: Equatable {
        var count: Int            // hand observations Vision returned
        var width: Double
        var height: Double
    }

    struct Observation: Equatable {
        var worker: String
        var copy: BufferResult?
        var full: BufferResult?
        var orientation: String
        var mirrored: Bool
    }

    struct WorkerState: Equatable {
        var current: Buffer = .copy
        var inputLogged: Bool = false
        var lastBufferLogged: Buffer? = nil
    }
    struct State: Equatable { var workers: [String: WorkerState] = [:] }

    struct Decision: Equatable {
        let buffer: Buffer
        let reason: String
        let logs: [String]
        let refused: [String]
    }

    /// PROPOSAL default ON, as the packet asks.
    let fullSizeSwitch: Bool
    init(fullSizeSwitch: Bool = true) { self.fullSizeSwitch = fullSizeSwitch }

    static func validSize(_ r: BufferResult) -> Bool {
        r.width.isFinite && r.height.isFinite && r.width > 0 && r.height > 0 && r.count >= 0
    }

    static func fmt(_ v: Double) -> String {
        v == v.rounded() && abs(v) < 1e9 ? String(Int(v)) : String(v)
    }

    func decide(_ o: Observation, state: State) -> (Decision, State) {
        var st = state
        var w = st.workers[o.worker] ?? WorkerState()
        var refused: [String] = []
        var copy = o.copy, full = o.full
        if let c = copy, !Self.validSize(c) { refused.append("copy buffer refused: size \(Self.fmt(c.width))x\(Self.fmt(c.height)) n=\(c.count)"); copy = nil }
        if let f = full, !Self.validSize(f) { refused.append("full buffer refused: size \(Self.fmt(f.width))x\(Self.fmt(f.height)) n=\(f.count)"); full = nil }
        var choice = w.current
        var reason: String
        if !fullSizeSwitch {
            choice = .copy; reason = "switch off: copy buffer"
        } else if let c = copy, let f = full {
            if f.count > 0 && c.count == 0 { choice = .full; reason = "full n=\(f.count) and copy n=0: full" }
            else if c.count > 0 && f.count == 0 { choice = .copy; reason = "copy n=\(c.count) and full n=0: copy" }
            else if c.count > 0 && f.count > 0 { reason = "both buffers see hands: keep \(w.current.rawValue)" }
            else { reason = "neither buffer sees a hand: keep \(w.current.rawValue)" }
        } else {
            reason = "result missing or refused: keep \(w.current.rawValue)"
        }
        w.current = choice
        // The size of the buffer in use, from this observation, when valid.
        let used: BufferResult? = choice == .copy ? copy : full
        var logs: [String] = []
        if let u = used {
            if !w.inputLogged {
                logs.append("[hand] input=\(Self.fmt(u.width))x\(Self.fmt(u.height)) orient=\(o.orientation) mirrored=\(o.mirrored)")
                w.inputLogged = true
            }
            if w.lastBufferLogged != choice {
                logs.append("[hand] buffer=\(choice.rawValue) \(Self.fmt(u.width))x\(Self.fmt(u.height)) n=\(u.count)")
                w.lastBufferLogged = choice
            }
        }
        st.workers[o.worker] = w
        return (Decision(buffer: choice, reason: reason, logs: logs, refused: refused), st)
    }
}
