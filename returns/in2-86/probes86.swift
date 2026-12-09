import Foundation
import GorAVSubtitles
// in2-86: in2-84 rows 06, 09, 10, 12 and the 1000-packet row, for srt/ass/vtt, with the event stream a consumer keyed on CueIdentity receives.
// Built twice: against the before module (old API, no counter: every id (42,1)) and, with -DAFTER, against the patched module (decoder counter via decode()).
typealias ID = SubtitleController.CueIdentity
nonisolated(unsafe) var seq: UInt64 = 0
func batch(_ gen: UInt64, reset: Bool = false, _ ev: [CueOutputEvent]) -> SubtitleCueBatch { seq += 1; return SubtitleCueBatch(session: 1, generation: gen, sequence: seq, reset: reset, events: ev) }
func fid(_ i: ID) -> String { "(\(i.trackContentID),\(i.cueIndex))" }
func fe(_ e: CueOutputEvent) -> String { switch e { case .appeared(_, let id, let c): return "+\(fid(id))'\(c.text)'"; case .disappeared(_, let id): return "-\(fid(id))" } }
func shown(_ k: SubtitleCueConsumer) -> String { k.primary.map { "'\($0.cue.text)'" } ?? "nothing" }
func idOf(_ e: CueOutputEvent) -> ID { if case .appeared(_, let id, _) = e { return id }; fatalError() }
func payload(_ c: EmbeddedCueDecoder.Codec, _ text: String, layer: Int = 0, readOrder: Int = 0) -> Data { c == .ass ? Data("\(readOrder),\(layer),Default,,0,0,0,,\(text)".utf8) : Data(text.utf8) }
func play(_ k: inout SubtitleCueConsumer, _ gen: UInt64, _ evs: [CueOutputEvent], reset: Bool = false) -> String { _ = k.consume(batch(gen, reset: reset, evs)); return "[" + evs.map(fe).joined(separator: " ") + "] -> " + shown(k) }
for (name, c) in [("srt", EmbeddedCueDecoder.Codec.srt), ("ass", .ass), ("vtt", .webvtt)] {
    func mk() -> EmbeddedCueDecoder { EmbeddedCueDecoder(codec: c, header: nil, slot: .primary, trackContentID: 42) }
    #if AFTER
    func dec(_ d: inout EmbeddedCueDecoder, _ t: String, _ pts: Double, _ dur: Double = 2, ro: Int = 0, layer: Int = 0) -> CueOutputEvent { d.decode(payload: payload(c, t, layer: layer, readOrder: ro), pts: pts, duration: dur)[0] }
    #else
    func dec(_ d: inout EmbeddedCueDecoder, _ t: String, _ pts: Double, _ dur: Double = 2, ro: Int = 0, layer: Int = 0) -> CueOutputEvent { d.cues(payload: payload(c, t, layer: layer, readOrder: ro), pts: pts, duration: dur)[0] }
    #endif
    do { var d = mk(); var k = SubtitleCueConsumer(session: 1)
        let A = dec(&d, "alpha", 1), B = dec(&d, "bravo", 3)
        var t = [play(&k, 0, [A]), play(&k, 0, [B]), play(&k, 0, [.disappeared(slot: .primary, identity: idOf(A))])]
        print("\(name)-06 | A, B replaces A, late disappear for A (expect final 'bravo') | \(t.joined(separator: " ; ")) | final \(shown(k))") ; t = [] }
    do { var d = mk(); var k = SubtitleCueConsumer(session: 1)
        let Aa = dec(&d, "alpha", 1, 1), Ab = dec(&d, "alpha", 5, 1)
        let t = [play(&k, 0, [Aa]), play(&k, 0, [Ab]), play(&k, 0, [.disappeared(slot: .primary, identity: idOf(Aa))])]
        print("\(name)-09 | same text after an end: A at 1, A at 5, then the expiry for the 1.0 cue (expect final 'alpha') | \(t.joined(separator: " ; ")) | final \(shown(k))") }
    do { var d = mk(); var k = SubtitleCueConsumer(session: 1)
        let X = dec(&d, "line-one", 1, 2, ro: 1), Y = dec(&d, "line-two", 1, 2, ro: 2, layer: 1)
        let t = [play(&k, 0, [X]), play(&k, 0, [Y])]
        print("\(name)-10 | two packets, same start, same slot (both lines were due; slot rule unchanged) | \(t.joined(separator: " ; ")) | final \(shown(k))") }
    do { var d = mk(); var k = SubtitleCueConsumer(session: 1)
        let A = dec(&d, "alpha", 1)
        var t = [play(&k, 0, [A])]
        t.append(play(&k, 1, [.disappeared(slot: .primary, identity: idOf(A))], reset: true))   // seek clear
        let A2 = dec(&d, "alpha", 1)                                                           // same packet decoded again after the seek, counter continues
        t.append(play(&k, 1, [A2]))
        t.append(play(&k, 1, [.disappeared(slot: .primary, identity: idOf(A))]))              // expiry for the PRE-seek copy, tagged with the new generation
        print("\(name)-12a | seek, re-decode (counter NOT reset), stale same-generation expiry for the pre-seek copy (expect final 'alpha') | \(t.joined(separator: " ; ")) | final \(shown(k))") }
    #if AFTER
    do { var d = mk(); var k = SubtitleCueConsumer(session: 1)
        let A = dec(&d, "alpha", 1)
        var t = [play(&k, 0, [A])]
        t.append(play(&k, 1, [.disappeared(slot: .primary, identity: idOf(A))], reset: true))
        d.resetIdentityCounter()
        let A2 = dec(&d, "alpha", 1)
        t.append(play(&k, 1, [A2]))
        t.append(play(&k, 1, [.disappeared(slot: .primary, identity: idOf(A))]))
        print("\(name)-12b | same, but the counter IS reset on seek (ids repeat) | \(t.joined(separator: " ; ")) | final \(shown(k))") }
    #endif
    do { var d = mk(); var ids = Set<Int>()
        for i in 1...1000 { ids.insert(idOf(dec(&d, "t\(i)", Double(i), 1)).cueIndex) }
        print("\(name)-1000 | 1000 successive packets: distinct cueIndex values | \(ids.count) of 1000 | -") }
}
