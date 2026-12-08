# 1ns-74 — audio seek(0) re-decode difference, five codecs (Linux reproduction)

Status: EXECUTED on Linux (read-only reproduction, no product change, no patch
proposal). Swift/macOS NOT_RUN (prerequisite: macOS host, unavailable).

## (a) Reproduction

Streams: generated, 3 s, 440 Hz sine, 48000 Hz mono, FFmpeg CLI 8.1.3-instinct
(/opt/instinct/media/bin/ffmpeg; commands in EXECUTED-LOG). No bridge audio.
Decode stack: PyAV 17.1.0 (libavcodec 62.28.101, libavformat 62.12.101,
libavutil 60.26.101). Pass: decode all -> sha256; then seek(0) +
avcodec flush -> decode all -> sha256; samples = packed s16 stereo 48000.

| codec | container | digest equal | first diff sample | samples initial | samples seek0 |
|-------|-----------|--------------|-------------------|-----------------|---------------|
| aac   | .m4a      | no           | 0                 | 297792          | 297792        |
| mp3   | .mp3      | no           | 158               | 296192          | 296192        |
| opus  | .ogg      | no           | 0                 | 299008          | 299584        |
| ac3   | .ac3      | yes          | -                 | 294784          | 294784        |
| eac3  | .ec3      | yes          | -                 | 294784          | 294784        |

Digests (initial, seek0+flush):
- aac:  f755a2cbece7f5cf7fcc85673faab8d113d2e638430b701067d4b044a0f2ee05,
        fe02853e7a3237a5a5a8db2df07af26b04f817ae661b171bf3ec4d411a7f1598
- mp3:  4349c2a3f56778d6fce4e0cdc85baad5b6c2403733d0a7d9e3f1782950eca311,
        31f10e8ac2026d8c3369d00a2d629ea9282c128d0e1747ccf31429a934188b9f
- opus: 28230c014d0a326d1f727735227fda8e578cedab96a6e9a936e88322acb4e7e2,
        b62d7f163b0e5989862dd0c56b1136b22fbce72abbb7065675c31654180f82af
- ac3:  50c0b44bd7ae1f84ccf6db9345462cf34ba41631b9f4ff7aeeeaa3763fd98c53 (both)
- eac3: feb586857a0b2ac2f3a920217dd36c7be4c37a0a35b865f54177a08a10561dd0 (both)

Character (EXECUTED):
- aac: deterministic (two harness variants, identical digests). 3788 samples
  differ, all inside [0, 69127] (~1.44 s head); bit-identical after. No shift
  (best alignment offset 0).
- opus: deterministic count effect: seek0 delivers 576 extra head samples
  (+12 ms; initial trims them). After aligning at +576, 1344 samples [0,1343]
  differ, remainder bit-identical, tails equal length.
- mp3: 34 samples in [158, 191] differ. This small head region is
  nondeterministic per decode: any two decodes (initial vs seek0, reopen vs
  reopen) differ there, digests stable only within one process layout. The
  seek0-vs-initial difference is therefore not seek-specific for mp3.
- ac3, eac3: bit-identical across initial, seek0, and repeated reopens.

So the recorded seek(0) re-decode difference reproduces for aac and opus
(deterministic) and mp3 (head-region decode instability); ac3 and eac3 do not
reproduce it on this stack (digests equal).

## (b) Public snapshot check

NOT_FOUND. Search strings: find -name "FFmpegSoftwareAudioDecoder.swift",
grep -r "GorAVFFmpegAdapter", under src/gorav@4dbed5f4 at bridge head
f8fa4862 (commit sha read from the snapshot path: gorav @ 4dbed5f4).
The snapshot's Sources/ holds only GorAVSeekComposition and GorAVPlaybackCore;
Package.swift still lists the GorAVFFmpegAdapter target, but
Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift and the priming
codec path are not in the current public snapshot, so no codec's skip/priming
value can be named from source. (snapshots/LATEST carries a copy but
snapshots/README.md marks it stale, do-not-read; per the card its contents
were not used.) Stop.

secret scan: clean
