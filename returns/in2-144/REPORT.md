# in2-144 return: embedded cue decoder (in2-57 + 61..65 + 70) into the gorav subtitle module, packet tap at the demux drop site

Bridge last read: 2026-12-09 21:58 UTC (tip 03aae2ac). Lab in2. Patches only. PARTIAL: the module side is built and tested on Linux; the packet-to-screen path is not complete (named gap below).

## Base tip (flag)
Card names gorav main 81400b46, not on the bridge. Used snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (commit d323efd5). Its ASSParser.swift is sha256 4c16b99f..., the base in2-70 states.

## Finding: there is no embedded subtitle path in the public tree
- FFmpegSoftwareDecoder.swift:1383 `guard newPacket!.pointee.stream_index == videoStreamIndex else { av_packet_free(&newPacket); continue }`: every non-video packet, subtitle packets included, is freed here. Subtitle streams are only counted (:863, FFmpegSoftwareAudioDecoder.swift:415). DemuxerPolicy.swift:51 says routing them into the subtitle seams "is a playback-path wiring step".
- The subtitle consumer (GorAVEmbeddedSession.swift:301 subtitleSidecars, SubtitleSidecarSession) takes sidecar FILES; it has no entry for packet-fed cues.
So the call site for the decoder's input is :1383 (the drop). The call site for its output does not exist yet.

## What is in the patch
1. new-files/Sources/GorAVSubtitles/EmbeddedCuePacket.swift = returns/in2-65 (latest of the in2-57/60..65 chain), byte-identical (cmp). ASSParser.swift = returns/in2-70, byte-identical (whole-file replacement of d323's ASSParser, which is the base in2-70 was built on).
2. patches/Package.diff: EmbeddedCuePacket.swift added to GorAVSubtitles' explicit `sources:`; two Linux test targets, embedded-cue-tests (in2-65 tests as main.swift) and ass-duplicate-format-tests (in2-70 tests).
3. patches/FFmpegSoftwareDecoder.diff (2 hunks, :104 and :1383): new `public var subtitlePacketSink: (@Sendable (Int, Data, Double, Double) -> Void)?` (nil = packets dropped as before, so no behaviour change by default). At the drop site, a subtitle-stream packet with data, a real pts and a valid time_base is passed to the sink as (stream index, payload, pts seconds, duration seconds), then freed and skipped as before.
The six in2-57 judgment calls are untouched (the decoder file is byte-identical to in2-65).

## NOT wired (named gap, needs goreda decisions)
Session side: (a) which subtitle stream is selected, its codec (srt/ass/webvtt) and header (codecpar extradata) to build `EmbeddedCueDecoder`; (b) the cue identity rule across packets (in2-57 judgment call 1: identity is not unique, "needs a goreda rule"); (c) routing the `.appeared` events into SubtitleSidecarSession / the presenter batch; clearing is clock-side. I did not guess these. The sink is the seam they plug into.

## EXECUTED (Linux, Swift 6.0.3, d323efd5 tree + the new files + Package patch)
- `swift build --target GorAVSubtitles`: complete.
- embedded-cue-tests: TOTAL PASS 144 FAIL 0 (same count as in2-65's log). ass-duplicate-format-tests: 19 PASS 0 FAIL. Fixtures are INVENTED (as in the source returns).
- Existing GorAVSubtitles tests with the in2-70 ASSParser: subtitle-ass-tests ALL_CHECKS_PASS; subtitle-srt-tests ALL_CHECKS_PASS; subtitle-track-tests ALL_CHECKS_PASS.
- vtt-parser-tests 13 PASS 1 FAIL and cue-output-tests 74 PASS 2 FAIL: the FAILs are missing fixture folders (`fixtures dir readable kits/vtt-fixtures`, `cannot list kits/cue-batch-fixtures/expected`); the kits/ folder is not in the public tree. I did not run these two on the unpatched tree, so "unrelated to my change" rests on the messages, not on a before/after run.
- Patches dry-run apply cleanly to a fresh copy of the d323efd5 files.

## NOT_RUN
- GorAVFFmpegAdapter build with the tap (CFFmpeg: libavformat headers missing here, fails the same before my edit). Prerequisite: FFmpeg headers or a Mac. The hunk is read against the surrounding code only (`fmt.pointee.streams[...]` as at :344, `gorav_av_nopts_value()` as at :1387).
- Real packets from a real file; the session-side wiring above; macOS.
