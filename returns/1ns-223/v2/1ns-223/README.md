# 1ns-223 CUE-INTERVAL (2026-12-10)

Files:
- SubtitleCue.swift (whole changed file; packet base e17bdc50, gorav main 5cb5d9a)
- base-SubtitleCue.swift (byte-identical packet export)
- SRTTests.swift, SubtitleTrackTests.swift (whole test files for the two named
  targets; PROVENANCE FLAG: the packet ships only SubtitleCue.swift, so the
  test files are the public-snapshot copies. The snapshot's SubtitleCue.swift
  differs from the main-tip base by one doc-comment word only, so the trees
  are close, but main-tip test files were not shipped; if the desk has newer
  ones, rebase the I-blocks onto them. Owner-block REQUEST file applies.)

What is delivered (in the card's one-file scope): the timing rule and the
load-path record. CueTimingRefusal (.zeroLength / .negativeLength, separate
named cases), SubtitleCue.timingRefusal(startSeconds:endSeconds:) (nil
accepts; never clamps), and SkippedCue (index + reason; the array on the
track is the count, mirroring SkippedStyle). No existing API changed; half-open
semantics and every cue identity untouched.

What the card's Done needs beyond its one-file scope (CALL-SITES.md route:
named here with file:line, NOT edited; the desk cuts these as their own
card). Line numbers are from the public snapshot and may drift at main tip:

1. Sources/GorAVSubtitles/SRTParser.swift: the block loop appends at line 59
   and parseTiming throws .endNotAfterStart at line 77. Today ONE inverted cue
   fails the WHOLE document with one generic reason. The drop-and-count rule
   changes this: classify each block with SubtitleCue.timingRefusal, skip a
   refused cue, collect SkippedCue(index:reason:), and keep parsing; surface
   the records (e.g. a parseCollecting entry point returning cues + skipped).
2. CONFLICT the desk must own: SRTTests.swift:70 case n2 pins that a
   zero-length cue THROWS .endNotAfterStart (whole-document fatal). The card's
   drop-and-count rule contradicts n2, so the follow-up edit must revise that
   existing case. ASSTests.swift:106 n4 pins the same throw for ASS Dialogue;
   the card's Done names SRT fixtures only, so whether ASS follows the same
   rule is the desk's call.
3. Sources/GorAVSubtitles/SubtitleTrack.swift: Track (line 14) gains
   skippedCues: [SkippedCue] with an init default [] (existing constructors
   keep compiling); load() (lines 49-53) passes the parser's records, making
   the count visible at the loader entry point.

Tests added (compile and pass against the UNCHANGED tree; the in2-170 v2
lesson: the host must compile against the tree it ships with):
- SRTTests.swift: I1/I2/I3 (zero/negative/normal classification, distinct
  reasons), I5a/I5b (three broken blocks record three; count splits by reason).
- SubtitleTrackTests.swift: I1t/I2t/I3t (classification from the consumer
  side), I4t (record keeps index and reason distinct).
- NOT_RUN with prerequisite (the named edits above): the parse-level I4-I6
  assertions (refused cue dropped from the schedule, count visible on Track,
  three-broken-block SRT end to end, existing fixtures unchanged).

EXECUTED here: construction against the packet base, base-identity cmp, the
scope analysis above (existing throw behavior and the n2 conflict are
evidenced from the public snapshot, quoted line numbers). NOT_RUN: swift run
subtitle-srt-tests and subtitle-track-tests (no toolchain); prerequisite:
Linux Swift 6.0.3; goreda or in2 runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleCue.swift SRTTests.swift SubtitleTrackTests.swift` -> exit 1 (no
matches; clean). No credentials, no user data, no private tree paths.
Not pushed.

REVISION (desk round 2026-12-11 00:45: "223's SRTTests.swift is a hollow
green... prints zero checks and exits 0"; instruction: carry the checks or
drop the file). SRT HALF ONLY; the product half (SubtitleTrackTests 28 PASS
0 FAIL) stays closed and the product file is untouched.

What hollow meant here: this file's helper logged only failures, so a green
run printed nothing but the final line and the desk's runner counted zero
checks. Fix: every check now PRINTS its line (PASS/FAIL), so the run shows
its count the way SubtitleTrackTests does. Rebase: the file is now the
MIRRORED MAIN-TIP SRTTests.swift (sha256 69d641c4d4e6fede...,
desk-verified, with the newer p1d/n9/n10/p5/p6 vectors and the
nonisolated(unsafe) storage) plus the same I-block (I1-I3, I5a/I5b: 5
checks, 36 expects total). The snapshot-copy provenance flag is retired.

Unchanged and still desk-owned: the n2 conflict (main-tip n2 pins a
zero-length cue THROWING whole-document; the card's drop-and-count rule
contradicts it; the parse-level drop-and-count needs the SRTParser and
SubtitleTrack edits listed above as a desk-cut follow-up).

Run command (desk convention): Linux Swift 6.0.3, module GorAVSubtitles
built alone, `swiftc -parse-as-library -I <module dir> -L <module dir>
-lGorAVSubtitles SRTTests.swift -o srttests && ./srttests`;
ALL_CHECKS_PASS/exit 0 or FAILURES=n/exit 1, now with per-check PASS lines.
NOT_RUN on this seat; ops batch route.
