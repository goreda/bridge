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
    "expected": "exit 0; final line 'cue-output-tests: N PASS, 0 FAIL' with the exact N attested in the receipt (the exact-count marker fails the proof if any pack row silently skips). Scope of the pack rows, per the product runner's own SEAM note: script rows replay against the REAL SubtitleCueConsumer (active sets, generation fencing, stale disappears, reset clears); producer-side event lists are validated for shape/ordering/identity stability only - full producer replay needs the SubtitleController population seam (INTEGRATION.md seam 2), NOT pinned here and NOT claimed. Payload-text comparison uses Swift String equality (canonical equivalence), not byte-exact Unicode. Rows missing expectConsume expect false (fixture-authoring hazard, acknowledged). No pack-mutation negative-control leg exists in the product runner at this pin; the D1-D17 hand checks include the negative legs.",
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
    "ran_at": "2026-11-15T23:02:19.866269+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": " PASS, 0 FAIL",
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
    "log_sha256": "f2461b61dbf86a880f33ae4e8c212081bb62d70b880af58723e5b7e971e47263",
    "last_5_lines": [
      "ROW t11-renamed-file-row/discovery.formats PINNED PASS",
      "ROW t11-renamed-file-row/discovery.determinism PINNED PASS",
      "sidecar-fixture-rows: 48 PASS, 0 FAIL",
      "cue-batch-fixture-rows: 220516 PASS, 0 FAIL",
      "cue-output-tests: 220638 PASS, 0 FAIL"
    ],
    "receipt_sha256": "5e29132047fa007d2695fcda48f11f8166fb5237ec070465e32a0a70e3b3cadf"
  }
}
```

## problem (what fails for the user)
subtitle cue output (rows 195b-56/60: sidecar discovery/load/select -> cue/clear batches) is covered by 74 Linux checks, but the batch-boundary fixtures are hand-built inside the suite; there is no independent deterministic fixture pack a second implementation or a reviewer can replay - batch boundary bugs (overlap, clear ordering, unicode) ship as wrong or flickering subtitles.

## reproducer
- repo: goreda/gorav @ 91a359f7b38cc0e6c4974661d85f389ef6041b1f (branch main).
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

```text id=fixtures2
fixture pack inventory at 91a359f7 (sha256; pack too large to inline - 16 MB JSON - so the receipt attests these hashes; generator + checker included):
9ba77d88783eeb827c3c6186f6768ab2bafa21d59652d53cb2dfcdea7d5e094b  expected/c01-boundary-overlap.json
04d5bc7e19a97be2449b935f0014944c574dd31b27c3cd981ec3b51d2eb93079  expected/c02-explicit-clears.json
337f2c496e43b882cc4f86315b6c7102a7ff956f95fbda939d91651de1e8a757  expected/c03-out-of-order-cues.json
bb9606195e23a9ff6ca2509c1790b11a41ac0cf757ceb58a06396c2a76fc1b47  expected/c04-zero-duration.json
433d40efbecb837e902f37bf1293d3226514d9e6ef3e3c5a61d009093191deff  expected/c05-unicode.json
71943a7777a41fa3a410f04370f10781a92f2357349fa0d7da03d847efa1e154  expected/c06-non-finite-clock.json
69ed19938f4e2643cc7052ba2a65f32fa362172f3e11eabf086fba4c03b6a471  expected/c07-ordering-10000.json
fd74b5a245456c4b59473d670c3490c229da9928f06b18002354daf6879dcbb5  expected/c08-stale-disappear.json
5b0af3ef02369ed696542dd5f2e552211f0b3962af528aecb86dd6e891449f77  expected/c09-generation-fencing.json
51ac415410ce1be315715c5ca6c53b46d3d488dedbab3e6ff4703b3ea7bf8434  generate.py
a45f05ab789ff81b35e9240ece5770477a54ac6e13a8656c16ef53565ff3fc2e  check.py
f209a33f793c3f181b61537cb442bd9192f8926aa75d6c143063f7c0b5da0d3a  README.md
875ca56e4a30b24c692010ee8e728789bb0990c4a0c7c04b2ce154073908258f  ./README.md
15d01dc41baefd48e8a35d5ea165ced8f76bc1b4d98d140464779893b4253768  ./TEST-OUTPUT.txt
997bf08f21472b16412724d474d6c99e681e5728da46ef500597b3c8ff72be37  ./check.py
97be437afc3ea78cc0ca36165469830c8e67ba86a0c50f2d74219bfd7cb1d697  ./expected/t01-packet-canonical.json
ccc048f035e5aab938695bacfd39d65164b74560fc6ae3a326c7aac299791e9c  ./expected/t02-exact-formats.json
d7a3f1544e1cac7d5504697689f239ba6ce3a8bd99fee9842969ba99697f7454  ./expected/t03-tagged-only.json
659a573a43610d539ca37e07debb042abcff0e1229c297bcbb58c2f9c9613276  ./expected/t04-unknown-extensions.json
cf4fdb843f17b039ed785cabfd2d479a2c07ab3098872df13b00c16860e6bc81  ./expected/t05-no-sidecars.json
5122a49faaa70e37405062d0a1c07abfe58a2a9dfbe3a483c2c279fb9cffe03e  ./expected/t06-directory-order.json
1196a3fb97a0da7200622438d15453931e446dee44cf5ed00a498f1fc02d19b6  ./expected/t07-case-variants.json
1f218041c64d2dc769fb5e37186c3c40275f65b18baf5b8e88b7bfe6c6724146  ./expected/t08-language-priority.json
c5bf022fea0c33c47c95c32b646dd58455240be8e7f998f56d8f1785ef8031a1  ./expected/t09-stale-fencing.json
81c703332d95270720a33ea5729212eb88b35948b87c306efb202964a370fea9  ./expected/t10-replace-source.json
ef2fe9746f79f1ef27563b752733da4933cb58f8bf4cf0730a6bce710d3802af  ./expected/t11-renamed-file-row.json
1ab6318c40d0e955b497650a7d2fe592feb6e409d76d65dbb9a130b3895d4095  ./generate.py

```

```text id=actual_run_log
[product source removed 2026-12-25: 2317 lines of product code; BLOCK 2536(a)]
```
