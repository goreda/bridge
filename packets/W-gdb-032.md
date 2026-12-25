# W-gdb-032 decoder-lifetime fault vector pack
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-032

```packet-json
[product source removed 2026-12-25: 32 lines of product code; BLOCK 2536(a)]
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
