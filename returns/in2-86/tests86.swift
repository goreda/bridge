import Foundation
import GorAVSubtitles
// in2-86 tests for the decoder identity counter (patched module only; the old API is checked too).
final class C: @unchecked Sendable { var pass = 0; var fail = 0 }
let c = C()
func check(_ n: String, _ ok: Bool) { if ok { c.pass += 1; print("PASS \(n)") } else { c.fail += 1; print("FAIL \(n)") } }
typealias ID = SubtitleController.CueIdentity
nonisolated(unsafe) var seq: UInt64 = 0
func batch(_ gen: UInt64, reset: Bool = false, _ ev: [CueOutputEvent]) -> SubtitleCueBatch { seq += 1; return SubtitleCueBatch(session: 1, generation: gen, sequence: seq, reset: reset, events: ev) }
func idOf(_ e: CueOutputEvent) -> ID { if case .appeared(_, let id, _) = e { return id }; fatalError() }
func cueOf(_ e: CueOutputEvent) -> SubtitleCue { if case .appeared(_, _, let q) = e { return q }; fatalError() }
func payload(_ c: EmbeddedCueDecoder.Codec, _ text: String) -> Data { c == .ass ? Data("0,0,Default,,0,0,0,,\(text)".utf8) : Data(text.utf8) }
for (name, codec) in [("srt", EmbeddedCueDecoder.Codec.srt), ("ass", .ass), ("vtt", .webvtt)] {
    func mk(_ track: UInt64 = 42) -> EmbeddedCueDecoder { EmbeddedCueDecoder(codec: codec, header: nil, slot: .primary, trackContentID: track) }
    var d = mk()
    check("\(name) fresh decoder counter is 0", d.identityCounter == 0)
    let A = d.decode(payload: payload(codec, "alpha"), pts: 1, duration: 1)[0]
    let B = d.decode(payload: payload(codec, "alpha"), pts: 5, duration: 1)[0]
    check("\(name) second packet after an end gets a new identity (1 then 2)", idOf(A).cueIndex == 1 && idOf(B).cueIndex == 2 && idOf(A) != idOf(B))
    check("\(name) same text twice: identities differ, cue text equal", idOf(A) != idOf(B) && cueOf(A).text == cueOf(B).text)
    var k = SubtitleCueConsumer(session: 1)
    _ = k.consume(batch(0, [A])); _ = k.consume(batch(0, [B])); _ = k.consume(batch(0, [.disappeared(slot: .primary, identity: idOf(A))]))
    check("\(name) disappear for the first while the second shows: second stays", k.primary?.cue.text == "alpha" && k.primary?.identity == idOf(B))
    _ = k.consume(batch(0, [.disappeared(slot: .primary, identity: idOf(B))]))
    check("\(name) disappear for the second hides it", k.primary == nil)
    // seek: counter not reset keeps ids unique across the seek
    var k2 = SubtitleCueConsumer(session: 1)
    var d2 = mk()
    let P = d2.decode(payload: payload(codec, "alpha"), pts: 1, duration: 2)[0]
    _ = k2.consume(batch(0, [P])); _ = k2.consume(batch(1, reset: true, [.disappeared(slot: .primary, identity: idOf(P))]))
    let P2 = d2.decode(payload: payload(codec, "alpha"), pts: 1, duration: 2)[0]
    _ = k2.consume(batch(1, [P2])); _ = k2.consume(batch(1, [.disappeared(slot: .primary, identity: idOf(P))]))
    check("\(name) seek without counter reset: stale same-generation expiry does not hide the re-decoded cue", k2.primary?.cue.text == "alpha" && idOf(P2).cueIndex == 2)
    // seek with reset: ids restart at 1
    d2.resetIdentityCounter()
    check("\(name) resetIdentityCounter sets the counter to 0", d2.identityCounter == 0)
    let P3 = d2.decode(payload: payload(codec, "alpha"), pts: 1, duration: 2)[0]
    check("\(name) after the reset the next packet gets index 1 again", idOf(P3).cueIndex == 1 && idOf(P3) == idOf(P))
    // a packet that yields nothing does not use an index
    var d3 = mk()
    check("\(name) empty payload yields no event", d3.decode(payload: Data(), pts: 1, duration: 1).isEmpty)
    check("\(name) NaN pts yields no event", d3.decode(payload: payload(codec, "x"), pts: .nan, duration: 1).isEmpty)
    check("\(name) failed packets leave the counter at 0", d3.identityCounter == 0)
    let first = d3.decode(payload: payload(codec, "x"), pts: 1, duration: 1)[0]
    check("\(name) first good packet after failures gets index 1", idOf(first).cueIndex == 1 && d3.identityCounter == 1)
    // two decoders count independently; track id is kept
    var da = mk(1), db = mk(2)
    let ea = da.decode(payload: payload(codec, "x"), pts: 1, duration: 1)[0], eb = db.decode(payload: payload(codec, "x"), pts: 1, duration: 1)[0]
    check("\(name) two decoders: independent counters, track id kept", idOf(ea) == ID(trackContentID: 1, cueIndex: 1) && idOf(eb) == ID(trackContentID: 2, cueIndex: 1))
    // old API unchanged
    let old = mk().cues(payload: payload(codec, "alpha"), pts: 1, duration: 2)[0]
    check("\(name) old cues(payload:pts:duration:) keeps index 1", idOf(old).cueIndex == 1 && cueOf(old).index == 1)
    let ex = mk().cues(payload: payload(codec, "alpha"), pts: 1, duration: 2, index: 7)[0]
    check("\(name) explicit index is used", idOf(ex).cueIndex == 7 && cueOf(ex).index == 7)
    // content unchanged by the counter: only the index differs
    var dd = mk(); _ = dd.decode(payload: payload(codec, "warm"), pts: 0, duration: 1)
    let withCounter = cueOf(dd.decode(payload: payload(codec, "alpha"), pts: 1, duration: 2)[0]), without = cueOf(old)
    check("\(name) cue text, times, style unchanged by the counter", withCounter.lines == without.lines && withCounter.startSeconds == without.startSeconds && withCounter.endSeconds == without.endSeconds && withCounter.styleName == without.styleName && withCounter.index == 2)
    // 1000 packets
    var dk = mk(); var ids = Set<Int>()
    for i in 1...1000 { ids.insert(idOf(dk.decode(payload: payload(codec, "t\(i)"), pts: Double(i), duration: 1)[0]).cueIndex) }
    check("\(name) 1000 packets: 1000 distinct identities, counter 1000", ids.count == 1000 && dk.identityCounter == 1000)
    // slot split keeps working with counters
    var ds = EmbeddedCueDecoder(codec: codec, header: nil, slot: .secondary, trackContentID: 42)
    let S = ds.decode(payload: payload(codec, "sec"), pts: 1, duration: 1)[0]
    if case .appeared(let slot, _, _) = S { check("\(name) secondary slot decoder keeps its slot", slot == .secondary) }
}
print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
exit(c.fail == 0 ? 0 : 1)
