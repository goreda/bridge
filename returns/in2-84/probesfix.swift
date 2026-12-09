import Foundation
import GorAVSubtitles
// in2-84 proposed diff, run on a COPY of the module only: caller supplies a running packet counter as `index`.
typealias ID = SubtitleController.CueIdentity
nonisolated(unsafe) var seq: UInt64 = 0
func batch(_ gen: UInt64, _ ev: [CueOutputEvent]) -> SubtitleCueBatch { seq += 1; return SubtitleCueBatch(session: 1, generation: gen, sequence: seq, reset: false, events: ev) }
func idOf(_ e: CueOutputEvent) -> ID { if case .appeared(_, let id, _) = e { return id }; fatalError() }
for (name, c) in [("srt", EmbeddedCueDecoder.Codec.srt), ("ass", .ass), ("vtt", .webvtt)] {
    let d = EmbeddedCueDecoder(codec: c, header: nil, slot: .primary, trackContentID: 42)
    func p(_ t: String) -> Data { c == .ass ? Data("0,0,Default,,0,0,0,,\(t)".utf8) : Data(t.utf8) }
    let A = d.cues(payload: p("alpha"), pts: 1, duration: 2, index: 1)[0], B = d.cues(payload: p("bravo"), pts: 3, duration: 2, index: 2)[0]
    var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [A])); k.consume(batch(0, [B])); k.consume(batch(0, [.disappeared(slot: .primary, identity: idOf(A))]))
    print("\(name)-06fix | A, B replaces A, late disappear for A | P=\(k.primary?.cue.text ?? "nil") | \(k.primary?.cue.text == "bravo" ? "OK" : "WRONG")")
    let Aa = d.cues(payload: p("alpha"), pts: 1, duration: 1, index: 1)[0], Ab = d.cues(payload: p("alpha"), pts: 5, duration: 1, index: 2)[0]
    var k2 = SubtitleCueConsumer(session: 1); k2.consume(batch(0, [Aa])); k2.consume(batch(0, [Ab])); k2.consume(batch(0, [.disappeared(slot: .primary, identity: idOf(Aa))]))
    print("\(name)-09fix | same text after an end, old expiry arrives | P=\(k2.primary?.cue.text ?? "nil") | \(k2.primary?.cue.text == "alpha" ? "OK" : "WRONG")")
    let X = d.cues(payload: p("x"), pts: 1, duration: 1, index: 3)[0], Y = d.cues(payload: p("y"), pts: 1, duration: 1)[0]
    print("\(name)-default | default index keeps the old identity | \(idOf(Y).cueIndex) (index 3 gives \(idOf(X).cueIndex))")
    let ids = (1...1000).map { idOf(d.cues(payload: p("t\($0)"), pts: Double($0), duration: 1, index: $0)[0]).cueIndex }
    print("\(name)-1000fix | 1000 packets with a counter: distinct ids | \(Set(ids).count) of 1000")
}
