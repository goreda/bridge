// 1ns-252 v4 (CALLER-subtitles) counting runner, in the required shape
// (packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift). The 15
// assertions and their comments below are the fragment byte for byte at
// their original indentation; only the fragment's header paragraph is
// replaced by this one. ALL_CHECKS_PASS n=15 on success, FAILURES=n on
// failure, a zero-check run prints ALL_CHECKS_PASS n=0 and exits 1.

import Foundation
#if canImport(Glibc)
import Glibc
#else
import Darwin
#endif
import GorAVCore

import GorAVSubtitles

enum LogLineRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
final class LogBox: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []
    func add(_ s: String) { lock.lock(); items.append(s); lock.unlock() }
    var all: [String] { lock.lock(); defer { lock.unlock() }; return items }
}

// Runs `body` with fd 1 pointing at a fresh file, the same shape the shell uses
// at Controller/Session.swift:143-181, and returns what landed in the file.
func captureStdout(_ body: () -> Void) -> String {
    let path = NSTemporaryDirectory() + "gorav-252-capture-\(UUID().uuidString).txt"
    let fd = open(path, O_CREAT | O_TRUNC | O_WRONLY, 0o644)
    if fd < 0 { return "<<capture failed to open>>" }
    fflush(stdout)
    let saved = dup(1)
    dup2(fd, 1)
    body()
    fflush(stdout)
    dup2(saved, 1)
    close(saved)
    close(fd)
    let out = (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
    try? FileManager.default.removeItem(atPath: path)
    return out
}

let openLine = SubtitleLogLine.line(for: .open(session: 42, generation: 7))
let loadLine = SubtitleLogLine.line(for: .load(slot: .primary, cues: 12))
let selectLine = SubtitleLogLine.line(for: .select(slot: .secondary, selector: .sidecar))
let refuseLine = SubtitleLogLine.line(for: .refuse(slot: .primary, reason: "unsupportedASS"))
let errorLine = SubtitleLogLine.line(for: .error(slot: .secondary, kind: "unreadable"))

check(openLine == "[gorav] subtitles open session=42 gen=7", "S1 open exact text")
check(loadLine == "[gorav] subtitles load slot=primary cues=12", "S2 load exact text")
check(selectLine == "[gorav] subtitles select slot=secondary selector=sidecar", "S3 select exact text")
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
    .select(slot: .secondary, selector: .sidecar),
    .refuse(slot: .primary, reason: "unsupportedASS"),
    .error(slot: .secondary, kind: "unreadable"),
]
for e in events { SubtitleLogLine.emit(e, to: sink) }
check(box.all == [openLine, loadLine, selectLine, refuseLine, errorLine], "S9 sink receives the formatter strings in order")

// S10 a nil sink is silent: no output, no crash, and nothing in the captured file
let box2 = LogBox()
let nilOut = captureStdout { for e in events { SubtitleLogLine.emit(e, to: nil) } }
check(box2.all.isEmpty && nilOut.isEmpty, "S10 nil sink emits nothing")

// S11 the 600-second fixture: ten events, five silent ticks, ten lines
let fixture: [(t: Double, event: SubtitleLogEvent?)] = [
    (0.0, .open(session: 42, generation: 7)),
    (0.0, .load(slot: .primary, cues: 12)),
    (12.5, .select(slot: .secondary, selector: .sidecar)),
    (12.5, .load(slot: .secondary, cues: 9)),
    (61.0, .refuse(slot: .secondary, reason: "unsupportedASS")),
    (61.0, nil), (120.0, nil),
    (180.0, .select(slot: .primary, selector: .embedded)),
    (240.0, .error(slot: .secondary, kind: "unreadable")),
    (300.0, nil),
    (360.0, .load(slot: .primary, cues: 3)),
    (420.0, .refuse(slot: .primary, reason: "notDiscovered")),
    (480.0, .select(slot: .primary, selector: .sidecar)),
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

// S14 half one: with nothing injected, the module's own default sink puts the
// line in the file fd 1 points at. Fails if the default is nil or silent.
let defaultOut = captureStdout { SubtitleLogLine.emit(.load(slot: .primary, cues: 12), to: SubtitleLogLine.defaultSink) }
check(defaultOut == loadLine + "\n", "S14 the default sink reaches the file the shell's dup2 opens")

// S15 half two: with a sink supplied that drops the line, that file stays
// empty. Fails if the emitter ignores its sink and prints on its own.
let swallowedOut = captureStdout { SubtitleLogLine.emit(.load(slot: .primary, cues: 12), to: { _ in }) }
check(swallowedOut.isEmpty, "S15 a supplied swallowing sink leaves that file empty")

        if passed + failed == 0 {
            print("ALL_CHECKS_PASS n=0")
            exit(1)
        }
        if failed == 0 {
            print("ALL_CHECKS_PASS n=\(passed)")
            exit(0)
        }
        print("FAILURES=\(failed)")
        exit(1)
    }
}

@main
struct Main {
    static func main() { LogLineRunner.main() }
}
