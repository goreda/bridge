import Foundation
import GorAVPlaybackCore

// 1ns-187 standalone harness for LabHLSPlaylist (card 1ns-187, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/LabHLSPlaylist.swift. NOT_RUN: no toolchain on this machine.
// Invented playlists only. Caller in the public tree: Sources/GorAVPlaybackCore/HLSVODSource.swift.
// Grep of the d323efd5 tree: no test target references LabHLS*; the card's statement holds.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }
func throwsHLS(_ label: String, _ needle: String, _ body: () throws -> Void) {
    do { try body(); check(label, false) }
    catch let e as LabHLSError { check(label, e.description.contains(needle)) }
    catch { check(label, false) }
}

// parseAttrs (:58-97)
let attrs = LabHLSPlaylist.parseAttrs("BANDWIDTH=1280000,RESOLUTION=640x360,CODECS=\"avc1.4d001f,mp4a.40.2\"")
check("A1-attrs-basic", attrs["BANDWIDTH"] == "1280000" && attrs["RESOLUTION"] == "640x360"
      && attrs["CODECS"] == "avc1.4d001f,mp4a.40.2")
check("A2-attrs-pairs", LabHLSPlaylist.parseAttrs("A=1,B=2") == ["A": "1", "B": "2"])
check("A2b-attrs-unterminated-quote", LabHLSPlaylist.parseAttrs("A=\"1").isEmpty)

// parseMaster (:114-138)
let master = """
#EXTM3U
#EXT-X-STREAM-INF:BANDWIDTH=800000,RESOLUTION=640x360,FRAME-RATE=29.97
low/index.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=2500000,RESOLUTION=1280x720,AVERAGE-BANDWIDTH=2100000,CODECS="avc1.4d001f"
hi/index.m3u8
"""
let vs = try! LabHLSPlaylist.parseMaster(master)
check("M1-two-variants", vs.count == 2 && vs[0].uri == "low/index.m3u8" && vs[0].bandwidth == 800000)
check("M2-fields", vs[0].width == 640 && vs[0].height == 360 && vs[0].frameRate == 29.97
      && vs[1].avgBandwidth == 2100000 && vs[1].codecs == "avc1.4d001f")
throwsHLS("M3-missing-extm3u", "missing #EXTM3U") { _ = try LabHLSPlaylist.parseMaster("#EXT-X-STREAM-INF:BANDWIDTH=1\nx.m3u8") }
throwsHLS("M4-no-bandwidth", "STREAM-INF without BANDWIDTH") { _ = try LabHLSPlaylist.parseMaster("#EXTM3U\n#EXT-X-STREAM-INF:RESOLUTION=640x360\nx.m3u8") }
throwsHLS("M5-bad-bandwidth", "bad BANDWIDTH") { _ = try LabHLSPlaylist.parseMaster("#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=fast\nx.m3u8") }
check("M6-dangling-streaminf", try! LabHLSPlaylist.parseMaster("#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=5\n").isEmpty)

// parseMedia (:140-191)
let media = """
#EXTM3U
#EXT-X-TARGETDURATION:6
#EXT-X-MEDIA-SEQUENCE:100
#EXT-X-DISCONTINUITY-SEQUENCE:2
#EXT-X-VERSION:4
#EXT-X-PLAYLIST-TYPE:EVENT
#EXTINF:6.0,first lab segment
seg-100.ts
#EXT-X-DISCONTINUITY
#EXTINF:5.5,
seg-101.ts
#EXTINF:6.0
seg-102.ts
"""
let m = try! LabHLSPlaylist.parseMedia(media)
check("D1-headers", m.target == 6 && m.mediaSeq == 100 && m.discSeq == 2 && m.version == 4
      && m.playlistType == "EVENT" && m.ended == false)
check("D2-segment-seq", m.segments.map { $0.seq } == [100, 101, 102])
check("D3-durations", m.segments[0].duration == 6.0 && m.segments[1].duration == 5.5)
check("D4-discontinuity", m.segments[1].discontinuity == true && m.segments[1].discSeq == 3
      && m.segments[0].discSeq == 2 && m.segments[2].discSeq == 3)
