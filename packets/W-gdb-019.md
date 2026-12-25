# W-gdb-019 adversarial seek vector pack
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-019

```packet-json
[product source removed 2026-12-25: 33 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
seeks pass through SeekComposition's typed outcomes, but there is no independent adversarial vector pack a reviewer can replay: edge seeks (GOP boundary, pre-zero, edit-list offset, back-to-back, seek-during-seek, seek-to-EOF) could regress silently.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVSeekComposition/SeekComposition.swift (sha256 6c43336c, 17930B) - the orchestration incl. the parkedVideo gate skip; Sources/seek-composition-tests/SeekCompositionTests.swift (sha256 f6a1ecfc, 33979B) - the existing suite.
- real test command: swift run seek-composition-tests (exit 0 on Linux, Swift 6.1.2, incl. the (c4) parked case).

## expected behaviour
a JSON seek-vector pack: the six edge classes above, each with the expected decision table (accepted target, anchor expectation, reset requirement, typed outcome); deterministic generator + checker scoring a candidate seek planner.

## exact call site and interface
coordinateSeekAudio's typed outcomes (pinned source) are the vocabulary the vectors assert; the pack's schema is the deliverable interface.

## pinned ABI decisions (integrator, 2026-11-15)
the typed outcome vocabularies the vectors assert (SeekComposition.swift excerpt + FFmpegSoftwareAudioDecoder.swift, same pin):
- public enum SeekAudioOutcome: String { nativeReady, resumeRefusedMuted, closeRequired, refusedMuted, ringResetRefusedMuted, firstFrameTimeoutMuted, videoRefusedResumed, ringResetRefusedResumed } - a refused VIDEO seek mutates nothing (producer resumed, ring intact); after a COMMITTED video seek there is no rollback: refused ring reset / refused audio seek / frame0 timeout CLOSE the audio leg (typed mute)
- public enum AudioSeekResult { refused(AudioSeekRefusal), nativeReady(binding: AudioSourceBinding, correlation: UInt64, commonTarget: RationalTime, seekTicks: Int64), closeRequired(binding: AudioSourceBinding, correlation: UInt64, nativeCode: Int32) } - av_seek_frame can mutate even on failure: closeRequired, never resume
- AudioSeekRefusal cases at the pin: .closed, .staleBinding, .poisoned, .legacyMode, .invalidTarget, .unknownOrigin, .notSeekable
every vector's expected outcome is one of these exact cases - no invented outcome strings.

## behaviour that must not change
existing composition checks stay green incl. (c4); no media bytes - synthetic stream descriptions only.

## acceptance test (from the product repo)
the pack replays green against the pinned orchestration; one flipped expected outcome fails; generator is byte-deterministic across runs.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVSeekComposition/SeekComposition.swift (sha256 6c43336c, lines 232-285 of 312)
```swift id=source1
[product source removed 2026-12-25: 54 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"class":"seek-to-EOF","expectedOutcome":"nativeReady"},
 {"class":"parked-seek","parkedVideo":true,"expectedOutcome":"nativeReady","note":"frame0 gate vacuous while parked"},
 {"class":"ring-reset-refused-after-commit","expectedOutcome":"ringResetRefusedMuted"}]
```
