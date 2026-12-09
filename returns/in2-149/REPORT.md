# in2-149 ordered patch series for in2-139..146 (LAB: in2)

Bridge tip 430b050a, last read 2026-12-09 23:03 UTC. Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Series: series/01-in2-139.patch .. series/08-merged-Package.patch, each `patch -p1`, in filename order.

## (a) One ordered series, one merged Package.swift

EXECUTED: on a fresh copy of the d323efd5 tree the eight patches apply in order with zero failed hunks (`patch -p1 --forward`, every patch rc=0) and produce a tree byte-identical to the reference build tree (diff -r clean).
- 01 in2-139: SeekComposition.swift + GorAVEmbeddedSession.swift + new files (SeekLandingStateMachine, SeekTagAdapter, ExactElapsed, SeekGateDriver, gate-driver-tests).
- 02 in2-140: GorAVEmbeddedSession.swift (seek(bySeconds:)) + SeekTarget.swift + seek-target-tests. One adjacent-insertion conflict with 01 resolved as a union (both blocks kept).
- 03 in2-141 with the decode hook DROPPED (see (b)).
- 04 in2-142: FFmpegSoftwareDecoder.swift + DecodePathCounter.swift + decode-path-counter-tests.
- 05 in2-144: FFmpegSoftwareDecoder.swift (subtitlePacketSink) + GorAVSubtitles additions + embedded-cue-tests + ass-duplicate-format-tests. Three-way merged onto 04's FFmpegSoftwareDecoder.swift, clean.
- 06 in2-145: supersedes 139's SeekGateDriver/SeekLandingStateMachine/gate-driver-tests and the session's gate wiring (GatePollComparison, default .atLeast).
- 07 in2-146: GorAVMetalPresenter/core/MetalRenderer.swift + PresentSampler.swift + present-sampler-tests.
- 08: ONE merged Package.swift change replacing the six per-card Package.diff files. GorAVCore sources = Boundary, AdmissionTable, OpenURLRouter, SeekTarget, GorAVLogLines, GorAVLogSink, DecodePathCounter, PresentSampler; GorAVSubtitles line from in2-144; seven new executable targets inserted once after seek-pacing-tests.
GorAVLogLines.swift and GorAVLogSink.swift are byte-identical in in2-141/142/146; the file appears once (in 03).

## (b) Dropped: the in2-141 decode hook

Removed from the session patch: the `decodeLogged` property, the `logDecodePlacement()` call after `emitFirstFrame()`, and the whole `logDecodePlacement()` function (the "[gorav] decode vt zero-copy=... reason=..." emission at GorAVEmbeddedSession.swift, in in2-141's patch at hunks adding lines 224-225 and 1365-1376 of the patched file). Kept: the nil-default `logSink` and the two "[gorav] open" lines. The decode line is now emitted only at the in2-142 site (FFmpegSoftwareDecoder.swift :1341 via decodeLogSink). GorAVLogLines.decodeLine (the format helper) stays: gorav-loglines-tests covers it and it is shared code, not the hook.

## (c) vtt-parser-tests and cue-output-tests, before and after

EXECUTED (Linux Swift 6.0.3), logs in logs/:
- vtt-parser-tests: BEFORE 13 PASS 1 FAIL, AFTER 13 PASS 1 FAIL. The FAIL is identical: "fixtures dir readable kits/vtt-fixtures".
- cue-output-tests: BEFORE 74 PASS 2 FAIL, AFTER 74 PASS 2 FAIL. Identical FAILs: "cannot list kits/sidecar-fixtures/expected" and "cannot list kits/cue-batch-fixtures/expected".
CARD PREMISE WRONG: the fixture dirs are not on the bridge. kits/ holds only n03-negstart-mismatch and b7-transport-flake (unrelated). The FAILs are missing-fixture FAILs on both trees, unchanged by the series. No fixtures were invented.

## Builds and tests on the patched tree (Linux Swift 6.0.3)

EXECUTED: gate-driver-tests 11/11, seek-target-tests 32/32, gorav-loglines-tests 26/26, decode-path-counter-tests 18/18, present-sampler-tests 19/19, embedded-cue-tests 144/144, ass-duplicate-format-tests 19/19 (ALL PASS, logs/). swift build rc=0: GorAVCore, GorAVPlaybackCore, GorAVSubtitles.
NOT_RUN (prerequisite: FFmpeg headers or a Mac): GorAVSeekComposition and GorAVFFmpegAdapter targets, fail at Sources/CFFmpeg/shim.h:16 'libavformat/avformat.h' file not found.
NOT_RUN (prerequisite: a Mac): GorAVEmbeddedShell and GorAVMetalPresenter (AppKit/Metal).
Call-site file:line (unchanged from the card returns): seek gate wiring GorAVEmbeddedSession.swift :1021/:1037 (in2-139/145); seek(bySeconds:) GorAVEmbeddedSession.swift (in2-140); open lines GorAVEmbeddedSession.swift (in2-141); decode counter FFmpegSoftwareDecoder.swift :1341 (in2-142); subtitle tap FFmpegSoftwareDecoder.swift :1383 (in2-144); present sampler MetalRenderer.swift :1496/:1534 (in2-146).

## Judgment calls

1. The 01/02 adjacent insertion resolved as a union (both the gateCounters block and seek(bySeconds:)).
2. in2-144's FFmpegSoftwareDecoder.swift was based on pristine; three-way merged onto in2-142's version (clean, no conflict markers).
3. The merged Package.swift inserts the seven test targets in card order after seek-pacing-tests.
4. gorav-loglines-tests (26 checks) still passes with the decode hook dropped: its coverage is the line formats, not the session emission.
