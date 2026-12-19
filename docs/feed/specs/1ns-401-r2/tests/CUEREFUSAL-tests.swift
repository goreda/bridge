import Foundation
import GorAVSubtitles

// Acceptance for 1ns-326: a packet that produces no cue says why.
// Base arm: this file does not compile against the base EmbeddedCuePacket.swift, because
// CueDecodeRefusal and cuesChecked do not exist there - the red arm is by construction.

var pass = 0
var fail = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok {
        pass += 1
        print("PASS \(name)")
    } else {
        fail += 1
        print("FAIL \(name) \(detail())")
    }
}

let decoder = EmbeddedCueDecoder(codec: .srt, header: nil)
let body = Data("a subtitle line".utf8)

// 1. the five refusals are told apart
check("non-finite pts is named",
      decoder.cuesChecked(payload: body, pts: .nan, duration: 1.0) == .failure(.nonFiniteTiming))
check("non-finite duration is named",
      decoder.cuesChecked(payload: body, pts: 1.0, duration: .infinity) == .failure(.nonFiniteTiming))
check("zero duration is named",
      decoder.cuesChecked(payload: body, pts: 1.0, duration: 0) == .failure(.nonPositiveDuration))
check("negative duration is named",
      decoder.cuesChecked(payload: body, pts: 1.0, duration: -1) == .failure(.nonPositiveDuration))
check("an empty payload is named",
      decoder.cuesChecked(payload: Data(), pts: 1.0, duration: 1.0) == .failure(.emptyPayload))
check("bytes that are not UTF-8 are named",
      decoder.cuesChecked(payload: Data([0xFF, 0xFE, 0x00]), pts: 1.0, duration: 1.0) == .failure(.notUTF8))
check("a parser refusal is named",
      decoder.cuesChecked(payload: Data("1\n00:00:02,000 --> 00:00:03,000\nx".utf8),
                          pts: 1.0, duration: 1.0) == .failure(.parserRefused))

// 2. a good packet still decodes, with the timing the caller gave
switch decoder.cuesChecked(payload: body, pts: 4.0, duration: 2.5) {
case .success(let events):
    check("a good packet decodes one cue", events.count == 1)
    if case .appeared(_, _, let cue) = events[0] {
        check("the cue starts at pts", cue.startSeconds == 4.0)
        check("the cue ends at pts plus duration", cue.endSeconds == 6.5)
    } else {
        check("the event is an appeared cue", false)
    }
case .failure(let why):
    check("a good packet decodes one cue", false, "refused \(why)")
}

// 3. cues() is unchanged for callers that do not want the reason
check("cues() still answers [] on a refusal",
      decoder.cues(payload: Data(), pts: 1.0, duration: 1.0).isEmpty)
check("cues() still answers the cue on success",
      decoder.cues(payload: body, pts: 4.0, duration: 2.5).count == 1)

// 4. the session counts the refusal and names it
let session = EmbeddedCueSession()
_ = session.registerStream(index: 3, avcodecName: "subrip", header: nil)
let refused = session.packet(streamIndex: 3, payload: Data(), pts: 1.0, duration: 1.0)
check("the session returns no events for a refused packet", refused.isEmpty)
check("the session counts the refusal", session.counters.cuesRefused == 1)
check("the session names the refusal", session.lastRefusal == .emptyPayload)
let shown = session.packet(streamIndex: 3, payload: body, pts: 1.0, duration: 1.0)
check("the session still routes a good packet", shown.count == 1)
check("a good packet clears the refusal", session.lastRefusal == nil)

if pass == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
if fail > 0 {
    print("CHECKS_FAILED n=\(fail)")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(pass)")
