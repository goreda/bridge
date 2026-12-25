# W-gdb-023 ASS override-tag semantics fixture atlas
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-023

```packet-json
{
  "packet_id": "W-gdb-023",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "c82dc6b8d46f81fc521ff93231060ea7b57b330a",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/ASSParser.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "ASSParser.parse -> Document { cues, unsupportedOverrides: [OverrideReport] }",
    "types": "OverrideReport { cueIndex: Int, tags: [String] }; ParseError.overrideOnlyText(line: Int); override rendering semantics UNSUPPORTED: reported + stripped, never interpreted",
    "ownership_lifetime": "documents are value types; override blocks removed from text, never rendered",
    "caller": "atlas runner (reviewer-runnable)",
    "callee": "ASSParser.parse -> Document { cues, unsupportedOverrides: [OverrideReport] } + typed ParseError.overrideOnlyText(line:)"
  },
  "test": {
    "command": "swift run subtitle-ass-tests && swift run subtitle-ass-atlas-tests",
    "expected": "exit 0; subtitle-ass-tests stays green (existing checks); atlas suite's final line matches '^ass-atlas-tests: [1-9][0-9]* PASS, 0 FAIL$'; atlas rows assert exact OverrideReport lists + stripped text against the real ASSParser; one mutated tag list or unstripped block fails with its row id",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "kits/ass-override-atlas/",
      "Sources/subtitle-ass-tests/"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/subtitle-tests/ASSTests.swift",
        "block": "rf0"
      },
      {
        "path": "Package.swift",
        "block": "rf1"
      },
      {
        "path": "Sources/subtitle-tests/ASSAtlasTests.swift",
        "block": "rf2"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "c82dc6b8d46f81fc521ff93231060ea7b57b330a",
    "command": "swift run subtitle-ass-tests && swift run subtitle-ass-atlas-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:31:09.890739+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "ass-atlas-tests: 32 PASS, 0 FAIL",
    "inline_files": [
      {
        "path": "Sources/subtitle-tests/ASSTests.swift",
        "block": "rf0",
        "sha256": "24e5725df5d8d0d7905f2072e70ebcdeb215bebc155c4c86bdf843d816a988cb"
      },
      {
        "path": "Package.swift",
        "block": "rf1",
        "sha256": "d432e750a7372190a7be5b61346b576dbe0b35deb7b4b34e1b3f1d6615a2696e"
      },
      {
        "path": "Sources/subtitle-tests/ASSAtlasTests.swift",
        "block": "rf2",
        "sha256": "10bf2f1c11bdf97ca8691a3d840dec2c50ecd040c8af9e278a04dbf33dc78f90"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "ab2fe2e8142db2f0285473a088fe82c3780dd067eaa2d6abb7fcfa385b28380a",
    "last_5_lines": [
      "[5/8] Wrapping AST for subtitle-ass-atlas-tests for debugging",
      "[6/8] Write Objects.LinkFileList",
      "[7/8] Linking subtitle-ass-atlas-tests",
      "Build complete! (0.71s)",
      "ass-atlas-tests: 32 PASS, 0 FAIL"
    ],
    "receipt_sha256": "4542167a8bca7f9a95fb1b5960317a9f5135f205f0533db03f7a0d02a8de8c12"
  }
}
```

## problem (what fails for the user)
ASS override tags (pos, an, move, fade, clip) are detected, reported as UNSUPPORTED and stripped by ASSParser, but there is no fixture atlas of that reporting/stripping behavior, so a regression in the typed reporting ships silently (an override block left in rendered text, or a lost OverrideReport).

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVSubtitles/ASSParser.swift (sha256 4c16b99f, 301 lines; first 60 below) - the tag surface; Sources/GorAVSubtitles/SubtitlePlan.swift (same pin) - the layout consumer.
- real test command: swift run subtitle-ass-tests stays green.

## expected behaviour
a fixture atlas over the parser's REAL override surface: literal .ass snippets per override class asserting (a) the override block is removed from cue text, (b) it is reported in Document.unsupportedOverrides as exact OverrideReport(cueIndex, tags) rows, (c) override-only cue text yields the typed overrideOnlyText(line:) outcome; malformed tags degrade typed. no geometry/layout oracle exists at this pin - override rendering semantics are UNSUPPORTED and uninterpreted, and the atlas must not invent one.

## exact call site and interface
ASSParser's tag output (pinned excerpt) is the vocabulary; atlas = fixtures + expected tables + runner.

## pinned ABI decisions (integrator, 2026-11-15; geometry claim corrected)
the parser's REAL override surface (ASSParser.swift excerpt above): override blocks "{...}" are DETECTED, REMOVED from cue text, and REPORTED as UNSUPPORTED - public struct OverrideReport { cueIndex: Int; tags: [String] } collected in Document.unsupportedOverrides; a cue whose text is only override blocks yields the typed .overrideOnlyText(line:) outcome; a block with no backslash tag reports tags == []. NO rendering semantic inside override blocks is interpreted: there is no geometry/layout oracle at this pin, so the atlas asserts REPORTS + STRIPPED TEXT, never geometry. the earlier "expected geometry" framing is replaced accordingly.

## behaviour that must not change
existing ASS checks stay green; no font measurement assumption - the documented fixed cell metrics stand.

## acceptance test (from the product repo)
the atlas replays green against the pinned ASSParser: every override fixture asserts exact OverrideReport rows + stripped text; one mutated tag list or unstripped block fails.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVSubtitles/ASSParser.swift (sha256 4c16b99f, lines 1-60 of 301)
```swift id=source1
[product source removed 2026-12-25: 53 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```text id=fixtures1
Dialogue: 0,0:00:01.00,0:00:03.00,Default,,0,0,0,,{\pos(320,240)\fad(200,100)}Merhaba
# expect: cue text == "Merhaba"; unsupportedOverrides == [OverrideReport(cueIndex: 0, tags: ["\\pos","\\fad"])]
Dialogue: 0,0:00:04.00,0:00:05.00,Default,,0,0,0,,{\pos(1,1)}
# expect: typed overrideOnlyText(line: 2)
```









```text id=rf0
[product source removed 2026-12-25: 104 lines of product code; BLOCK 2536(a)]
```

```text id=rf1
[product source removed 2026-12-25: 206 lines of product code; BLOCK 2536(a)]
```

```text id=rf2
[product source removed 2026-12-25: 76 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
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
[19/23] Compiling subtitle_ass_tests ASSTests.swift
[20/23] Emitting module subtitle_ass_tests
[21/24] Wrapping AST for subtitle-ass-tests for debugging
[22/24] Write Objects.LinkFileList
[23/24] Linking subtitle-ass-tests
Build complete! (2.85s)
ALL_CHECKS_PASS
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-x5hbbmdp/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-x5hbbmdp/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
[0/1] Planning build
Building for debugging...
[0/6] Write sources
[1/6] Write swift-version--9C6B84B6E025C5B.txt
[3/7] Compiling subtitle_ass_atlas_tests ASSAtlasTests.swift
[4/7] Emitting module subtitle_ass_atlas_tests
[5/8] Wrapping AST for subtitle-ass-atlas-tests for debugging
[6/8] Write Objects.LinkFileList
[7/8] Linking subtitle-ass-atlas-tests
Build complete! (0.71s)
ass-atlas-tests: 32 PASS, 0 FAIL
```
