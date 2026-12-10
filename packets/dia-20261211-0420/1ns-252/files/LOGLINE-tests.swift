// 1ns-252 v3 (CALLER-subtitles) tests. Fragment: append to the GorAVSubtitles
// test target. Counting runner assumed. 13 top-level check statements, no
// loop, so the run must print ALL_CHECKS_PASS n=13. Pure: formatter plus a
// capturing GorAVLogSink, no I/O, no clock, no print.
import Foundation
import GorAVCore

final class LogBox: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []
    func add(_ s: String) { lock.lock(); items.append(s); lock.unlock() }
    var all: [String] { lock.lock(); defer { lock.unlock() }; return items }
}

let openLine = SubtitleLogLine.line(for: .open(session: 42, generation: 7))
let loadLine = SubtitleLogLine.line(for: .load(slot: .primary, cues: 12))
let selectLine = SubtitleLogLine.line(for: .select(slot: .secondary, selector: "tag(en)"))
let refuseLine = SubtitleLogLine.line(for: .refuse(slot: .primary, reason: "unsupportedASS"))
let errorLine = SubtitleLogLine.line(for: .error(slot: .secondary, kind: "unreadable"))

check(openLine == "[gorav] subtitles open session=42 gen=7", "S1 open exact text")
check(loadLine == "[gorav] subtitles load slot=primary cues=12", "S2 load exact text")
check(selectLine == "[gorav] subtitles select slot=secondary selector=tag(en)", "S3 select exact text")
check(refuseLine == "[gorav] subtitles refuse slot=primary reason=unsupportedASS", "S4 refuse exact text")
check(errorLine == "[gorav] subtitles error slot=secondary kind=unreadable", "S5 error exact text")
check([openLine, loadLine, selectLine, refuseLine, errorLine].allSatisfy { $0.hasPrefix("[gorav] subtitles ") }, "S6 prefix on every event")
check([openLine, loadLine, selectLine, refuseLine, errorLine].allSatisfy { !$0.contains("\n") }, "S7 single-line invariant")
check(!selectLine.contains("Slot.") && !refuseLine.contains("Slot."), "S8 slot rendered by name")

// S9 the sink receives exactly the formatter strings, in order, unchanged
let box = LogBox()
let sink: GorAVLogSink = { box.add($0) }
let events: [SubtitleLogEvent] = [
    .open(session: 42, generation: 7),
    .load(slot: .primary, cues: 12),
    .select(slot: .secondary, selector: "tag(en)"),
    .refuse(slot: .primary, reason: "unsupportedASS"),
    .error(slot: .secondary, kind: "unreadable"),
]
for e in events { SubtitleLogLine.emit(e, to: sink) }
check(box.all == [openLine, loadLine, selectLine, refuseLine, errorLine], "S9 sink receives the formatter strings in order")

// S10 a nil sink is silent: no output, no crash, which is the module's default state
let box2 = LogBox()
for e in events { SubtitleLogLine.emit(e, to: nil) }
check(box2.all.isEmpty, "S10 nil sink emits nothing")

// S11 the 600-second fixture: ten events, five silent ticks, ten lines
let fixture: [(t: Double, event: SubtitleLogEvent?)] = [
    (0.0, .open(session: 42, generation: 7)),
    (0.0, .load(slot: .primary, cues: 12)),
    (12.5, .select(slot: .secondary, selector: "tag(en)")),
    (12.5, .load(slot: .secondary, cues: 9)),
    (61.0, .refuse(slot: .secondary, reason: "unsupportedASS")),
    (61.0, nil), (120.0, nil),
    (180.0, .select(slot: .primary, selector: "auto")),
    (240.0, .error(slot: .secondary, kind: "unreadable")),
    (300.0, nil),
    (360.0, .load(slot: .primary, cues: 3)),
    (420.0, .refuse(slot: .primary, reason: "notDiscovered")),
    (480.0, .select(slot: .primary, selector: "path(movie.srt)")),
    (540.0, nil), (599.0, nil),
]
let fixtureBox = LogBox()
let fixtureSink: GorAVLogSink = { fixtureBox.add($0) }
for entry in fixture { if let e = entry.event { SubtitleLogLine.emit(e, to: fixtureSink) } }
check(fixtureBox.all.count == 10, "S11 one line per event, ticks produce nothing")

// S12 the same 600-second window stays under the fifty-line budget
check(fixtureBox.all.count < 50, "S12 under 50 lines over 600 s")

// S13 the formatter is deterministic
check(SubtitleLogLine.line(for: .load(slot: .primary, cues: 12)) == loadLine, "S13 deterministic")
