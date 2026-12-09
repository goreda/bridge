import Foundation
import GorAVSubtitles
// in2-81: defect hunt on SubtitleCueDelivery, SubtitleCueOutput, VTTParser over the fixed stack (stage 3). Rows: "ID | what | result". "T|" rows are timings (excluded from mode diff).
let args = CommandLine.arguments
func row(_ id: String, _ what: String, _ out: String) { print("\(id) | \(what) | \(out)") }
func row(_ id: String, _ what: String, _ f: () -> String) { print("\(id) | \(what) | \(f())") }
func tm(_ id: String, _ what: String, _ f: () -> String) { let t = Date(); let r = f(); print(String(format: "T|%@ | %@ | %@ | %.3fs", id, what, r, Date().timeIntervalSince(t))) }
func C(_ i: Int, _ s: Double, _ e: Double, _ l: [String] = ["x"]) -> SubtitleCue { SubtitleCue(index: i, startSeconds: s, endSeconds: e, lines: l) }
func T(_ cues: [SubtitleCue]) -> SubtitleTrack.Track { SubtitleTrack.Track(format: "vtt", cues: cues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil) }
func ctl(_ cues: [SubtitleCue]) -> SubtitleController { var c = SubtitleController(); c.selectPrimary(T(cues)); return c }
func ev(_ e: CueOutputEvent) -> String {
    switch e { case .appeared(let s, let id, _): return "+\(s == .primary ? "P" : "S")#\(id.cueIndex)"
    case .disappeared(let s, let id): return "-\(s == .primary ? "P" : "S")#\(id.cueIndex)" } }
func evs(_ a: [CueOutputEvent]) -> String { "[" + a.map(ev).joined(separator: " ") + "]" }
func bt(_ b: SubtitleCueBatch?) -> String { guard let b else { return "nil" }
    return "b(g\(b.generation) s\(b.sequence) reset=\(b.reset) closed=\(b.closed) \(evs(b.events)))" }
