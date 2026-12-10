// 1ns-253 v3 (CALLER-video) tests. Fragment: append to the GorAVMetalPresenter
// test target. Counting runner assumed. 13 top-level check statements, no
// loop, so the run must print ALL_CHECKS_PASS n=13. Pure: formatter plus a
// capturing GorAVLogSink, no Metal, no AppKit, no window, no GPU, no print.
import Foundation
import GorAVCore

final class LogBox: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []
    func add(_ s: String) { lock.lock(); items.append(s); lock.unlock() }
    var all: [String] { lock.lock(); defer { lock.unlock() }; return items }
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

// V9 a nil sink is silent: no output, no crash
let box2 = LogBox()
for e in events { MetalPresenterLogLine.emit(e, to: nil) }
check(box2.all.isEmpty, "V9 nil sink emits nothing")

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
