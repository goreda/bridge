# W-gdb-035 A/V sync boundary decision goldens
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-035

```packet-json
[product source removed 2026-12-25: 32 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
wait/present/drop decisions at the tolerance boundary are where frame-drop and desync bugs live; the decision function exists but lacks boundary-precision goldens.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51; FrameDecision + AVSyncDecider.decide below, lines 17-75).
- real test command: the returned checker runs on Linux; existing ledger/pacing suites stay green.

## expected behaviour
goldens at +/-1ms around the thresholds: straddling sequences, drop-burst recovery; expected decision per frame with the tolerance constant named explicitly; JSON fixtures + checker.

## exact call site and interface
AVSyncDecider.decide's signature and FrameDecision's cases (pinned excerpt) are the asserted interface.

## behaviour that must not change
the decision function's semantics at the pin stay; no physical-device claims.

## acceptance test (from the product repo)
goldens replay green against the pinned function; a +/-1ms flip is caught.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51, lines 17-75 of 1382)
```swift id=source1
[product source removed 2026-12-25: 54 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"ticks":[{"pts":1.0,"now":0.981,"frameDuration":0.04,"expect":"show"},{"pts":1.0,"now":1.021,"frameDuration":0.04,"expect":"drop"},{"pts":1.0,"now":0.979,"frameDuration":0.04,"expect":"wait(0.021)"}],"toleranceMs":1}
```
