// embedded-cue-session-tests: the EmbeddedCueSession router and the SubtitleSidecarSession
// routeEmbedded path. Linux host, in2 style: check(name, ok), TOTAL line.
import Foundation
import GorAVSubtitles

var fails = 0, n = 0
func check(_ c: Bool, _ name: String) { n += 1; print("\(c ? "PASS" : "FAIL") \(name)"); if !c { fails += 1 } }

// codec mapping
check(EmbeddedCueSession.codec(avcodecName: "subrip") == .srt, "codec subrip -> srt")
check(EmbeddedCueSession.codec(avcodecName: "ass") == .ass && EmbeddedCueSession.codec(avcodecName: "ssa") == .ass, "codec ass/ssa -> ass")
check(EmbeddedCueSession.codec(avcodecName: "webvtt") == .webvtt, "codec webvtt -> webvtt")
check(EmbeddedCueSession.codec(avcodecName: "mov_text") == nil && EmbeddedCueSession.codec(avcodecName: "hdmv_pgs_subtitle") == nil, "undecodable codecs refused")

// registration and selection default
let r = EmbeddedCueSession()
check(r.registerStream(index: 2, avcodecName: "subrip", header: nil), "stream 2 registered")
check(r.selectedStream == 2, "first registered stream selected (default)")
check(r.registerStream(index: 5, avcodecName: "ass", header: nil), "stream 5 registered")
check(r.selectedStream == 2, "selection stays on the first stream")
check(!r.registerStream(index: 7, avcodecName: "mov_text", header: nil) && r.counters.refusedCodec == 1, "refused codec counted, not registered")
check(r.counters.registeredStreams == 2, "two registered streams")

// packet routing
let ev = r.packet(streamIndex: 2, payload: Data("hello world".utf8), pts: 12.5, duration: 2.25)
check(ev.count == 1, "selected packet decodes to one appeared event")
if case let .appeared(slot, identity, cue)? = ev.first {
    check(slot == .primary, "slot primary (in2-57 default)")
    check(identity.trackContentID == EmbeddedCueSession.trackContentID(forStream: 2) && identity.cueIndex == 1,
          "identity from the stream sequencer: the stream's trackContentID, first cue index 1")
    check(cue.startSeconds == 12.5 && cue.endSeconds == 14.75, "cue times are pts and pts+duration exactly")
    check(cue.text == "hello world", "cue text")
} else { check(false, "event shape appeared") }
check(r.packet(streamIndex: 5, payload: Data("0,Default,,0,0,0,,x".utf8), pts: 1, duration: 1).isEmpty && r.counters.packetsUnselected == 1, "unselected stream packet dropped and counted")
check(r.packet(streamIndex: 9, payload: Data("z".utf8), pts: 1, duration: 1).isEmpty && r.counters.packetsUnknownStream == 1, "unknown stream packet dropped and counted")
check(r.counters.packetsSelected == 1 && r.counters.cuesAppeared == 1, "selected/cue counters")
let ev2 = r.packet(streamIndex: 2, payload: Data("hello world".utf8), pts: 12.5, duration: 2.25)
check(ev2 != ev, "same packet again is a new cue instance, identity does not repeat")
if case let .appeared(_, identity2, cue2)? = ev2.first {
    check(identity2.cueIndex == 2, "second packet takes the next index (2)")
    check(identity2.trackContentID == EmbeddedCueSession.trackContentID(forStream: 2),
          "same stream keeps one trackContentID across its cue instances")
    check(cue2.text == "hello world", "second instance carries its own text")
} else { check(false, "second packet event shape appeared") }
check(EmbeddedCueSession.trackContentID(forStream: 2) != EmbeddedCueSession.trackContentID(forStream: 5),
      "two streams never share a trackContentID")
check(EmbeddedCueSession.trackContentID(forStream: 0) == 1 && EmbeddedCueSession.trackContentID(forStream: 2) == 3,
      "trackContentID is the stream index offset by one, never 0")

// routeEmbedded through a real SubtitleSidecarSession (the session type is main-actor isolated)
var batches: [SubtitleCueBatch] = []
MainActor.assumeIsolated {
    let side = SubtitleSidecarSession(session: 4242, emit: { batches.append($0) }, loader: { _ in throw SubtitleTrack.LoadError.unreadable(path: "none") })
    side.routeEmbedded(ev)
    check(batches.count == 1, "routeEmbedded emits one batch")
    if let b = batches.first {
        check(b.session == 4242 && b.generation == side.generation && !b.reset && !b.closed, "batch fenced by session and generation, not reset, not closed")
        check(b.events == ev, "batch carries the events unchanged")
    }
    side.routeEmbedded(ev2)
    check(batches.count == 2 && batches[1].sequence != batches[0].sequence, "sequence advances across routed batches")
    side.routeEmbedded([])
    check(batches.count == 2, "empty events route nothing")
    side.close()
    check(batches.count == 3 && batches[2].closed && batches[2].reset, "close emits the terminal reset batch")
    let before = batches.count
    side.routeEmbedded(ev)
    check(batches.count == before, "nothing routed after close")
}

// reset clears counters only, the sequencer keeps its place
r.reset()
check(r.counters == EmbeddedCueSession.Counters() && r.selectedStream == 2, "reset clears counters, keeps selection")
let evAfterReset = r.packet(streamIndex: 2, payload: Data("after reset".utf8), pts: 20, duration: 1)
if case let .appeared(_, identity3, _)? = evAfterReset.first {
    check(identity3.cueIndex == 3, "after reset the next cue instance takes the next index (3), never a repeat")
} else { check(false, "post-reset packet event shape appeared") }
// a fresh session for a new container starts a fresh sequencer
let fresh = EmbeddedCueSession()
check(fresh.registerStream(index: 2, avcodecName: "subrip", header: nil), "fresh session registers the same stream index")
if case let .appeared(_, identityFresh, _)? = fresh.packet(streamIndex: 2, payload: Data("new container".utf8), pts: 0, duration: 1).first {
    check(identityFresh.cueIndex == 1, "new container starts at index 1 again")
} else { check(false, "fresh session event shape appeared") }

print("TOTAL \(n) fails \(fails)")
print(fails == 0 ? "ALL PASS" : "FAILURES")
