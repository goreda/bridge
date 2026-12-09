import Foundation
import GorAVSubtitles
// in2-84: identity of embedded cue packets (EmbeddedCueDecoder) for SRT, ASS and WebVTT payloads, and what a consumer keyed on CueIdentity does with it.
// Row format: ID | what | observed | verdict.  Verdict: OK, WRONG-STALE (consumer shows the wrong cue), WRONG-HIDES (consumer shows nothing), WRONG-LOST (a cue never shown).
typealias ID = SubtitleController.CueIdentity
nonisolated(unsafe) var rows = 0
func row(_ id: String, _ what: String, _ out: String, _ verdict: String = "-") { rows += 1; print("\(id) | \(what) | \(out) | \(verdict)") }
let codecs: [(String, EmbeddedCueDecoder.Codec)] = [("srt", .srt), ("ass", .ass), ("vtt", .webvtt)]
func payload(_ c: EmbeddedCueDecoder.Codec, _ text: String, layer: Int = 0, readOrder: Int = 0, style: String = "Default") -> Data {
    c == .ass ? Data("\(readOrder),\(layer),\(style),,0,0,0,,\(text)".utf8) : Data(text.utf8) }
func decode(_ d: EmbeddedCueDecoder, _ p: Data, _ pts: Double, _ dur: Double = 2) -> CueOutputEvent? { d.cues(payload: p, pts: pts, duration: dur).first }
func idOf(_ e: CueOutputEvent?) -> ID? { if case .appeared(_, let id, _)? = e { return id }; return nil }
func txt(_ e: CueOutputEvent?) -> String { if case .appeared(_, _, let c)? = e { return c.text }; return "nil" }
func fmt(_ i: ID?) -> String { i.map { "(\($0.trackContentID),\($0.cueIndex))" } ?? "nil" }
nonisolated(unsafe) var seq: UInt64 = 0
func batch(_ gen: UInt64, reset: Bool = false, _ ev: [CueOutputEvent]) -> SubtitleCueBatch { seq += 1; return SubtitleCueBatch(session: 1, generation: gen, sequence: seq, reset: reset, events: ev) }
func shown(_ k: SubtitleCueConsumer) -> String { "P=" + (k.primary?.cue.text ?? "nil") + " S=" + (k.secondary?.cue.text ?? "nil") }
func verdict(_ k: SubtitleCueConsumer, expectP: String?) -> String {
    let got = k.primary?.cue.text
    if got == expectP { return "OK" }
    if got == nil { return expectP == nil ? "OK" : "WRONG-HIDES" }
    return expectP == nil ? "WRONG-STALE" : "WRONG-STALE" }
