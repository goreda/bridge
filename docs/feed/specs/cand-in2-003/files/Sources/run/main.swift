// cand-in2-003 acceptance: a decode-path change mid-session must be nameable.
// Build with the packet (cd files && swift run run). One line per check, one result
// line, exit 1 on any failure. No logger, no GPU, no media.
import Foundation
import GorAVCore

var checks = 0
var failures = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    checks += 1
    if ok { print("\(name) PASS") } else { failures += 1; print("\(name) FAIL \(detail())") }
}

// S1: the first admitted frame emits the decode line, and it is the formatter's own.
do {
    var c = DecodePathCounter()
    let line = c.note(zeroCopy: true, reason: nil)
    check("S1.firstLine",
          line == GorAVLogLines.decodeLine(zeroCopy: true, reason: nil)
            && c.zeroCopyFrames == 1 && c.cpuFrames == 0
            && c.currentPath == .zeroCopy && c.pathChanges == 0,
          "line=\(String(describing: line)) path=\(String(describing: c.currentPath)) changes=\(c.pathChanges)")
}

// S2: the second frame on the same path emits nothing, and the counters still count it.
do {
    var c = DecodePathCounter()
    c.note(zeroCopy: true)
    let second = c.note(zeroCopy: true)
    check("S2.samePathSilent", second == nil && c.zeroCopyFrames == 2 && c.pathChanges == 0,
          "second=\(String(describing: second)) frames=\(c.zeroCopyFrames) changes=\(c.pathChanges)")
}

// S3: a change to the CPU path does not change what `note` returns - and it is recorded.
do {
    var c = DecodePathCounter()
    c.note(zeroCopy: true)
    let changed = c.note(zeroCopy: false, reason: "vt-native-payload-refused")
    check("S3.changeRecorded",
          changed == nil && c.pathChanges == 1 && c.currentPath == .cpu && c.cpuFrames == 1,
          "returned=\(String(describing: changed)) changes=\(c.pathChanges) path=\(String(describing: c.currentPath))")
}

// S4: the change has a line of its own, naming the path and the count.
do {
    var c = DecodePathCounter()
    c.note(zeroCopy: true)
    c.note(zeroCopy: false)
    let line = c.pathChangeLine()
    check("S4.changeLine",
          line == "[gorav] decode vt path-change to=cpu changes=1",
          "line=\(String(describing: line))")
}

// S5: a change back is counted again, and the line follows the path.
do {
    var c = DecodePathCounter()
    c.note(zeroCopy: true)
    c.note(zeroCopy: false)
    c.note(zeroCopy: true)
    check("S5.changeBack",
          c.pathChanges == 2 && c.currentPath == .zeroCopy
            && c.pathChangeLine() == "[gorav] decode vt path-change to=zero-copy changes=2",
          "changes=\(c.pathChanges) line=\(String(describing: c.pathChangeLine()))")
}

// S6: with no change there is no change line - silence, not an empty sentence.
do {
    var c = DecodePathCounter()
    c.note(zeroCopy: false)
    check("S6.noChangeNoLine", c.pathChangeLine() == nil, "line=\(String(describing: c.pathChangeLine()))")
}

// S7: reset rearms everything: counters, the once-per-open line, the path and the changes.
do {
    var c = DecodePathCounter()
    c.note(zeroCopy: true)
    c.note(zeroCopy: false)
    c.reset()
    let afterReset = c.pathChangeLine() == nil && c.currentPath == nil && c.pathChanges == 0
        && c.zeroCopyFrames == 0 && c.cpuFrames == 0
    let line = c.note(zeroCopy: false, reason: "vt-unavailable-platform")
    check("S7.resetRearms",
          afterReset && line == GorAVLogLines.decodeLine(zeroCopy: false, reason: "vt-unavailable-platform"),
          "afterReset=\(afterReset) line=\(String(describing: line))")
}

// S8: the first frame after reset is not a change.
do {
    var c = DecodePathCounter()
    c.note(zeroCopy: true)
    c.reset()
    c.note(zeroCopy: false)
    check("S8.firstAfterResetIsNotAChange", c.pathChanges == 0 && c.currentPath == .cpu,
          "changes=\(c.pathChanges)")
}

// S9: a nil reason still prints the placeholder, and the change line is unaffected.
do {
    var c = DecodePathCounter()
    let line = c.note(zeroCopy: false, reason: nil)
    c.note(zeroCopy: true)
    check("S9.placeholder",
          line == "[gorav] decode vt zero-copy=no reason=none"
            && c.pathChangeLine() == "[gorav] decode vt path-change to=zero-copy changes=1",
          "line=\(String(describing: line)) change=\(String(describing: c.pathChangeLine()))")
}

// S10: a reason is passed through unchanged, including a token with a dash.
do {
    var c = DecodePathCounter()
    let line = c.note(zeroCopy: true, reason: "vt-unavailable-platform")
    check("S10.reasonPassthrough",
          line == "[gorav] decode vt zero-copy=yes reason=vt-unavailable-platform",
          "line=\(String(describing: line))")
}

print("DECODEPATH CHECKS n=\(checks) failures=\(failures)")
if failures == 0 {
    print("ALL_CHECKS_PASS n=\(checks)")
    exit(0)
} else {
    print("FAILURES=\(failures) of \(checks)")
    exit(1)
}
