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
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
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
    "command": "swift run decoder-lifetime-tests && swift run decoder-inventory-tests",
    "expected": "exit 0 for both; final lines end '0 FAIL' (9 + 27 existing checks stay green); vector rows replay green; a seeded phantom registration is caught",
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
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run decoder-lifetime-tests && swift run decoder-inventory-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:36:13.352982+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "0 FAIL",
    "inline_files": [
      {
        "path": "Sources/decoder-lifetime-tests/main.swift",
        "block": "rf0",
        "sha256": "5d91891d75a33456a96002b6e1649a02e3d0ea5e99cd4d8df3cd2355f3964330"
      },
      {
        "path": "Sources/decoder-inventory-tests/main.swift",
        "block": "rf1",
        "sha256": "439b78f99d153c35571cd5c8b53824b3eced23bd95199f35c6340d3f50bd6b75"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "efa8c38461365458b99ed490b6e55579907992a989d76df7886272ef6fdfaac6",
    "last_5_lines": [
      "[5/8] Wrapping AST for decoder-inventory-tests for debugging",
      "[6/8] Write Objects.LinkFileList",
      "[7/8] Linking decoder-inventory-tests",
      "Build of product 'decoder-inventory-tests' complete! (1.20s)",
      "decoder-inventory-tests: 27 PASS, 0 FAIL"
    ],
    "receipt_sha256": "83a3f910f2aea7d78ae1e20ad63b576d248bd7bd9f5d6127792bbe59299e716d"
  }
}
```

## problem (what fails for the user)
decoder registration/lifetime is tracked by DecoderInventory; abort-mid-open, double-close or registration-after-abort regressions ship as leaked decoders or phantom inventory entries.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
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

```text id=actual_run_log
[product source removed 2026-12-25: 2288 lines of product code; BLOCK 2536(a)]
```