for (name, c) in codecs {
    let d = EmbeddedCueDecoder(codec: c, header: nil, slot: .primary, trackContentID: 42)
    let A = decode(d, payload(c, "alpha"), 1), B = decode(d, payload(c, "bravo"), 3), A2 = decode(d, payload(c, "alpha"), 3)
    let idA = idOf(A), idB = idOf(B), idA2 = idOf(A2)
    row("\(name)-01", "packet A 'alpha' at 1.0 (dur 2): identity and cue times", "\(fmt(idA)) \(A.map { e -> String in if case .appeared(_, _, let q) = e { return "\(q.startSeconds)-\(q.endSeconds)" }; return "" } ?? "nil")")
    row("\(name)-02", "packet B 'bravo' at 3.0: identity equals A's?", "\(fmt(idB)) equal=\(idA == idB)", idA == idB ? "SAME-IDENTITY" : "OK")
    row("\(name)-03", "same text twice in a row (A at 1, A at 3): identities", "\(fmt(idA)) \(fmt(idA2)) equal=\(idA == idA2)", "SAME-IDENTITY")
    // S: successive replace
    do { var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [A!])); k.consume(batch(0, [B!]))
        row("\(name)-04", "consumer: A appears, B appears (replace)", shown(k), verdict(k, expectP: "bravo")) }
    do { var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [A!])); k.consume(batch(0, [.disappeared(slot: .primary, identity: idA!)])); k.consume(batch(0, [B!]))
        row("\(name)-05", "consumer: A appears, A expires (disappear A), B appears", shown(k), verdict(k, expectP: "bravo")) }
    do { var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [A!])); k.consume(batch(0, [B!])); k.consume(batch(0, [.disappeared(slot: .primary, identity: idA!)]))
        row("\(name)-06", "consumer: A, B replaces A, then late disappear for A", shown(k), verdict(k, expectP: "bravo")) }
    do { var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [A!])); k.consume(batch(0, [B!])); k.consume(batch(0, [.disappeared(slot: .primary, identity: idB!)]))
        row("\(name)-07", "consumer: A, B replaces A, then disappear for B", shown(k), verdict(k, expectP: nil)) }
    do { var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [A!])); k.consume(batch(0, [A2!]))
        row("\(name)-08", "consumer: same text twice (A, A again)", shown(k), verdict(k, expectP: "alpha")) }
    do { // same text after an end: A (1..2), expire at 2, A again at 5; the first expiry must not hide the second
        let Aa = decode(d, payload(c, "alpha"), 1, 1)!, Ab = decode(d, payload(c, "alpha"), 5, 1)!
        var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [Aa])); k.consume(batch(0, [Ab])); k.consume(batch(0, [.disappeared(slot: .primary, identity: idOf(Aa)!)]))
        row("\(name)-09", "same text after an end: A at 1, A at 5 shown, then the OLD expiry (for the 1.0 cue) arrives", shown(k), verdict(k, expectP: "alpha")) }
    do { // two packets with the same start
        let X = decode(d, payload(c, "line-one", readOrder: 1), 1)!, Y = decode(d, payload(c, "line-two", layer: 1, readOrder: 2), 1)!
        var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [X])); k.consume(batch(0, [Y]))
        row("\(name)-10", "two packets with the same start (1.0), same slot: identities \(fmt(idOf(X))) \(fmt(idOf(Y)))", shown(k) + " (both lines were due)", "WRONG-LOST") }
    do { // repeated packet after seek, fenced by generation
        var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [A!]))
        k.consume(batch(1, reset: true, [.disappeared(slot: .primary, identity: idA!)])); k.consume(batch(1, [A!]))
        let stale = k.consume(batch(0, [.disappeared(slot: .primary, identity: idA!)]))
        row("\(name)-11", "seek: reset, A decoded again; a pre-seek (generation 0) disappear arrives late", "accepted=\(stale) " + shown(k), verdict(k, expectP: "alpha")) }
    do { var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [A!]))
        k.consume(batch(1, reset: true, [])); k.consume(batch(1, [A!]))
        k.consume(batch(1, [.disappeared(slot: .primary, identity: idA!)]))   // an expiry for the pre-seek copy that was queued in the same generation
        row("\(name)-12", "seek: A decoded again in generation 1, then an expiry for the pre-seek copy arrives tagged generation 1", shown(k), verdict(k, expectP: "alpha")) }
    do { let d2 = EmbeddedCueDecoder(codec: c, header: nil, slot: .primary, trackContentID: 43)
        let E = decode(d2, payload(c, "other-track"), 1)!
        var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [E])); k.consume(batch(0, [.disappeared(slot: .primary, identity: idA!)]))
        row("\(name)-13", "another track id (43): disappear for track 42 does not clear it", "\(fmt(idOf(E))) " + shown(k), verdict(k, expectP: "other-track")) }
    do { let ds = EmbeddedCueDecoder(codec: c, header: nil, slot: .secondary, trackContentID: 42)
        let S = decode(ds, payload(c, "secondary"), 1)!
        var k = SubtitleCueConsumer(session: 1); k.consume(batch(0, [A!])); k.consume(batch(0, [S])); k.consume(batch(0, [.disappeared(slot: .secondary, identity: idA!)]))
        row("\(name)-14", "slot split: A primary, S secondary (same ids), disappear for the secondary slot", "\(fmt(idOf(S))) " + shown(k) + " (slot fence works: secondary clears, primary stays)", k.primary?.cue.text == "alpha" && k.secondary == nil ? "OK" : "WRONG") }
    row("\(name)-15", "bad timing: pts NaN / duration 0 / duration inf / pts inf", "\(d.cues(payload: payload(c, "x"), pts: .nan, duration: 1).count) \(d.cues(payload: payload(c, "x"), pts: 1, duration: 0).count) \(d.cues(payload: payload(c, "x"), pts: 1, duration: .infinity).count) \(d.cues(payload: payload(c, "x"), pts: .infinity, duration: 1).count)", "OK")
    row("\(name)-16", "empty payload and whitespace-only payload", "\(d.cues(payload: Data(), pts: 1, duration: 1).count) \(d.cues(payload: Data(" ".utf8), pts: 1, duration: 1).count)", c == .ass ? "info" : "OK")
}
// ASS specifics
do { let d = EmbeddedCueDecoder(codec: .ass, header: nil, slot: .primary, trackContentID: 42)
    func ev(_ s: String) -> String { let e = d.cues(payload: Data(s.utf8), pts: 1, duration: 2).first; if case .appeared(_, let id, let c)? = e { return "id=\(fmt(id)) text=\(c.text.debugDescription) style=\(c.styleName ?? "nil")" }; return "no event" }
    row("ass-17", "layer 0 vs layer 5, same text", ev("0,0,Default,,0,0,0,,hi") + " || " + ev("1,5,Default,,0,0,0,,hi"), "SAME-IDENTITY")
    row("ass-18", "ReadOrder 7 vs 8, same text (ReadOrder is the packet's only unique number)", ev("7,0,Default,,0,0,0,,hi") + " || " + ev("8,0,Default,,0,0,0,,hi"), "SAME-IDENTITY")
    row("ass-19", "different Style on two packets", ev("1,0,Sign,,0,0,0,,hi") + " || " + ev("2,0,Default,,0,0,0,,hi"), "SAME-IDENTITY")
    row("ass-20", "Text with commas", ev("1,0,Default,,0,0,0,,a, b, c"), "info")
    row("ass-21", "two lines in one packet (one event per packet rule)", ev("1,0,Default,,0,0,0,,a\nb"), "info")
    row("ass-22", "override tags in text", ev("1,0,Default,,0,0,0,,{\\an8}top"), "info")
    row("ass-23", "too few fields", ev("1,0,Default,hi"), "info")
    let hdr = Data("[Script Info]\nPlayResX: 384\n\n[V4+ Styles]\nFormat: Name, Fontname\nStyle: Default,Arial\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n".utf8)
    let dh = EmbeddedCueDecoder(codec: .ass, header: hdr, slot: .primary, trackContentID: 9)
    let e1 = dh.cues(payload: Data("1,0,Default,,0,0,0,,one".utf8), pts: 1, duration: 1).first, e2 = dh.cues(payload: Data("2,0,Default,,0,0,0,,two".utf8), pts: 3, duration: 1).first
    row("ass-24", "with a real stream header (Events Format present): two packets", "\(fmt(idOf(e1))) \(fmt(idOf(e2)))", idOf(e1) == idOf(e2) ? "SAME-IDENTITY" : "OK") }
