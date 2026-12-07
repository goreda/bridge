// WireLogCollector.swift (in2-30). Pure, Foundation only. No printing, no clock: the
// caller passes the log strings the modules returned for a frame, the collector
// returns the ordered list of lines to print for that frame and the state to carry.
// Rules per line kind (the kind is the argument it arrives in):
//   hand lines  (HandInputChoice.Decision.logs, with the worker name):
//       a line starting "[hand] input=" is printed ONCE per worker, ever; later copies are dropped.
//       any other hand line is printed only when it differs from the last one printed for that worker.
//   eye line    (EyeRectResolver.Output.log): printed only when it differs from the last eye line printed.
//   wire lines  (any other "[wire] ..." line): change-only against the last wire line printed.
//   face line   (FaceHoldMachine.Output.log): printed on EVERY frame it is given (one line per held
//       frame), never deduplicated. nil prints nothing.
// Order inside one frame (PROPOSAL, fixed): wire, hand (in the order given), eye, face.
// Empty or whitespace-only lines are dropped and counted. Output order is stable: same input
// and state always give the same list.
import Foundation

struct WireLogCollector {
    struct Frame {
        var wire: [String] = []
        var hand: [(worker: String, line: String)] = []
        var eye: String? = nil
        var face: String? = nil
    }
    struct State: Equatable {
        var inputLogged: Set<String> = []          // workers whose "[hand] input=" line was printed
        var lastHand: [String: String] = [:]       // worker -> last non-input hand line printed
        var lastEye: String? = nil
        var lastWire: String? = nil
    }
    struct Output: Equatable {
        let lines: [String]
        let dropped: Int                           // lines given but not printed (duplicates and empty)
        let state: State
    }

    static func blank(_ s: String) -> Bool { s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    func collect(_ f: Frame, state: State) -> Output {
        var st = state
        var out: [String] = []
        var dropped = 0
        for l in f.wire {
            if Self.blank(l) || l == st.lastWire { dropped += 1; continue }
            st.lastWire = l; out.append(l)
        }
        for (w, l) in f.hand {
            if Self.blank(l) { dropped += 1; continue }
            if l.hasPrefix("[hand] input=") {
                if st.inputLogged.contains(w) { dropped += 1; continue }
                st.inputLogged.insert(w); out.append(l)
            } else {
                if st.lastHand[w] == l { dropped += 1; continue }
                st.lastHand[w] = l; out.append(l)
            }
        }
        if let e = f.eye {
            if Self.blank(e) || e == st.lastEye { dropped += 1 } else { st.lastEye = e; out.append(e) }
        }
        if let fl = f.face {
            if Self.blank(fl) { dropped += 1 } else { out.append(fl) }
        }
        return Output(lines: out, dropped: dropped, state: st)
    }
}
