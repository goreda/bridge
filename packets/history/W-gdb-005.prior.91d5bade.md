# W-gdb-005 195b-56/60 cue batch fixtures
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-005

```packet-json
{
  "packet_id": "W-gdb-005",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
      "excerpt_block": "source1"
    },
    {
      "path": "Sources/GorAVSubtitles/SubtitleCue.swift",
      "excerpt_block": "source2"
    }
  ],
  "interface": {
    "signatures": "sample(session: UInt64, generation: UInt64, filmTime: Double, ...); advance() -> SubtitleCueBatch?; close() -> SubtitleCueBatch?; reset() -> [CueOutputEvent]",
    "types": "CueOutputEvent { appeared(slot,identity,cue), disappeared(slot,identity) }; CueIdentity { trackContentID: UInt64, cueIndex: Int }; Slot { primary, secondary }; SubtitleCueBatch { session, generation, sequence, reset, closed, events }",
    "ownership_lifetime": "batches are value types owned by the consumer; reset() clears must be delivered",
    "caller": "MetalPresenter's subtitle consumer via SubtitleCueConsumer",
    "callee": "SubtitleCueProducer.sample(session:generation:filmTime:...) / advance() / close() -> SubtitleCueBatch"
  },
  "test": {
    "command": "swift run cue-output-tests",
    "expected": "exit 0; final line 'cue-output-tests: N PASS, 0 FAIL' with N >= 74; pack-replay rows green; mutated expected row fails with its row id printed",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "kits/cue-batch-fixtures/",
      "Sources/cue-output-tests/main.swift"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/cue-output-tests/CueBatchFixtureRows.swift",
        "block": "rf0"
      },
      {
        "path": "Sources/cue-output-tests/SidecarFixtureRows.swift",
        "block": "rf1"
      },
      {
        "path": "Sources/cue-output-tests/main.swift",
        "block": "rf2"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run cue-output-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:43:58.682618+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "0 FAIL",
    "inline_files": [
      {
        "path": "Sources/cue-output-tests/CueBatchFixtureRows.swift",
        "block": "rf0",
        "sha256": "20ea9866ee265c47368cc308236fedccff0643e43b62fd7b87096af27be60190"
      },
      {
        "path": "Sources/cue-output-tests/SidecarFixtureRows.swift",
        "block": "rf1",
        "sha256": "19c217c16242c802a0e4355577c9d5334e03a17cf83dda0f4e645cd798cc4385"
      },
      {
        "path": "Sources/cue-output-tests/main.swift",
        "block": "rf2",
        "sha256": "afbc53191abd1c96cde81b70b8c9e41e5513090722f0e63917f03fadf718b944"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "20a104fe9ed0136142ca51754d6bbf26cafa8dce2ade69561156ea030cbc2a03",
    "last_5_lines": [
      "ROW t11-renamed-file-row/discovery.formats PINNED PASS",
      "ROW t11-renamed-file-row/discovery.determinism PINNED PASS",
      "sidecar-fixture-rows: 48 PASS, 0 FAIL",
      "cue-batch-fixture-rows: 220516 PASS, 0 FAIL",
      "cue-output-tests: 220638 PASS, 0 FAIL"
    ],
    "receipt_sha256": "115f1df9d6bf86d8994794b9ea1a770fa4f39f36e379cc530333cb5eda006099"
  }
}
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






[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=actual_run_log
[product source removed 2026-12-25: 2317 lines of product code; BLOCK 2536(a)]
```
