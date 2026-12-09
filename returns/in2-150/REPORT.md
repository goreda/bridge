# in2-150 embedded subtitle session side (LAB: in2)

Bridge tip 3eb65bcb (round 96), last read 2026-12-09 23:10 UTC. Tree: d323efd5 plus the in2-149 series (the subtitle tap at FFmpegSoftwareDecoder.swift is the in2-144 patch); every diff here applies on top of that series with patch -p1 (EXECUTED: applied clean while building the test tree).

## What was implemented (card item a)

- Stream selection: new pure file EmbeddedCueSession.swift (GorAVSubtitles). One EmbeddedCueDecoder (in2-57) per registered stream; DEFAULT (flagged): the first successfully registered stream is selected - no language or forced-track metadata reaches this layer. Undecodable codecs (anything but subrip/ass/ssa/webvtt) are refused and counted.
- Codec and header: new read-only accessor FFmpegSoftwareDecoder.embeddedSubtitleStreams(session:) (patch, inserted before containerDurationTicks at :83) returning each subtitle stream's index, avcodec name and extradata under l3OnQueue, same rule as containerDurationTicks. The name maps to the decoder codec in EmbeddedCueSession.codec.
- Cue identity: the in2-57 README DEFAULTS, as the card says (flagged): slot .primary, trackContentID 0, parser cueIndex 1. Identity across packets is NOT unique (a stateless decode test shows the same packet giving the identical event twice); goreda's identity rule stays open, exactly as in2-57 left it.
- Routing .appeared into SubtitleSidecarSession: SubtitleCueProducer.embedded (SubtitleCueDelivery.swift patch) builds one batch (session id, current generation, next sequence; reset=false, closed=false; sampled cue-output state untouched) and SubtitleSidecarSession.routeEmbedded emits it through the session's own emit path; nothing routes after close.
- Session wiring: GorAVEmbeddedSession.swift patch adds the embeddedCueRouter property and wireEmbeddedSubtitles(decoder:issued:), called right after each SubtitleSidecarSession creation (local open at :504 area and remote open at :850 area): register streams, then decoder.subtitlePacketSink decodes and routes.

## EXECUTED (Linux Swift 6.0.3)

- embedded-cue-session-tests (new host, 27 checks, ALL PASS, TEST-LOG.txt): codec mapping, registration and the first-stream selection default, refused-codec counting, exact pts/duration pass-through, the flagged identity defaults, unselected/unknown stream drops and counters, stateless repeat decode, and routeEmbedded through a REAL SubtitleSidecarSession (batch fencing, sequence advance, empty-route drop, terminal close batch, nothing after close), reset semantics.
- swift build GorAVSubtitles rc=0; regressions embedded-cue-tests 144/144 and ass-duplicate-format-tests 19/19 ALL PASS on the patched tree.
- Call sites named: FFmpegSoftwareDecoder.swift :1383 (the in2-144 tap; this card consumes it), accessor inserted at :83; GorAVEmbeddedSession.swift :504/:850 (sidecar creation); SubtitleSidecarSession.swift routeEmbedded; SubtitleCueDelivery.swift producer.embedded.

## NOT_RUN

- swift build GorAVFFmpegAdapter and GorAVEmbeddedShell (prerequisite: FFmpeg headers or a Mac; GorAVFFmpegAdapter fails at Sources/CFFmpeg/shim.h:16 'libavformat/avformat.h' file not found, EmbeddedShell needs macOS). The two patches in those files are compile-unchecked here.
- Test-first input (round-96 card line): returns/1ns-181 is NOT on the bridge as of 23:14 UTC, so its host could not be run. Prerequisite: returns/1ns-181 published. When it lands I will run it against this change and report the TOTAL line.

## Judgment calls (flagged)

1. First registered stream selected (no metadata at this layer).
2. in2-57 identity defaults kept verbatim (trackContentID 0, cueIndex 1): live cue identities collide across packets until goreda's rule.
3. The embedded route bypasses the sampled controller path on purpose: batches are fenced by session/generation/sequence, and sidecar cues keep their own appear/disappear cycle.
4. reset() clears counters only; decoders and selection survive a seek (container property), a new container gets a new EmbeddedCueSession.
5. mov_text and bitmap subtitle codecs are refused, not decoded.

## Files

EmbeddedCueSession.swift (new), embedded-cue-session-tests-main.swift (new host), SubtitleCueDelivery.diff, SubtitleSidecarSession.diff, FFmpegSoftwareDecoder.diff, GorAVEmbeddedSession.diff, Package150.diff (adds the file to GorAVSubtitles sources and the test target), TEST-LOG.txt, two regression logs.
