# W-gdb-022 WebVTT portable parser model + fixtures
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-022

```packet-json
[product source removed 2026-12-25: 38 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the subtitle line parses SRT and ASS only; WebVTT (the web standard sidecar) has no parser, so VTT sidecars are silently unusable.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVSubtitles/SRTParser.swift (sha256 49ab4d12, 94 lines, whole file below) - the parser ABI to mirror; Sources/GorAVSubtitles/SubtitleCue.swift (sha256 2311ed30) - the cue type.
- real test command: swift run subtitle-srt-tests stays green; the returned parser runs its own portable tests.

## expected behaviour
a bounded WebVTT parser producing the pinned cue type: cue timings with settings, identifiers, regions, NOTE/style blocks skipped typed, malformed-input recovery with typed errors; synthetic fixtures (basic, settings permutations, overlap, unicode incl. Turkish i cases, truncated).

## exact call site and interface
the parser signature mirrors SRTParser's (pinned excerpt) and emits SubtitleCue values; no rendering, no font assumptions.

## behaviour that must not change
existing subtitle suites stay green; the cue type is unchanged.

## acceptance test (from the product repo)
parser tests PASS on Linux; malformed inputs produce the typed errors in the table; existing subtitle suites stay green.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVSubtitles/SRTParser.swift (sha256 49ab4d12, lines 1-94 of 94)
```swift id=source1
[product source removed 2026-12-25: 87 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVSubtitles/SubtitleCue.swift (sha256 2311ed30, lines 1-32 of 32)
```swift id=source2
[product source removed 2026-12-25: 28 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```text id=fixtures1
WEBVTT

00:00:01.000 --> 00:00:03.000 line:90%
Merhaba dunya

00:00:04.000 --> 00:00:06.000
Ikinci cue
# expect: 2 cues; timings in seconds; settings preserved typed; NOTE blocks skipped
```
