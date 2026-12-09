// 1ns-167: port of the returns/in2-55 main.swift checks (DecodePathCounter,
// backlog G-002, M1a counter 1) into the existing gorav open-url-tests
// target, in the style of the target: check(label, ok) bumps the shared
// passed/failed counters. No product file is changed; the modules under
// test (DecodePathCounter.swift from returns/in2-55, GorAVLogLines.swift
// from returns/in2-52, both byte-identical) ride as target sources until
// goreda's git mv into Sources/GorAVCore.
import Foundation

enum DecodePathPortChecks {
    static func run() {
        // 1 first frame zero-copy: line with yes
        var a = DecodePathCounter()
        check("decodepath.new counter is at zero", a.zeroCopyFrames == 0 && a.cpuFrames == 0)
        let l1 = a.note(zeroCopy: true, reason: nil)
        check("decodepath.first frame yes: line with zero-copy=yes", l1 == "[gorav] decode vt zero-copy=yes reason=none")
        check("decodepath.line equals the formatter output byte for byte", l1 == GorAVLogLines.decodeLine(zeroCopy: true, reason: nil))
        // 2 second frame nil
        check("decodepath.second frame: nil", a.note(zeroCopy: true, reason: nil) == nil)
        check("decodepath.third frame (cpu, with a reason): still nil, no second line", a.note(zeroCopy: false, reason: "vt-unavailable-platform") == nil)
        check("decodepath.counters exact after three frames (2 zero-copy, 1 cpu)", a.zeroCopyFrames == 2 && a.cpuFrames == 1)

        // 3 first frame no: line with the token reason
        var b = DecodePathCounter()
        let l2 = b.note(zeroCopy: false, reason: "vt-native-payload-refused")
        check("decodepath.first frame no: line with zero-copy=no and the token reason", l2 == "[gorav] decode vt zero-copy=no reason=vt-native-payload-refused")
        check("decodepath.a later zero-copy frame does not print a second line", b.note(zeroCopy: true, reason: nil) == nil)
        check("decodepath.counters exact (1, 1)", b.zeroCopyFrames == 1 && b.cpuFrames == 1)

        // 4 nil reason prints the default
        var c = DecodePathCounter()
        check("decodepath.first frame no with nil reason: default placeholder none", c.note(zeroCopy: false, reason: nil) == "[gorav] decode vt zero-copy=no reason=none")
        var c2 = DecodePathCounter()
        check("decodepath.reason is passed through unchanged, even with zero-copy yes", c2.note(zeroCopy: true, reason: "x-token") == "[gorav] decode vt zero-copy=yes reason=x-token")
        var c3 = DecodePathCounter()
        check("decodepath.empty reason is passed through, not replaced", c3.note(zeroCopy: false, reason: "") == "[gorav] decode vt zero-copy=no reason=")

        // 5 reset then first frame emits again, counters cleared
        a.reset()
        check("decodepath.reset clears both counters", a.zeroCopyFrames == 0 && a.cpuFrames == 0)
        let l3 = a.note(zeroCopy: false, reason: "vt-unavailable-platform")
        check("decodepath.after reset the first frame emits a line again (this time no)", l3 == "[gorav] decode vt zero-copy=no reason=vt-unavailable-platform")
        check("decodepath.and only that first frame", a.note(zeroCopy: false, reason: nil) == nil)
        a.reset(); a.reset()
        check("decodepath.reset twice in a row is the same as once: next frame emits", a.note(zeroCopy: true, reason: nil) != nil)

        // 6 counters exact after a mixed run
        var m = DecodePathCounter()
        var lines = 0
        let pattern: [Bool] = [false, true, true, false, false, true, true, true, false, true]
        for z in pattern { if m.note(zeroCopy: z, reason: z ? nil : "t") != nil { lines += 1 } }
        check("decodepath.mixed run of 10 frames: 6 zero-copy, 4 cpu, exactly one line", m.zeroCopyFrames == 6 && m.cpuFrames == 4 && lines == 1)
        var big = DecodePathCounter()
        var bigLines = 0
        for i in 0..<10_000 { if big.note(zeroCopy: i % 3 != 0, reason: nil) != nil { bigLines += 1 } }
        check("decodepath.10000 frames: counts add up (6666 zero-copy, 3334 cpu), one line", big.zeroCopyFrames + big.cpuFrames == 10_000 && big.cpuFrames == 3334 && bigLines == 1)
    }
}
