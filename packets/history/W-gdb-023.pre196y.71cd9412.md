# W-gdb-023 ASS override-tag semantics fixture atlas
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-023

```packet-json
[product source removed 2026-12-25: 106 lines of product code; BLOCK 2536(a)]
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

```text id=rf1
[product source removed 2026-12-25: 104 lines of product code; BLOCK 2536(a)]
```

```text id=rf2
[product source removed 2026-12-25: 79 lines of product code; BLOCK 2536(a)]
```

```text id=rf3
[product source removed 2026-12-25: 71 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=actual_run_log
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-8p74mkxj/tree/Sources/subtitle-tests/SRTTests.swift
Building for debugging...
[0/7] Write sources
[2/7] Write swift-version--9C6B84B6E025C5B.txt
[4/14] Emitting module GorAVSubtitles
[5/19] Compiling GorAVSubtitles ASSParser.swift
[6/19] Compiling GorAVSubtitles SRTParser.swift
[7/19] Compiling GorAVSubtitles SubtitleAutoLoad.swift
[8/19] Compiling GorAVSubtitles SubtitleController.swift
[9/19] Compiling GorAVSubtitles SubtitleCue.swift
[10/19] Compiling GorAVSubtitles SubtitleCueDelivery.swift
[11/19] Compiling GorAVSubtitles SubtitleCueOutput.swift
[12/19] Compiling GorAVSubtitles SubtitlePlan.swift
[13/19] Compiling GorAVSubtitles SubtitleSchedule.swift
[14/19] Compiling GorAVSubtitles SubtitleSidecarSession.swift
[15/19] Compiling GorAVSubtitles SubtitleTrack.swift
[16/20] Wrapping AST for GorAVSubtitles for debugging
[18/22] Emitting module subtitle_ass_tests
[19/22] Compiling subtitle_ass_tests ASSTests.swift
[20/23] Wrapping AST for subtitle-ass-tests for debugging
[21/23] Write Objects.LinkFileList
[22/23] Linking subtitle-ass-tests
Build complete! (2.86s)
ALL_CHECKS_PASS
```
