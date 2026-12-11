// 1ns-253 v4 (CALLER-video) counting runner, in the required shape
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

import GorAVMetalPresenter

enum PresentLogRunner {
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
    let path = NSTemporaryDirectory() + "gorav-253-capture-\(UUID().uuidString).txt"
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

let openLine = MetalPresenterLogLine.line(for: .open(session: 3, generation: 1))
let firstLine = MetalPresenterLogLine.line(for: .load(drawableWidth: 1920, drawableHeight: 1080))
let refuseLine = MetalPresenterLogLine.line(for: .refuse(reason: "staleTicket"))
let errorLine = MetalPresenterLogLine.line(for: .error(kind: "noDrawable"))

check(openLine == "[gorav] present open session=3 gen=1", "V1 open exact text")
check(firstLine == "[gorav] present load drawable=1920x1080", "V2 load exact text")
check(refuseLine == "[gorav] present refuse reason=staleTicket", "V3 refuse exact text")
check(errorLine == "[gorav] present error kind=noDrawable", "V4 error exact text")
check([openLine, firstLine, refuseLine, errorLine].allSatisfy { $0.hasPrefix("[gorav] present ") }, "V5 prefix on every event")
check([openLine, firstLine, refuseLine, errorLine].allSatisfy { !$0.contains("\n") }, "V6 single-line invariant")
check(!firstLine.contains("uploads=") && !firstLine.contains("visible="), "V7 the line names the event, not a counter dump")

// V8 the sink receives exactly the formatter strings, in order, unchanged
let box = LogBox()
let sink: GorAVLogSink = { box.add($0) }
let events: [MetalPresenterLogEvent] = [
    .open(session: 3, generation: 1),
    .load(drawableWidth: 1920, drawableHeight: 1080),
    .refuse(reason: "staleTicket"),
    .error(kind: "noDrawable"),
]
for e in events { MetalPresenterLogLine.emit(e, to: sink) }
check(box.all == [openLine, firstLine, refuseLine, errorLine], "V8 sink receives the formatter strings in order")

// V9 a nil sink is silent: no output, no crash, nothing in the captured file
let box2 = LogBox()
let nilOut = captureStdout { for e in events { MetalPresenterLogLine.emit(e, to: nil) } }
check(box2.all.isEmpty && nilOut.isEmpty, "V9 nil sink emits nothing")

// V10 the 600-second fixture: 14400 frame ticks at 24 fps, 4 events, 4 lines
let eventTicks: [Int: MetalPresenterLogEvent] = [
    0: .open(session: 3, generation: 1),
    1: .load(drawableWidth: 1920, drawableHeight: 1080),
    7200: .refuse(reason: "staleTicket"),
    14399: .error(kind: "noDrawable"),
]
let fixtureBox = LogBox()
let fixtureSink: GorAVLogSink = { fixtureBox.add($0) }
for tick in 0..<14400 {
    if let e = eventTicks[tick] { MetalPresenterLogLine.emit(e, to: fixtureSink) }
}
check(fixtureBox.all.count == 4, "V10 four lines for four events across 14400 frames")

// V11 the same ten-minute window stays under the fifty-line budget
check(fixtureBox.all.count < 50, "V11 under 50 lines over 600 s at 24 fps")

// V12 a frame with no event produces nothing at all
check(MetalPresenterLogLine.line(for: nil) == nil, "V12 no line for a frame with no event")

// V13 the formatter is deterministic
check(MetalPresenterLogLine.line(for: .load(drawableWidth: 1920, drawableHeight: 1080)) == firstLine, "V13 deterministic")

// V14 half one: with nothing injected, the module's own default sink puts the
// line in the file fd 1 points at. Fails if the default is nil or silent.
let defaultOut = captureStdout {
    MetalPresenterLogLine.emit(.load(drawableWidth: 1920, drawableHeight: 1080), to: MetalPresenterLogLine.defaultSink)
}
check(defaultOut == firstLine + "\n", "V14 the default sink reaches the file the shell's dup2 opens")

// V15 half two: with a sink supplied that drops the line, that file stays
// empty. Fails if the emitter ignores its sink and prints on its own.
let swallowedOut = captureStdout {
    MetalPresenterLogLine.emit(.load(drawableWidth: 1920, drawableHeight: 1080), to: { _ in })
}
check(swallowedOut.isEmpty, "V15 a supplied swallowing sink leaves that file empty")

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
    static func main() { PresentLogRunner.main() }
}