// batch of packets decoded together is impossible: a decoder call returns one event per packet; many packets, same id
do { let d = EmbeddedCueDecoder(codec: .srt, header: nil, slot: .primary, trackContentID: 42)
    let ids = (0..<1000).compactMap { idOf(d.cues(payload: Data("t\($0)".utf8), pts: Double($0), duration: 1).first) }
    row("srt-25", "1000 successive SRT packets: distinct identities", "\(Set(ids.map { "\($0.trackContentID):\($0.cueIndex)" }).count) of \(ids.count)", "SAME-IDENTITY") }
// compare with a track-based path: SubtitleCueOutput over a parsed file gives distinct identities
do { guard case .success(let cues) = VTTParser.parse("WEBVTT\n\n00:01.000 --> 00:02.000\na\n\n00:03.000 --> 00:04.000\nb\n") else { fatalError() }
    var c = SubtitleController(); c.selectPrimary(SubtitleTrack.Track(format: "vtt", cues: cues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil))
    var o = SubtitleCueOutput(session: 1)
    let e = o.sample(session: 1, clock: 1.5, controller: c) + o.sample(session: 1, clock: 3.5, controller: c)
    row("file-26", "contrast, a parsed file through SubtitleCueOutput: ids", e.map { ev -> String in switch ev { case .appeared(_, let i, _): return "+\(fmt(i))"; case .disappeared(_, let i): return "-\(fmt(i))" } }.joined(separator: " "), "OK") }
print("ROWS=\(rows)")
