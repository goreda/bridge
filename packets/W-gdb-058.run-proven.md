# W-gdb-058 SRT parser contract witness (product suite)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-058

```packet-json
{
  "packet_id": "W-gdb-058",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
  "touched_files": [
    {
      "path": "Sources/subtitle-tests/SRTTests.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "product test target subtitle-srt-tests",
    "types": "see excerpt",
    "ownership_lifetime": "product sources at the pinned sha",
    "caller": "lab run-proof gate",
    "callee": "subtitle-srt-tests (product target on main)"
  },
  "test": {
    "command": "swift run subtitle-srt-tests",
    "expected": "exit 0; final line 'ALL_CHECKS_PASS'",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/subtitle-tests/SRTTests.swift"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/subtitle-tests/SRTTests.swift",
        "block": "rf1"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run subtitle-srt-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:58:43.174636+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "ALL_CHECKS_PASS",
    "inline_files": [
      {
        "path": "Sources/subtitle-tests/SRTTests.swift",
        "block": "rf1",
        "sha256": "1ee9b6b646fdcf5f402fd289319a90b990af68bbb7919770ac0aabf311217de1"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "6285c56fcd6a8eafdf09095ebd24877794a0819da8ec4e85f1d684d3cb3d9376",
    "last_5_lines": [
      "[21/24] Wrapping AST for subtitle-srt-tests for debugging",
      "[22/24] Write Objects.LinkFileList",
      "[23/24] Linking subtitle-srt-tests",
      "Build complete! (2.84s)",
      "ALL_CHECKS_PASS"
    ],
    "receipt_sha256": "3695aac9e818803e5fbcf2a95c3e5b3999d53675cfd70fe49ce9629b997670a3"
  }
}
```

## problem (what fails for the user)
a malformed SRT cue that parses silently shows the owner broken subtitles; the product contract suite keeps typed refusals honest

## reproducer
- repo: goreda/gorav @ 91a359f7b38cc0e6c4974661d85f389ef6041b1f (branch main).
- real source: Sources/subtitle-tests/SRTTests.swift (product suite inlined below).
- real test command: swift run subtitle-srt-tests (product's own target on main, Linux).

## expected behaviour
exit 0 with the product suite's summary line 'ALL_CHECKS_PASS'; any regression fails with its row id.

```text id=rf1
[product source removed 2026-12-25: 79 lines of product code; BLOCK 2536(a)]
```

```text id=source1
[product source removed 2026-12-25: 79 lines of product code; BLOCK 2536(a)]
```

```text id=fixtures1
fixtures are embedded in the product suite (inlined above).
```

```text id=actual_run_log
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_0f29nk/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_0f29nk/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_0f29nk/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
Building for debugging...
[0/7] Write sources
[2/7] Write swift-version--9C6B84B6E025C5B.txt
[4/14] Emitting module GorAVSubtitles
[5/20] Compiling GorAVSubtitles SubtitleCueOutput.swift
[6/20] Compiling GorAVSubtitles SubtitlePlan.swift
[7/20] Compiling GorAVSubtitles SubtitleSchedule.swift
[8/20] Compiling GorAVSubtitles SubtitleSidecarSession.swift
[9/20] Compiling GorAVSubtitles SubtitleTrack.swift
[10/20] Compiling GorAVSubtitles VTTParser.swift
[11/20] Compiling GorAVSubtitles ASSParser.swift
[12/20] Compiling GorAVSubtitles SRTParser.swift
[13/20] Compiling GorAVSubtitles SubtitleAutoLoad.swift
[14/20] Compiling GorAVSubtitles SubtitleController.swift
[15/20] Compiling GorAVSubtitles SubtitleCue.swift
[16/20] Compiling GorAVSubtitles SubtitleCueDelivery.swift
[17/21] Wrapping AST for GorAVSubtitles for debugging
[19/23] Emitting module subtitle_srt_tests
[20/23] Compiling subtitle_srt_tests SRTTests.swift
[21/24] Wrapping AST for subtitle-srt-tests for debugging
[22/24] Write Objects.LinkFileList
[23/24] Linking subtitle-srt-tests
Build complete! (2.84s)
ALL_CHECKS_PASS
```