func act(_ a: SubtitleCueConsumer) -> String { "P=\(a.primary.map { "#\($0.identity.cueIndex)" } ?? "nil") S=\(a.secondary.map { "#\($0.identity.cueIndex)" } ?? "nil") g\(a.generation)" }
func pv(_ s: String) -> String {
    switch VTTParser.parse(s) { case .success(let c): return "OK n=\(c.count) " + c.prefix(3).map { "#\($0.index)[\($0.startSeconds)-\($0.endSeconds)]\($0.lines)" }.joined(separator: " ")
    case .failure(let e): return "ERR \(e)" } }
let nan = Double.nan, inf = Double.infinity
func vtt(_ n: Int) -> String { var s = "WEBVTT\n\n"; for i in 0..<n { let a = i * 2; func ts(_ x: Int) -> String { String(format: "%02d:%02d:%02d.000", x / 3600, (x / 60) % 60, x % 60) }; s += "\(ts(a)) --> \(ts(a + 1))\ncue \(i)\n\n" }; return s }

if args.count > 2 && args[1] == "big" {
    let n = Int(args[2])!
    let text = vtt(n)
    var cues: [SubtitleCue] = []
    tm("B01", "VTTParser.parse n=\(n) (\(text.utf8.count) bytes)") { if case .success(let c) = VTTParser.parse(text) { cues = c; return "cues=\(c.count)" }; return "ERR" }
    var c = SubtitleController()
    tm("B02", "controller.selectPrimary n=\(n) (builds SubtitleSchedule)") { c.selectPrimary(T(cues)); return "ok" }
    var o = SubtitleCueOutput(session: 1)
    tm("B03", "output.sample x1000 clock sweeping all cues n=\(n)") { var k = 0; for i in 0..<1000 { k += o.sample(session: 1, clock: Double((i * 2 * n / 1000)) + 0.1, controller: c).count }; return "events=\(k)" }
    exit(0)
}

// ---------- SubtitleCueOutput ----------
let cs = [C(1, 1, 3), C(2, 3, 5), C(3, 10, 12)]
do { var o = SubtitleCueOutput(session: 1); let c = ctl(cs)
    row("O01", "clock before first cue", evs(o.sample(session: 1, clock: 0, controller: c)))
    row("O02", "clock exactly at cue 1 start (1.0)", evs(o.sample(session: 1, clock: 1, controller: c)))
    row("O03", "steady inside cue 1 (2.0)", evs(o.sample(session: 1, clock: 2, controller: c)))
    row("O04", "clock exactly at cue 1 end = cue 2 start (3.0): disappear precedes appear", evs(o.sample(session: 1, clock: 3, controller: c)))
    row("O05", "gap (6.0)", evs(o.sample(session: 1, clock: 6, controller: c)))
    row("O06", "jump to cue 3 (11) then back to cue 1 (1.5) in one step each", evs(o.sample(session: 1, clock: 11, controller: c)) + " then " + evs(o.sample(session: 1, clock: 1.5, controller: c)))
    row("O07", "counters after O01-O06", "\(o.counters)") }
do { var o = SubtitleCueOutput(session: 1); let c = ctl(cs)
    _ = o.sample(session: 1, clock: 2, controller: c)
    row("O08", "NaN clock", evs(o.sample(session: 1, clock: nan, controller: c)) + " skipped=\(o.counters.skippedNonFiniteClock)")
    row("O09", "+inf and -inf clock", evs(o.sample(session: 1, clock: inf, controller: c)) + evs(o.sample(session: 1, clock: -inf, controller: c)) + " skipped=\(o.counters.skippedNonFiniteClock)")
    row("O10", "state kept after non-finite: steady sample at 2.0 emits nothing", evs(o.sample(session: 1, clock: 2, controller: c)))
    row("O11", "wrong session sample", evs(o.sample(session: 2, clock: 2, controller: c)) + " fenced=\(o.counters.fencedSamples)")
    row("O12", "clock -1e308 and 1e308 (finite extremes)", evs(o.sample(session: 1, clock: -1e308, controller: c)) + evs(o.sample(session: 1, clock: 1e308, controller: c))) }
do { var o = SubtitleCueOutput(session: 1)
    row("O13", "reset with nothing active: events and counters", evs(o.reset()) + " \(o.counters)")
    row("O14", "reset twice", evs(o.reset()) + " resets=\(o.counters.resets)") }
do { var o = SubtitleCueOutput(session: 1); let c = ctl(cs)
    _ = o.sample(session: 1, clock: 2, controller: c)
    row("O15", "reset with active cue then same clock re-emits", evs(o.reset()) + " then " + evs(o.sample(session: 1, clock: 2, controller: c))) }
do { var o = SubtitleCueOutput(session: 1)
    let c1 = ctl([C(1, 0, 10, ["a"])]); let c2 = ctl([C(1, 0, 10, ["b"])])
    _ = o.sample(session: 1, clock: 1, controller: c1)
    let e = o.sample(session: 1, clock: 1, controller: c2)
    row("O16", "controller swapped to a different track with the same cue index: replacement events", evs(e)) }
do { var o = SubtitleCueOutput(session: 1)
    let c = ctl([C(1, 0, 5, ["a"]), C(1, 5, 10, ["b"])]) // duplicate index inside one track (hand-built; parsers never emit this)
    _ = o.sample(session: 1, clock: 1, controller: c)
    row("O17", "HAND-BUILT track with two cues sharing index 1, adjacent: crossing 5.0 emits", evs(o.sample(session: 1, clock: 6, controller: c))) }
do { var o = SubtitleCueOutput(session: 1); var c = ctl(cs)
    _ = o.sample(session: 1, clock: 2, controller: c)
    c.setDelay(5, slot: .primary)
    row("O18", "delay set to 5 while cue 1 active (clock 2)", evs(o.sample(session: 1, clock: 2, controller: c)))
    c.setVisible(false, slot: .primary)
    row("O19", "visible false while a cue is active", evs(o.sample(session: 1, clock: 7, controller: c)))
    c.setVisible(true, slot: .primary)
    row("O20", "visible true again (clock 7 with delay 5 -> cue at 2)", evs(o.sample(session: 1, clock: 7, controller: c))) }
do { var o = SubtitleCueOutput(session: 1); var c = SubtitleController()
    c.selectPrimary(T([C(1, 0, 10)])); c.selectSecondary(T([C(1, 0, 10, ["s"])]))
    row("O21", "both slots appear in one sample (order primary, secondary)", evs(o.sample(session: 1, clock: 1, controller: c)))
    c.reset()
    row("O22", "controller.reset() drops secondary only", evs(o.sample(session: 1, clock: 1, controller: c))) }
do { var o = SubtitleCueOutput(session: 1)
    let c = ctl([C(1, 0, 10, ["first"]), C(2, 0, 10, ["second"])])
    row("O23", "two cues with identical start and end: which one is active (strict > start rule keeps file order)", evs(o.sample(session: 1, clock: 1, controller: c))) }
do { var o = SubtitleCueOutput(session: 1)
    let c = ctl([C(1, 0, 10, ["long"]), C(2, 2, 4, ["short"])])
    row("O24", "overlap: short cue starts inside long cue", evs(o.sample(session: 1, clock: 1, controller: c)) + evs(o.sample(session: 1, clock: 3, controller: c)) + evs(o.sample(session: 1, clock: 5, controller: c))) }
do { var o = SubtitleCueOutput(session: 1)
    let c = ctl([C(1, nan, 5), C(2, 0, nan), C(3, -inf, inf), C(4, 6, 7, [""]), C(5, 8, 9, [])])
    row("O25", "HAND-BUILT cue times NaN / infinite, empty text, empty lines: sample 1, 2, 7, 8.5", [1.0, 2, 7, 8.5].map { evs(o.sample(session: 1, clock: $0, controller: c)) }.joined(separator: " ")) }
do { var o = SubtitleCueOutput(session: 1)
    let big = String(repeating: "x", count: 1_000_000)
    let c = ctl([C(1, 0, 5, [big])])
    let e = o.sample(session: 1, clock: 1, controller: c)
    if case .appeared(_, _, let cue)? = e.first { row("O26", "1,000,000-char cue text carried whole in the event", "\(cue.text.count)") } }
do { var o = SubtitleCueOutput(session: 1); var c = ctl(cs)
    _ = o.sample(session: 1, clock: 2, controller: c)
    c.setVisible(false, slot: .primary)
    row("O27", "visible false while cue 1 is active (clock 2, no delay)", evs(o.sample(session: 1, clock: 2, controller: c)))
    c.setVisible(true, slot: .primary)
    row("O28", "visible true again", evs(o.sample(session: 1, clock: 2, controller: c)))
    c.setDelay(nan, slot: .primary); c.setDelay(inf, slot: .primary)
    row("O29", "setDelay NaN / inf ignored, state steady", evs(o.sample(session: 1, clock: 2, controller: c)) + " delay=\(c.primaryDelay)")
    c.setDelay(1e308, slot: .primary); c.setDelay(-1e308, slot: .primary)
    row("O30", "setDelay -1e308 (finite): clock 2 minus delay is finite 1e308, no cue", evs(o.sample(session: 1, clock: 2, controller: c)))
    c.setDelay(1e308, slot: .primary)
    row("O31", "setDelay 1e308 with clock -1e308 (t - delay overflows to -inf)", evs(o.sample(session: 1, clock: -1e308, controller: c))) }
// ---------- SubtitleCueProducer / Consumer ----------
do { var p = SubtitleCueProducer(session: 7); var k = SubtitleCueConsumer(session: 7); let c = ctl(cs)
    let b1 = p.sample(session: 7, generation: 0, filmTime: 2, controller: c)
    row("D01", "first sample inside cue 1", bt(b1)); if let b1 { k.consume(b1) }
    row("D02", "consumer after", act(k))
    row("D03", "steady sample returns nil", bt(p.sample(session: 7, generation: 0, filmTime: 2.5, controller: c)))
    let a = p.advance(); row("D04", "advance (seek): clear delivered", bt(a)); if let a { k.consume(a) }
    row("D05", "consumer after seek clear", act(k))
    let b2 = p.sample(session: 7, generation: 1, filmTime: 2, controller: c); row("D06", "same time re-sampled after reset: cue re-delivered", bt(b2)); if let b2 { k.consume(b2) }
    row("D07", "consumer", act(k))
    row("D08", "sample with the stale generation 0 after advance", bt(p.sample(session: 7, generation: 0, filmTime: 4, controller: c)))
    row("D09", "sample with future generation 5", bt(p.sample(session: 7, generation: 5, filmTime: 4, controller: c)))
    row("D10", "sample wrong session", bt(p.sample(session: 8, generation: 1, filmTime: 4, controller: c)))
    row("D11", "sample NaN / inf film time", bt(p.sample(session: 7, generation: 1, filmTime: nan, controller: c)) + " " + bt(p.sample(session: 7, generation: 1, filmTime: inf, controller: c))) }
do { var p = SubtitleCueProducer(session: 1); let c = ctl(cs)
    row("D12", "advance with nothing active still emits a reset batch (empty events)", bt(p.advance()))
    _ = p.sample(session: 1, generation: 1, filmTime: 2, controller: c)
    row("D13", "seek to a time exactly at cue 2 start (3.0) after cue 1 was active", bt(p.advance()) + " " + bt(p.sample(session: 1, generation: 2, filmTime: 3, controller: c)))
    row("D14", "seek into the gap (6) after that", bt(p.advance()) + " " + bt(p.sample(session: 1, generation: 3, filmTime: 6, controller: c)))
    row("D15", "close: clears and fences", bt(p.close()) + " second close=" + bt(p.close()) + " advance=" + bt(p.advance()) + " sample=" + bt(p.sample(session: 1, generation: 3, filmTime: 2, controller: c))) }
do { var p = SubtitleCueProducer(session: 1); var k = SubtitleCueConsumer(session: 1); let c = ctl(cs)
    let a = p.sample(session: 1, generation: 0, filmTime: 2, controller: c)!
    k.consume(a)
    let r = p.advance()!; let b = p.sample(session: 1, generation: 1, filmTime: 2, controller: c)!
    row("D16", "reset batch dropped in transport, only the later batch delivered", "consume(b)=\(k.consume(b)) \(act(k))")
    row("D17", "then the reset batch arrives late (older sequence)", "consume(r)=\(k.consume(r)) \(act(k))") }
do { var p = SubtitleCueProducer(session: 1); var k = SubtitleCueConsumer(session: 1); let c = ctl(cs)
    let a = p.sample(session: 1, generation: 0, filmTime: 2, controller: c)!
    row("D18", "consume the same batch twice", "\(k.consume(a)) \(k.consume(a))")
    let a2 = SubtitleCueBatch(session: 1, generation: 0, sequence: 99, reset: false, events: [.disappeared(slot: .primary, identity: SubtitleController.CueIdentity(trackContentID: 0, cueIndex: 1))])
    row("D19", "disappear with a different trackContentID does not clear (stale fence)", "\(k.consume(a2)) \(act(k))")
    row("D20", "batch from another session", "\(k.consume(SubtitleCueBatch(session: 2, generation: 0, sequence: 100, reset: true, events: [])))")
    row("D21", "future generation without reset", "\(k.consume(SubtitleCueBatch(session: 1, generation: 4, sequence: 101, reset: false, events: [])))")
    row("D22", "future generation with reset, empty", "\(k.consume(SubtitleCueBatch(session: 1, generation: 4, sequence: 102, reset: true, events: []))) \(act(k))")
    row("D23", "older generation reset", "\(k.consume(SubtitleCueBatch(session: 1, generation: 3, sequence: 103, reset: true, events: [])))")
    row("D24", "same generation reset with higher sequence clears", "\(k.consume(SubtitleCueBatch(session: 1, generation: 4, sequence: 104, reset: true, events: []))) \(act(k))")
    row("D25", "closed batch fences the consumer", "\(k.consume(SubtitleCueBatch(session: 1, generation: 4, sequence: 105, reset: true, closed: true, events: []))) then \(k.consume(SubtitleCueBatch(session: 1, generation: 9, sequence: 106, reset: true, events: [])))") }
do { var k = SubtitleCueConsumer(session: 1)
    let id = SubtitleController.CueIdentity(trackContentID: 1, cueIndex: 1)
    let b = SubtitleCueBatch(session: 1, generation: 0, sequence: 1, reset: false, events: [.appeared(slot: .primary, identity: id, cue: C(1, 0, 1)), .disappeared(slot: .primary, identity: id)])
    k.consume(b); row("D26", "appear then disappear of the same identity in one batch", act(k))
    let b2 = SubtitleCueBatch(session: 1, generation: 0, sequence: 2, reset: false, events: [.disappeared(slot: .primary, identity: id), .appeared(slot: .primary, identity: id, cue: C(1, 0, 1))])
    k.consume(b2); row("D27", "disappear then appear (same identity)", act(k))
    row("D28", "sequence UInt64.max then any further batch", "\(k.consume(SubtitleCueBatch(session: 1, generation: 0, sequence: UInt64.max, reset: false, events: []))) \(k.consume(SubtitleCueBatch(session: 1, generation: 0, sequence: 3, reset: true, events: [])))") }
// ---------- VTTParser ----------
let H = "WEBVTT\n\n"
row("V01", "minimal cue", pv(H + "00:01.000 --> 00:02.000\nhi\n"))
row("V02", "no hours, 2-digit minutes", pv(H + "01:02.500 --> 01:03.000\nhi\n"))
row("V03", "with hours", pv(H + "01:00:00.000 --> 01:00:01.000\nhi\n"))
row("V04", "1-digit hours", pv(H + "1:00:00.000 --> 1:00:01.000\nhi\n"))
row("V05", "UTF-8 BOM", pv("\u{FEFF}" + H + "00:01.000 --> 00:02.000\nhi\n"))
row("V06", "CRLF endings", pv("WEBVTT\r\n\r\n00:01.000 --> 00:02.000\r\nhi\r\n\r\n00:03.000 --> 00:04.000\r\nyo\r\n"))
row("V07", "CR-only endings", pv("WEBVTT\r\r00:01.000 --> 00:02.000\rhi\r"))
row("V08", "mixed endings, \\r\\n\\r\\n then \\n\\n", pv("WEBVTT\r\n\r\n00:01.000 --> 00:02.000\nhi\n\n00:03.000 --> 00:04.000\r\nyo"))
row("V09", "cue settings", pv(H + "00:01.000 --> 00:02.000 line:90% position:50%,center size:80% align:start vertical:rl\nhi\n"))
row("V10", "unknown setting (spec: ignore; parser: refuse)", pv(H + "00:01.000 --> 00:02.000 foo:bar\nhi\n"))
row("V11", "duplicate setting", pv(H + "00:01.000 --> 00:02.000 size:10% size:20%\nhi\n"))
row("V12", "settings separated by tab", pv(H + "00:01.000 --> 00:02.000\tsize:10%\talign:end\nhi\n"))
row("V13", "NOTE block before and between cues", pv(H + "NOTE a comment\nsecond line\n\n00:01.000 --> 00:02.000\nhi\n\nNOTE\nmore\n\n00:03.000 --> 00:04.000\nyo\n"))
row("V14", "NOTE containing -->", pv(H + "NOTE 00:01.000 --> 00:02.000\n\n00:03.000 --> 00:04.000\nyo\n"))
row("V15", "missing blank line between cues", pv(H + "00:01.000 --> 00:02.000\nhi\n00:03.000 --> 00:04.000\nyo\n"))
row("V16", "missing blank line after WEBVTT header (cue timing on line 2)", pv("WEBVTT\n00:01.000 --> 00:02.000\nhi\n"))
row("V17", "overlapping cues kept in file order", pv(H + "00:01.000 --> 00:05.000\na\n\n00:02.000 --> 00:03.000\nb\n"))
row("V18", "out-of-order cues", pv(H + "00:05.000 --> 00:06.000\na\n\n00:01.000 --> 00:02.000\nb\n"))
row("V19", "equal start and end", pv(H + "00:01.000 --> 00:01.000\na\n"))
row("V20", "end before start", pv(H + "00:02.000 --> 00:01.000\na\n"))
row("V21", "identifier line", pv(H + "intro\n00:01.000 --> 00:02.000\nhi\n"))
row("V22", "identifier containing space and a colon", pv(H + "id: 1\n00:01.000 --> 00:02.000\nhi\n"))
row("V23", "empty document", pv(""))
row("V24", "only WEBVTT, no newline", pv("WEBVTT"))
row("V25", "WEBVTT with trailing text, tab and no space", pv("WEBVTT - title\n\n") + " | " + pv("WEBVTT\ttitle\n\n") + " | " + pv("WEBVTTx\n\n"))
row("V26", "lowercase webvtt and Turkish dotted/dotless forms", pv("webvtt\n\n") + " | " + pv("WEBVTT\n\nNOTE\u{0130}\n"))
row("V27", "text line is whitespace only (kept as cue text, not a blank line)", pv(H + "00:01.000 --> 00:02.000\n \nhi\n"))
row("V28", "cue with timing line but no text", pv(H + "00:01.000 --> 00:02.000\n\n00:03.000 --> 00:04.000\nyo\n"))
row("V29", "cue text contains -->", pv(H + "00:01.000 --> 00:02.000\na --> b\n"))
row("V30", "arrow without spaces in timing line", pv(H + "00:01.000-->00:02.000\nhi\n"))
row("V31", "milliseconds with 2 and 4 digits", pv(H + "00:01.00 --> 00:02.000\nhi\n") + " | " + pv(H + "00:01.0000 --> 00:02.000\nhi\n"))
row("V32", "comma decimal separator (SRT style)", pv(H + "00:01,000 --> 00:02,000\nhi\n"))
row("V33", "seconds 60 and minutes 60", pv(H + "00:60.000 --> 01:00.000\nhi\n") + " | " + pv(H + "60:00.000 --> 61:00.000\nhi\n"))
row("V34", "huge hours (19 digits, overflow Int) and 10-digit hours", pv(H + "9999999999999999999:00:00.000 --> 9999999999999999999:00:01.000\nhi\n") + " | " + pv(H + "9999999999:00:00.000 --> 9999999999:00:01.000\nhi\n"))
row("V35", "non-ASCII digits (Arabic-Indic) in timestamp", pv(H + "٠٠:٠١.٠٠٠ --> ٠٠:٠٢.٠٠٠\nhi\n"))
row("V36", "REGION block, then cue using region", pv("WEBVTT\n\nREGION\nid:r1\nwidth:40%\nlines:3\nregionanchor:0%,100%\nviewportanchor:10%,90%\nscroll:up\n\n00:01.000 --> 00:02.000 region:r1\nhi\n"))
row("V37", "REGION after first cue", pv(H + "00:01.000 --> 00:02.000\nhi\n\nREGION\nid:r1\n"))
row("V38", "STYLE block before cues; STYLE after cue", pv(H + "STYLE\n::cue { color: red }\n\n00:01.000 --> 00:02.000\nhi\n") + " | " + pv(H + "00:01.000 --> 00:02.000\nhi\n\nSTYLE\n::cue {}\n"))
row("V39", "inline tags and entities kept verbatim", pv(H + "00:01.000 --> 00:02.000\n<b>hi</b> &amp; <c.x>y</c> <00:01.500>z\n"))
row("V40", "line:-1 and line:0 and line:100.5%", pv(H + "00:01.000 --> 00:02.000 line:-1\nhi\n") + " | " + pv(H + "00:01.000 --> 00:02.000 line:0\nhi\n") + " | " + pv(H + "00:01.000 --> 00:02.000 line:100.5%\nhi\n"))
row("V41", "line:99999999999999999999 (Int overflow)", pv(H + "00:01.000 --> 00:02.000 line:99999999999999999999\nhi\n"))
row("V42", "position:50%,line-left (spec value)", pv(H + "00:01.000 --> 00:02.000 position:50%,line-left\nhi\n"))
row("V43", "extra blank lines and trailing blanks", pv(H + "\n\n\n00:01.000 --> 00:02.000\nhi\n\n\n\n"))
row("V44", "cue text empty line count, text with 3 lines", pv(H + "00:01.000 --> 00:02.000\na\nb\nc\n"))
row("V45", "NUL and U+2028 in text", pv(H + "00:01.000 --> 00:02.000\na\u{0}b\u{2028}c\n"))
row("V46", "line of exactly 65536 scalars OK, 65537 refused", {
    func f(_ n: Int) -> String { pv(H + "00:01.000 --> 00:02.000\n" + String(repeating: "a", count: n) + "\n").prefix(60).description }
    return f(65536) + " | " + f(65537) })
row("V47", "cue count limit: 200000 ok, 200001 refused (timing excluded)", {
    func f(_ n: Int) -> String { let r = VTTParser.parse(vtt(n)); switch r { case .success(let c): return "OK \(c.count)"; case .failure(let e): return "ERR \(e)" } }
    return f(200000) + " | " + f(200001) })
row("V48", "input over 16 MiB", { let s = H + "00:01.000 --> 00:02.000\n" + String(repeating: "a\n", count: 8_500_000); return String(describing: VTTParser.parse(s)).prefix(80).description })
row("V49", "tooManyLines: 1,000,001 blank lines", { String(describing: VTTParser.parse("WEBVTT\n" + String(repeating: "\n", count: 1_000_001))).prefix(80).description }())
row("V50", "header block with extra header line", pv("WEBVTT\nKind: captions\nLanguage: en\n\n00:01.000 --> 00:02.000\nhi\n"))
row("V51", "parseDocument cueInfo identifier/timingLine", { if let d = try? VTTParser.parseDocument(H + "a\n00:01.000 --> 00:02.000 align:end\nhi\n\n00:03.000 --> 00:04.000\nyo\n") { return d.cueInfo.map { "id=\($0.identifier ?? "nil") line=\($0.timingLine) align=\(String(describing: $0.settings.align))" }.joined(separator: "; ") }; return "ERR" }())
row("V52", "whitespace before timestamp (leading space on timing line)", pv(H + " 00:01.000 --> 00:02.000\nhi\n"))
row("V53", "form feed / no-break space as separator around -->", pv(H + "00:01.000\u{00A0}-->\u{00A0}00:02.000\nhi\n"))
row("V54", "cue id NOTE-prefixed 'NOTES' (not a note)", pv(H + "NOTES\n00:01.000 --> 00:02.000\nhi\n"))
row("V55", "timing line then arrow in identifier slot", pv(H + "a --> b\n00:01.000 --> 00:02.000\nhi\n"))
// ---------- end to end ----------
do { guard case .success(let cues) = VTTParser.parse(H + "00:01.000 --> 00:03.000\na\n\n00:03.000 --> 00:05.000\nb\n\n00:10.000 --> 00:12.000\nc\n") else { fatalError() }
    var p = SubtitleCueProducer(session: 1); var k = SubtitleCueConsumer(session: 1); let c = ctl(cues)
    var log: [String] = []
    for t in [0.0, 1.0, 2.9999, 3.0, 4.0, 5.0, 11.0] { if let b = p.sample(session: 1, generation: p.generation, filmTime: t, controller: c) { k.consume(b); log.append("t\(t):\(evs(b.events))") } }
    row("E01", "VTT file through producer and consumer, forward play", log.joined(separator: " ") + " -> " + act(k))
    var log2: [String] = []
    for t in [11.0, 1.5, 3.0, 12.0, 0.5] { let r = p.advance()!; k.consume(r); log2.append("seek\(t):\(evs(r.events))"); if let b = p.sample(session: 1, generation: p.generation, filmTime: t, controller: c) { k.consume(b); log2.append(evs(b.events)) }; log2.append("(\(act(k)))") }
    row("E02", "seeks around cues; each seek = advance then sample at target", log2.joined(separator: " ")) }
row("E03", "SubtitleTrack.load on .vtt (in2-76 F9)", {
    let dir = NSTemporaryDirectory() + "in2-81-" + String(getpid()) + "/"; try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    try? (H + "00:01.000 --> 00:02.000\nhi\n").write(toFile: dir + "a.vtt", atomically: true, encoding: .utf8)
    do { _ = try SubtitleTrack.load(path: dir + "a.vtt"); return "loaded" } catch { return "ERR \(error)".replacingOccurrences(of: dir, with: "<tmp>/") } }())

// ---------- embedded decoder identity (in the delivery path, outside the three named files) ----------
do { let d = EmbeddedCueDecoder(codec: .webvtt, header: nil, slot: .primary, trackContentID: 42)
    func one(_ txt: String, _ pts: Double) -> CueOutputEvent? { d.cues(payload: Data(txt.utf8), pts: pts, duration: 2).first }
    let a = one("first", 1)!, b = one("second", 3)!
    func idx(_ e: CueOutputEvent) -> String { if case .appeared(_, let id, let c) = e { return "id=(\(id.trackContentID),\(id.cueIndex)) \(c.lines)" }; return "?" }
    row("E04", "two successive embedded webvtt packets: identities", idx(a) + " | " + idx(b))
    if case .appeared(_, let ida, _) = a, case .appeared(_, _, _) = b {
        var k = SubtitleCueConsumer(session: 1)
        k.consume(SubtitleCueBatch(session: 1, generation: 0, sequence: 1, reset: false, events: [a]))
        k.consume(SubtitleCueBatch(session: 1, generation: 0, sequence: 2, reset: false, events: [b]))
        k.consume(SubtitleCueBatch(session: 1, generation: 0, sequence: 3, reset: false, events: [.disappeared(slot: .primary, identity: ida)]))
        row("E05", "cue A appears, cue B replaces it, then A's (late) disappear arrives: is B cleared?", act(k) + " B-still-shown=\(k.primary != nil)") }
    row("E06", "embedded webvtt packet whose text contains -->", "\(d.cues(payload: Data("a --> b".utf8), pts: 1, duration: 1).count) events")
    row("E07", "embedded webvtt packet with 2 text lines", "\(d.cues(payload: Data("a\nb".utf8), pts: 1, duration: 1).count) events") }
row("E08", "VTT file with BOM read the way load() reads files (String(data:encoding:.utf8)) then parsed", {
    let data = Data([0xEF, 0xBB, 0xBF]) + Data((H + "00:01.000 --> 00:02.000\nhi\n").utf8)
    guard let t = String(data: data, encoding: .utf8) else { return "decode nil" }
    return "firstScalarIsBOM=\(t.unicodeScalars.first == "\u{FEFF}") " + pv(t) }())
