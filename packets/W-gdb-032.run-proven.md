# W-gdb-032 decoder-lifetime fault vector pack
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-032

```packet-json
{
  "packet_id": "W-gdb-032",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "8786bfe3e5482a891dda15248b107e50fab52463",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/DecoderInventory.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "register(_:kind:codec:sourceID:revisionAtOpen:) -> RegisterOutcome; deregister(_:) -> Bool; mark(_:_:); invalidateSession(_:); snapshot(_:) -> DecoderSnapshot?; activeSnapshots(session:) -> [DecoderSnapshot]",
    "types": "RegisterOutcome { registered, refusedInvalidatedSession, refusedIdentityExhausted, duplicateRefused }; DecoderLifecycle { open, draining, failed, closed }; DecoderIdentity { session: UInt64, handle: UInt64 }",
    "ownership_lifetime": "inventory owns entries; session invalidation fences wholesale",
    "caller": "decoder fault vector runner",
    "callee": "DecoderInventory register/mark/deregister/invalidateSession/snapshot/activeSnapshots (pinned below)"
  },
  "test": {
    "command": "swift run decoder-fault-vector-tests && swift run decoder-lifetime-tests && swift run decoder-inventory-tests",
    "expected": "exit 0 for all three suites. 'decoder-fault-vector-tests: 5 PASS, 0 FAIL (1 seeded negative caught)' - rows F1-F5 replay declarative fault vectors (register verdicts incl. duplicateRefused and refusedInvalidatedSession, nil snapshot after deregister/invalidate, phantom double-deregister no-op with exact deregistrations count, phantom never-registered snapshot nil) against the REAL DecoderInventory, and the flipped F6 row must be caught and printed, never counted green. 'ALL DECODER LIFETIME CHECKS PASS (software registry only)' and 'decoder-inventory-tests: N PASS, 0 FAIL' stay green (pre-existing suites, bytes attested inline). The vector target (rf2) and Package.swift wiring (rf3) are packet-authored; locally compiled and run green on Linux Swift 5.10.1. decoder-lifetime-tests needs FFmpeg - lane runs the full command at pin.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "kits/decoder-fault-vectors/"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/decoder-lifetime-tests/main.swift",
        "block": "rf0"
      },
      {
        "path": "Sources/decoder-inventory-tests/main.swift",
        "block": "rf1"
      },
      {
        "path": "Sources/decoder-fault-vector-tests/main.swift",
        "block": "rf2"
      },
      {
        "path": "Package.swift",
        "block": "rf3"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "8786bfe3e5482a891dda15248b107e50fab52463",
    "command": "swift run decoder-fault-vector-tests && swift run decoder-lifetime-tests && swift run decoder-inventory-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T23:31:29.086092+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "0 FAIL",
    "inline_files": [
      {
        "path": "Sources/decoder-lifetime-tests/main.swift",
        "block": "rf0",
        "sha256": "177459ff39b95e25364144b08b4f01f8c2a7ed3b4a28caebea89f474c79372a2"
      },
      {
        "path": "Sources/decoder-inventory-tests/main.swift",
        "block": "rf1",
        "sha256": "c9f5b66a6236568c56f27c64675713e72dcd4ec3470e4ee31584ad22d76dcb37"
      },
      {
        "path": "Sources/decoder-fault-vector-tests/main.swift",
        "block": "rf2",
        "sha256": "87d1cc7c622c5982889e54547940396d39f99114075f4501b0f8b148be6ffbee"
      },
      {
        "path": "Package.swift",
        "block": "rf3",
        "sha256": "9edafc715530b539fa5f28eb986be94c1738e7d56ab3a142f38e601ea242ace2"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "47a743b3b7f26be0a4157d3b09dd16796626bd7eb0545be2d3abd75ff7d7219f",
    "last_5_lines": [
      "[5/8] Wrapping AST for decoder-inventory-tests for debugging",
      "[6/8] Write Objects.LinkFileList",
      "[7/8] Linking decoder-inventory-tests",
      "Build of product 'decoder-inventory-tests' complete! (1.22s)",
      "decoder-inventory-tests: 27 PASS, 0 FAIL"
    ],
    "receipt_sha256": "8b76ba4ad01dc0a9bfaa07e5c2798683ed350786bb482ecfd070e22d797028c9"
  }
}
```

## problem (what fails for the user)
decoder registration/lifetime is tracked by DecoderInventory; abort-mid-open, double-close or registration-after-abort regressions ship as leaked decoders or phantom inventory entries.

## reproducer
- repo: goreda/gorav @ 8786bfe3e5482a891dda15248b107e50fab52463 (branch main).
- real source: Sources/GorAVPlaybackCore/DecoderInventory.swift (sha256 f502dcdf; first 60 lines below); decoder-lifetime-tests (9 checks) + decoder-inventory-tests (27 checks) on Linux per the harness map.
- real test command: swift run decoder-lifetime-tests + swift run decoder-inventory-tests stay green.

## expected behaviour
fault vectors: open/fail/close/reopen sequences, abort mid-open, double-close typed no-op, registration after abort forbidden, generation counters across reopen; expected registry/lifetime state tables per sequence.

## exact call site and interface
DecoderInventory's registration/lifetime vocabulary (pinned excerpt); vectors + checker are the deliverable.

## pinned ABI decisions (integrator, 2026-11-15; register/close/invalidate ABI)
DecoderInventory (excerpt-level, same pin):
- register(_ id: DecoderIdentity, kind: DecoderKind, codec: String, sourceID: String? = nil, revisionAtOpen: UInt64 = 1) -> RegisterOutcome { registered, refusedInvalidatedSession, refusedIdentityExhausted, duplicateRefused } - a duplicate keeps the existing entry and receipts duplicateRegistrations += 1
- mark(_ id:, _ lifecycle:) with DecoderLifecycle { open, draining, failed, closed }
- deregister(_ id:) -> Bool - false = unknown identity, typed; deregistrations counter
- invalidateSession(_ session: UInt64) - fences a whole session (seek-restart/reset): all its entries drop and later registrations for it are refusedInvalidatedSession
- snapshot(_ id:) -> DecoderSnapshot? - nil for unknown/deregistered/session-invalidated; closed/failed entries still returned until deregistered
- activeSnapshots(session:) - registration order, excludes .closed, [] for invalidated sessions
- DecoderIdentity { session: UInt64, handle: UInt64 }; DecoderSnapshot carries lifecycle + registrationSeq: UInt64 (monotonic from 1)
fault vectors assert exactly these outcomes: registration after invalidateSession = refusedInvalidatedSession; double-close = second deregister returns false; abort-mid-open leaves no entry.

## behaviour that must not change
the 9+27 existing checks stay green; synthetic decoder stub only - no real codec.

## acceptance test (from the product repo)
vectors replay green against the pinned inventory; a seeded phantom registration is caught.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/DecoderInventory.swift (sha256 f502dcdf, lines 1-60 of 155)
```swift id=source1
[product source removed 2026-12-25: 52 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"ops":[{"register":{"s":1,"h":1},"expect":"registered"},{"register":{"s":1,"h":1},"expect":"duplicateRefused"},{"invalidateSession":1},{"register":{"s":1,"h":2},"expect":"refusedInvalidatedSession"}],"expectCounters":{"duplicateRegistrations":1}}
```





```text id=rf0
[product source removed 2026-12-25: 77 lines of product code; BLOCK 2536(a)]
```

```text id=rf1
[product source removed 2026-12-25: 76 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=rf3
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2334 lines of product code; BLOCK 2536(a)]
```