check("D5-relative-uri", m.segments[0].uri == "seg-100.ts")
check("D6-absolute-uri", try! LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXTINF:6.0,\nhttps://lab.invalid/v/seg-0.ts\n").segments[0].uri == "https://lab.invalid/v/seg-0.ts")
throwsHLS("D7-bad-extinf", "bad EXTINF") { _ = try LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXTINF:soon,\ns.ts") }
throwsHLS("D8-negative-extinf", "finite and >= 0") { _ = try LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXTINF:-1,\ns.ts") }
throwsHLS("D9-uri-without-extinf", "URI without EXTINF") { _ = try LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\ns.ts") }
throwsHLS("D10-trailing-extinf", "trailing EXTINF") { _ = try LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXTINF:6,\n") }
throwsHLS("D11-missing-target", "missing TARGETDURATION") { _ = try LabHLSPlaylist.parseMedia("#EXTM3U\n#EXTINF:6,\ns.ts") }
throwsHLS("D12-over-target", "exceeds TARGETDURATION") { _ = try LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXTINF:6.6,\ns.ts") }
check("D13-endlist", try! LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXTINF:6,\ns.ts\n#EXT-X-ENDLIST\n").ended)
check("D14-holdback", try! LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXT-X-SERVER-CONTROL:HOLD-BACK=9.5\n#EXTINF:6,\ns.ts").holdBack == 9.5)

// chooseVariant (:206-225)
var vLow = LabHLSVariant(uri: "low", bandwidth: 800_000); vLow.height = 360
var vMid = LabHLSVariant(uri: "mid", bandwidth: 1_500_000); vMid.height = 540
var vHi = LabHLSVariant(uri: "hi", bandwidth: 2_500_000); vHi.height = 720
var vOdd = LabHLSVariant(uri: "odd", bandwidth: 100_000); vOdd.height = 0
let all = [vHi, vLow, vMid]
check("V1-budget-pick", try! LabHLSPlaylist.chooseVariant(all, bandwidthBps: 2_000_000).uri == "mid")      // 0.8*2.0m = 1.6m
check("V2-none-fit-lowest", try! LabHLSPlaylist.chooseVariant(all, bandwidthBps: 100_000).uri == "low")
check("V3-height-cap", try! LabHLSPlaylist.chooseVariant(all, bandwidthBps: 9_000_000, maxHeight: 540).uri == "mid")
throwsHLS("V4-cap-rejects-unknown-height", "no supported variant") {
    _ = try LabHLSPlaylist.chooseVariant([vOdd], bandwidthBps: 9_000_000, maxHeight: 720) }
throwsHLS("V5-probed-height-refusal", "no supported variant") {
    _ = try LabHLSPlaylist.chooseVariant([vHi], bandwidthBps: 9_000_000, maxHeight: 720, probedHeights: ["hi": 1080]) }
var vHvec = LabHLSVariant(uri: "hevc", bandwidth: 500_000); vHvec.codecs = "hvc1.2.4"
check("V6-codec-filter", try! LabHLSPlaylist.chooseVariant([vHvec, vLow], bandwidthBps: 9_000_000,
      supportedCodecs: ["avc1"]).uri == "low")
check("V7-hysteresis-holds", try! LabHLSPlaylist.chooseVariant(all, bandwidthBps: 2_200_000, current: vLow).uri == "low") // 1.76m budget < 1.5m*1.25
check("V8-hysteresis-clears", try! LabHLSPlaylist.chooseVariant(all, bandwidthBps: 2_500_000, current: vLow).uri == "mid") // 2.0m >= 1.875m

// liveEdge (:229-239)
check("L1-vod-first", try! LabHLSPlaylist.liveEdge(try! LabHLSPlaylist.parseMedia(
      "#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXT-X-MEDIA-SEQUENCE:7\n#EXTINF:6,\na.ts\n#EXT-X-ENDLIST\n")) == (7, false))
check("L2-live-edge", try! LabHLSPlaylist.liveEdge(m).0 == 100) // 18s back over 17.5s window -> first seg
check("L3-holdback-edge", try! LabHLSPlaylist.liveEdge(try! LabHLSPlaylist.parseMedia(
      "#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXT-X-SERVER-CONTROL:HOLD-BACK=6\n#EXTINF:6,\na.ts\n#EXTINF:6,\nb.ts\n#EXTINF:6,\nc.ts\n")).0 == 2)
throwsHLS("L4-empty", "empty playlist") { _ = try LabHLSPlaylist.liveEdge(LabHLSMedia()) }

// LabHLSSession (:242-346)
let sess = LabHLSSession()
let got = sess.update(m)
check("H1-initial-window", sess.window == (100, 102) && sess.live == true)
check("H1b-event-seekable", sess.seekable == true)
check("H2-fetch-from-edge", got.map { $0.seq } == [100, 101, 102] && sess.state == "playing")
sess.consumed(m.segments[0]); sess.consumed(m.segments[1])
check("H3-consumed-advances", sess.nextSeq == 102 && sess.discSeq == 3 && sess.cache[100] == "seg-100.ts")
let slid = try! LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXT-X-MEDIA-SEQUENCE:104\n#EXTINF:6,\nseg-104.ts\n")
_ = sess.update(slid)
check("H4-gap-event", sess.events.contains(.gap(from: 102, to: 104)) && sess.nextSeq == 104)
let back = try! LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXT-X-MEDIA-SEQUENCE:90\n#EXTINF:6,\nseg-90.ts\n")
_ = sess.update(back)
check("H5-regressed-event", sess.events.contains(.playlistRegressed(next: 104, lastPlusOne: 91)) && sess.nextSeq == 91)
let fresh = LabHLSSession()
_ = fresh.update(m)
check("H6-discontinuity-event", fresh.events.contains(.discontinuity(seq: 101, discSeq: 3)))
_ = fresh.update(LabHLSMedia())
check("H7-empty-event", fresh.events.contains(.emptyPlaylist))
check("H8-backoff", fresh.fetchFailed() == 1.0 && fresh.fetchFailed() == 2.0 && fresh.state == "reconnecting")
let dead = LabHLSSession(maxFailures: 1)
_ = dead.fetchFailed(); let over = dead.fetchFailed()
check("H9-permanent-failure", over == nil && dead.state == "failed")
let vod = try! LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXTINF:6,\na.ts\n#EXTINF:6,\nb.ts\n#EXT-X-ENDLIST\n")
let sessV = LabHLSSession(); _ = sessV.update(vod)
check("H10-vod-seek", try! sessV.seek(7.0, vod) == (1, 1.0) && sessV.nextSeq == 1)
let sliding = try! LabHLSPlaylist.parseMedia("#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXTINF:6,\nx.ts\n")
throwsHLS("H11-live-not-seekable", "not seekable") { let s2 = LabHLSSession(); _ = s2.update(sliding); _ = try s2.seek(3.0, sliding) }
throwsHLS("H12-seek-beyond-end", "seek beyond end") { _ = try sessV.seek(99.0, vod) }
throwsHLS("H13-seek-negative", "finite and >= 0") { _ = try sessV.seek(-1.0, vod) }
let capped = LabHLSSession(cacheLimit: 2)
for sgm in m.segments { capped.consumed(sgm) }
check("H14-cache-limit", capped.cache.count == 2 && capped.cache[100] == nil && capped.cache[102] == "seg-102.ts")

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
