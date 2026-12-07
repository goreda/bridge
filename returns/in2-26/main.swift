import Foundation
typealias H = HandInputChoice
typealias B = HandInputChoice.BufferResult
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
var table: [(String, String, Int, Int)] = []
func ob(_ w: String = "w1", copy: B? , full: B?, o: String = "up", m: Bool = false) -> H.Observation { .init(worker: w, copy: copy, full: full, orientation: o, mirrored: m) }
let c640 = { (n: Int) in B(count: n, width: 640, height: 360) }, f4k = { (n: Int) in B(count: n, width: 1920, height: 1080) }
let h = H()
func run(_ name: String, _ x: H.Observation, _ s: H.State = .init(), _ hh: H = H()) -> (H.Decision, H.State) { let r = hh.decide(x, state: s); table.append((name, r.0.buffer.rawValue, r.0.logs.count, r.0.refused.count)); return r }
// branches, from a fresh worker (current = copy)
var (d, s) = run("full n>0, copy 0", ob(copy: c640(0), full: f4k(3)))
check(d.buffer == .full && d.reason.hasPrefix("full n=3"), "full n>0 and copy n=0: full", d.reason)
(d, _) = run("copy n>0, full 0", ob(copy: c640(2), full: f4k(0)))
check(d.buffer == .copy, "copy n>0 and full n=0: copy")
(d, _) = run("both 0, fresh", ob(copy: c640(0), full: f4k(0)))
check(d.buffer == .copy && d.reason.contains("neither"), "both 0 on a fresh worker: first choice is copy", d.reason)
(d, _) = run("both >0, fresh", ob(copy: c640(1), full: f4k(4)))
check(d.buffer == .copy && d.reason.contains("both"), "both >0 on a fresh worker: keep copy", d.reason)
(d, _) = run("copy only", ob(copy: c640(0), full: nil))
check(d.buffer == .copy && d.reason.contains("missing"), "full not run: keep current")
// keep current on full
(d, s) = run("switch to full", ob(copy: c640(0), full: f4k(3)))
(d, s) = run("both >0, on full", ob(copy: c640(1), full: f4k(4)), s)
check(d.buffer == .full, "both >0 while on full: stay on full (no flip-flop)")
(d, s) = run("both 0, on full", ob(copy: c640(0), full: f4k(0)), s)
check(d.buffer == .full, "both 0 while on full: stay on full")
(d, s) = run("copy works again", ob(copy: c640(2), full: f4k(0)), s)
check(d.buffer == .copy, "copy n>0 and full 0 while on full: back to copy")
// switch off
(d, _) = run("switch off", ob(copy: c640(0), full: f4k(3)), .init(), H(fullSizeSwitch: false))
check(d.buffer == .copy && d.reason == "switch off: copy buffer", "switch off: copy even when only full sees hands")
check(H().fullSizeSwitch == true, "switch default is on")
var offState = H.State(); offState.workers["w1"] = .init(current: .full, inputLogged: true, lastBufferLogged: .full)
check(H(fullSizeSwitch: false).decide(ob(copy: c640(0), full: f4k(3)), state: offState).0.buffer == .copy, "switch off also returns a worker that was on full")
// logs: once per worker
(d, s) = run("w1 first", ob(copy: c640(0), full: f4k(2), o: "right", m: true))
check(d.logs == ["[hand] input=1920x1080 orient=right mirrored=true", "[hand] buffer=full 1920x1080 n=2"], "first observation: input line (once) and buffer line", d.logs.joined(separator: " / "))
(d, s) = run("w1 second", ob(copy: c640(0), full: f4k(2), o: "right", m: true), s)
check(d.logs.isEmpty, "same worker, same buffer, next frame: no log lines")
(d, s) = run("w2 first", ob("w2", copy: c640(1), full: f4k(0), o: "up", m: false), s)
check(d.logs == ["[hand] input=640x360 orient=up mirrored=false", "[hand] buffer=copy 640x360 n=1"], "second worker logs its own input line once", d.logs.joined(separator: " / "))
(d, s) = run("w2 switch to full", ob("w2", copy: c640(0), full: f4k(5)), s)
check(d.logs == ["[hand] buffer=full 1920x1080 n=5"], "buffer change logs the buffer line only, not the input line again", d.logs.joined(separator: " / "))
(d, s) = run("w1 still quiet", ob(copy: c640(0), full: f4k(2)), s)
check(d.logs.isEmpty && s.workers.count == 2, "workers are independent: w1 unaffected by w2")
// refused sizes
for (n, r) in [("zero width", B(count: 1, width: 0, height: 360)), ("zero height", B(count: 1, width: 640, height: 0)), ("NaN width", B(count: 1, width: .nan, height: 360)), ("infinite height", B(count: 1, width: 640, height: .infinity)), ("negative size", B(count: 1, width: -640, height: 360)), ("negative count", B(count: -1, width: 640, height: 360))] {
    let (dd, ss) = run("refused: " + n, ob(copy: r, full: f4k(0)))
    check(dd.refused.count == 1 && dd.refused[0].hasPrefix("copy buffer refused") && dd.logs.isEmpty && ss.workers["w1"]?.inputLogged == false, "copy refused (\(n)): reason given, no log line, once-ness not consumed", dd.refused.first ?? "")
}
(d, s) = run("full refused, copy 0", ob(copy: c640(0), full: B(count: 3, width: 0, height: 0)))
check(d.buffer == .copy && d.refused.count == 1 && d.refused[0].hasPrefix("full buffer refused"), "full size refused: not chosen, copy stays", d.refused.first ?? "")
(d, s) = run("both refused", ob("w3", copy: B(count: 1, width: 0, height: 0), full: B(count: 1, width: .nan, height: 1)))
check(d.refused.count == 2 && d.logs.isEmpty, "both refused: two reasons, no logs")
(d, s) = run("then valid", ob("w3", copy: c640(1), full: nil), s)
check(d.logs.first == "[hand] input=640x360 orient=up mirrored=false", "after a refusal the input line still comes once, with the first valid size")
// whole-number formatting
let frac = H().decide(ob(copy: B(count: 1, width: 640.5, height: 360), full: nil), state: .init()).0
check(frac.logs.first == "[hand] input=640.5x360 orient=up mirrored=false", "non-whole width prints as is", frac.logs.first ?? "")
// 100-frame run, one worker: log lines count
var st = H.State(); var all: [String] = []
for k in 0..<100 {
    let x = ob(copy: c640(0), full: f4k(k < 50 ? 2 : 0), o: "up")
    let r = H().decide(x, state: st); st = r.1; all += r.0.logs
}
check(all.count == 2 && all[0].hasPrefix("[hand] input=1920x1080") && st.workers["w1"]?.current == .full, "100 frames: 2 log lines in total (input once, buffer once)", "\(all.count)")
print(""); print("case                      buffer logs refused")
for (n, b, l, r) in table { print("\(n.padding(toLength: 25, withPad: " ", startingAt: 0)) \(b.padding(toLength: 6, withPad: " ", startingAt: 0)) \(String(l).padding(toLength: 4, withPad: " ", startingAt: 0)) \(r)") }
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
