// Witness for implement-packet-outcome-names-why-no-cue. In-module, Foundation only.
import Foundation

var bad = 0
func expect(_ name: String, _ ok: Bool) {
    if !ok { bad += 1; print("WITNESS FAIL \(name)") } else { print("WITNESS PASS \(name)") }
}
let session = EmbeddedCueSession()
_ = session.registerStream(index: 1, avcodecName: "subrip", header: nil)
let payload = Data("Hello".utf8)

// 1. an unknown stream names itself, and the counter still counts it
expect("unknown-stream", {
    if case .refused(.unknownStream(7)) = session.packetOutcome(streamIndex: 7, payload: payload, pts: 1, duration: 2) { return true }
    return false
}())
expect("unknown-stream-counted", session.counters.packetsUnknownStream == 1)

// 2. a registered but unselected stream names itself
expect("unselected-stream", {
    _ = session.registerStream(index: 2, avcodecName: "webvtt", header: nil)
    if case .refused(.unselectedStream(2)) = session.packetOutcome(streamIndex: 2, payload: payload, pts: 1, duration: 2) { return true }
    return false
}())
expect("unselected-stream-counted", session.counters.packetsUnselected == 1)

// 3. a decoder refusal carries the decoder's own reason, and lastRefusal keeps it
expect("decoder-refusal", {
    if case .refused(.decoder(.emptyPayload)) = session.packetOutcome(streamIndex: 1, payload: Data(), pts: 1, duration: 2) { return true }
    return false
}())
expect("decoder-refusal-recorded", session.lastRefusal == .emptyPayload && session.counters.cuesRefused == 1)

// 4. a good packet answers its events, and the shipped read returns the same count
expect("good-packet", {
    if case .events(let events) = session.packetOutcome(streamIndex: 1, payload: payload, pts: 1, duration: 2) { return events.count == 1 }
    return false
}())
expect("good-packet-shipped-read", session.packet(streamIndex: 1, payload: payload, pts: 1, duration: 2).count == 1)

if bad != 0 { print("WITNESS FAILURES \(bad)"); exit(1) }
print("WITNESS CLEAN 6")
