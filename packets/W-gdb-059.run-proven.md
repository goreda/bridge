# W-gdb-059 subtitle track selection witness (product suite)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-059

```packet-json
{
  "packet_id": "W-gdb-059",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
  "touched_files": [
    {
      "path": "Sources/subtitle-tests/SubtitleTrackTests.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "product test target subtitle-track-tests",
    "types": "see excerpt",
    "ownership_lifetime": "product sources at the pinned sha",
    "caller": "lab run-proof gate",
    "callee": "subtitle-track-tests (product target on main)"
  },
  "test": {
    "command": "swift run subtitle-track-tests",
    "expected": "exit 0; final line 'ALL_CHECKS_PASS'",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/subtitle-tests/SubtitleTrackTests.swift"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/subtitle-tests/SubtitleTrackTests.swift",
        "block": "rf1"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run subtitle-track-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:58:47.361182+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "ALL_CHECKS_PASS",
    "inline_files": [
      {
        "path": "Sources/subtitle-tests/SubtitleTrackTests.swift",
        "block": "rf1",
        "sha256": "5ec765fbf610bc32c7ea9413e5fca581cc005ecd2b5219f0cb850a70aad169c1"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "b5cb7e805135478b5ac73750c5ee603456077c7e910257e49c75c9c21c7d15d3",
    "last_5_lines": [
      "PASS: non-adjacent overlap flagged",
      "PASS: adjacent overlap still flagged",
      "PASS: loader carries skippedStyles [GorAVSubtitles.ASSParser.SkippedStyle(line: 3, reason: \"bad colour\")]",
      "PASS: loader: bad style not adopted",
      "ALL_CHECKS_PASS"
    ],
    "receipt_sha256": "5f0f07656d360289db26b90c8a9484eddbec5af0478ee783a64094ff626a5af8"
  }
}
```

## problem (what fails for the user)
wrong track selection shows the owner the wrong subtitle language; the product suite pins track ordering and selection

## reproducer
- repo: goreda/gorav @ 91a359f7b38cc0e6c4974661d85f389ef6041b1f (branch main).
- real source: Sources/subtitle-tests/SubtitleTrackTests.swift (product suite inlined below).
- real test command: swift run subtitle-track-tests (product's own target on main, Linux).

## expected behaviour
exit 0 with the product suite's summary line 'ALL_CHECKS_PASS'; any regression fails with its row id.

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=fixtures1
fixtures are embedded in the product suite (inlined above).
```

```text id=actual_run_log
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-czw20tbu/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-czw20tbu/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-czw20tbu/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
Building for debugging...
[0/7] Write sources
[2/7] Write swift-version--9C6B84B6E025C5B.txt
[4/14] Emitting module GorAVSubtitles
[5/20] Compiling GorAVSubtitles ASSParser.swift
[6/20] Compiling GorAVSubtitles SRTParser.swift
[7/20] Compiling GorAVSubtitles SubtitleAutoLoad.swift
[8/20] Compiling GorAVSubtitles SubtitleController.swift
[9/20] Compiling GorAVSubtitles SubtitleCue.swift
[10/20] Compiling GorAVSubtitles SubtitleCueDelivery.swift
[11/20] Compiling GorAVSubtitles SubtitleCueOutput.swift
[12/20] Compiling GorAVSubtitles SubtitlePlan.swift
[13/20] Compiling GorAVSubtitles SubtitleSchedule.swift
[14/20] Compiling GorAVSubtitles SubtitleSidecarSession.swift
[15/20] Compiling GorAVSubtitles SubtitleTrack.swift
[16/20] Compiling GorAVSubtitles VTTParser.swift
[17/21] Wrapping AST for GorAVSubtitles for debugging
[19/23] Emitting module subtitle_track_tests
[20/23] Compiling subtitle_track_tests SubtitleTrackTests.swift
[21/24] Wrapping AST for subtitle-track-tests for debugging
[22/24] Write Objects.LinkFileList
[23/24] Linking subtitle-track-tests
Build complete! (2.97s)
PASS: load .srt -> 2 cues
PASS: srt load carries no PlayRes
PASS: srt cue times
PASS: load .ass -> 1 cue + 1 style
PASS: ass load carries PlayRes through loader
PASS: ass \N -> break
PASS: ass override surfaced UNSUPPORTED
PASS: unknown ext refused
PASS: missing file refused
PASS: clean schedule no issues
PASS: before first cue -> nil
PASS: inside first cue
PASS: end is exclusive
PASS: gap between cues -> nil
PASS: inside second cue
PASS: after last cue -> nil
PASS: out-of-order flagged
PASS: overlap flagged (non-adjacent earlier cue)
PASS: overlap -> latest-starting cue wins
PASS: unordered input: latest-starting wins
PASS: non-adjacent overlap flagged
PASS: adjacent overlap still flagged
PASS: loader carries skippedStyles [GorAVSubtitles.ASSParser.SkippedStyle(line: 3, reason: "bad colour")]
PASS: loader: bad style not adopted
ALL_CHECKS_PASS
```
