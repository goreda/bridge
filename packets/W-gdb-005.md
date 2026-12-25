# W-gdb-005 195b-56/60 cue batch fixtures
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-005

```packet-json
[product source removed 2026-12-25: 37 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
subtitle cue output (rows 195b-56/60: sidecar discovery/load/select -> cue/clear batches) is covered by 74 Linux checks, but the batch-boundary fixtures are hand-built inside the suite; there is no independent deterministic fixture pack a second implementation or a reviewer can replay - batch boundary bugs (overlap, clear ordering, unicode) ship as wrong or flickering subtitles.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav).
- real source: Sources/cue-output-tests/main.swift (sha256 4037a67b, 20040B) - the 74-check suite; Sources/GorAVSubtitles/SubtitleSidecarSession.swift and Sources/GorAVSubtitles/SubtitleCueDelivery.swift (same pin) - the batching code under test.
- real test command: swift run cue-output-tests (74 PASS, 0 FAIL on Linux, Swift 6.1.2).

## expected behaviour
a deterministic cue-batch fixture pack: generator + expected tables for overlapping cue start/end at one instant, explicit clear events, out-of-order and zero-duration cues, unicode (Turkish dotted/dotless i, combining marks), and a 10000-cue ordering-stability case; expected active-set and clear tables per sample instant on a documented sampling grid.

## exact call site and interface
SubtitleCueDelivery's batch output shape (pinned files); the pack's expected tables are written against that shape so cue-output-tests can consume them.

## pinned ABI decisions (integrator, 2026-11-15)
batch transport types (SubtitleCueDelivery.swift / SubtitleCueOutput.swift / SubtitleController.swift, same pin):
- public enum CueOutputEvent: Equatable, Sendable { appeared(slot: SubtitleController.Slot, identity: SubtitleController.CueIdentity, cue: SubtitleCue); disappeared(slot: SubtitleController.Slot, identity: SubtitleController.CueIdentity) }
- public struct SubtitleController.CueIdentity: Equatable, Sendable { trackContentID: UInt64; cueIndex: Int } - stable across seeks; changes only on track content change
- public enum SubtitleController.Slot { primary, secondary }
- public struct SubtitleCueBatch: Equatable, Sendable { session: UInt64; generation: UInt64; sequence: UInt64; reset: Bool; closed: Bool; events: [CueOutputEvent] }
- ordering at the pin: within one sample, disappeared precedes the appeared event that replaces it; emit-on-change only; a non-finite clock sample never advances state; reset() returns explicit clears the caller MUST deliver.
fixture expected tables are written against exactly these shapes.

## behaviour that must not change
the 74 existing checks stay green; text fixtures only - no media bytes, fonts or captures.

## acceptance test (from the product repo)
the pack replays green against the pinned batching code; one mutated expected row fails; the 10000-cue case runs in bounded time on Linux.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVSubtitles/SubtitleCueDelivery.swift (sha256 c0def67c, lines 1-80 of 89)
```swift id=source1
[product source removed 2026-12-25: 77 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVSubtitles/SubtitleCue.swift (sha256 2311ed30, lines 1-32 of 32)
```swift id=source2
[product source removed 2026-12-25: 28 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"grid":"100ms","batch":{"session":7,"generation":1,"sequence":3,"reset":false,"closed":false,"events":[{"appeared":{"slot":"primary","identity":{"trackContentID":11,"cueIndex":4}}},{"disappeared":{"slot":"secondary","identity":{"trackContentID":11,"cueIndex":2}}}]},"note":"disappeared precedes the appeared event that replaces it"}
```
