# 1ns-181 return: test-first host for the embedded subtitle session side (lab 1ns)

Tree used: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Target: embedded-session-tests (Package.diff adds it beside subtitle-track-tests, GorAVSubtitles only, Linux).
Every check NOT_RUN: no toolchain on this machine; in2 compiles and runs. Written from the public sources
and returns/in2-144 (tap), in2-57 (identity default), in2-65 (EmbeddedCueDecoder).

Names in2-150 must add (README flag per the card):
- `embeddedStreamCodec(_ codecID: String, extradata: Data?) -> (EmbeddedCueDecoder.Codec, Data?)?`
  (nil = stream not chosen; srt/subrip -> .srt, ass -> .ass with extradata as header, webvtt -> .webvtt).
- `SubtitleSidecarSession.applyEmbedded(_ events: [CueOutputEvent])` (session entry the packet side feeds).

Check -> product file:line each check reads:
- E1 codec/header pick: the chooser in2-150 adds; codec enum at EmbeddedCuePacket.swift:18 (returns/in2-65),
  tap source FFmpegSoftwareDecoder.swift:1383 (in2-144 finding).
- E2 identity default: EmbeddedCueDecoder init defaults slot .primary, trackContentID 0
  (EmbeddedCuePacket.swift:25-26; in2-57 README judgment call 1); appeared event shape at
  Sources/GorAVSubtitles/SubtitleCueOutput.swift:13; CueIdentity at SubtitleController.swift:13-19.
- E3 clear from the clock side: session sample entry SubtitleSidecarSession.swift:121-127,
  disappeared event SubtitleCueOutput.swift:15; applyEmbedded must never emit .disappeared itself.
- E4 nil sink: static read of the in2-144-patched FFmpegSoftwareDecoder.swift (tap :104, drop :1383);
  needs the patched file path as arguments[1]; FAILs naming the prerequisite when absent.
- E5 sidecar unaffected: replaceSource SubtitleSidecarSession.swift:45, select :78, sample :121;
  same fixture shape as cue-output-tests main.swift:150-183.

Done shape per the card: main.swift (check(name, ok) lines, TOTAL line), Package.diff, this README.
A failing check names either a product defect or a test defect; in2 says which.
Public web only, no push, no held files touched, no audio, no credentials.
