# W-gdb-023 ASS override-tag semantics fixture atlas
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-023

```packet-json
[product source removed 2026-12-25: 90 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
ASS override tags (pos, an, move, fade, clip) are detected, reported as UNSUPPORTED and stripped by ASSParser, but there is no fixture atlas of that reporting/stripping behavior, so a regression in the typed reporting ships silently (an override block left in rendered text, or a lost OverrideReport).

## reproducer
- repo: goreda/gorav @ 91a8b69abe9ce61e31188e3d426477a3f8528ede (branch main).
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
    /tmp/packet-proof-464pwefh/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSAtlasTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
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
[19/23] Compiling subtitle_ass_tests ASSTests.swift
[20/23] Emitting module subtitle_ass_tests
[21/24] Wrapping AST for subtitle-ass-tests for debugging
[22/24] Write Objects.LinkFileList
[23/24] Linking subtitle-ass-tests
Build complete! (2.81s)
ALL_CHECKS_PASS
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSAtlasTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 5 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-464pwefh/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-464pwefh/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
[0/1] Planning build
Building for debugging...
[0/6] Write sources
[1/6] Write swift-version--9C6B84B6E025C5B.txt
[3/7] Emitting module subtitle_ass_atlas_tests
[4/7] Compiling subtitle_ass_atlas_tests ASSAtlasTests.swift
[5/8] Wrapping AST for subtitle-ass-atlas-tests for debugging
[6/8] Write Objects.LinkFileList
[7/8] Linking subtitle-ass-atlas-tests
Build complete! (0.73s)
ass-atlas-tests: 32 PASS, 0 FAIL
```
