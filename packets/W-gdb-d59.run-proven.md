# W-gdb-d59: 195b-59 follow-on: lifecycle marking on the shared DecoderInventoryStore
> rev 2026-11-16-r2: excerpt ranges/hashes rebound to pin 8786bfe3 (Team A log-verify fixes: 040 whole-file 1-137, d59 ex_store 119-155, d64 ex_test_tail 115-134, G0761 hash map added, stale header shas replaced). Supersedes the 2026-11-16 minting only after a fresh gate-flow run_proof binds to these bytes
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


DecoderInventory (the value type) has `mark(_:_:)` and the lifecycle states open/draining/failed/closed, but the shared DecoderInventoryStore that the video and audio adapters actually use exposes only register, deregister, invalidateSession, snapshot and activeSnapshots. So failed and draining are unreachable in production. Add `DecoderInventoryStore.mark(_:_:) -> Bool` with the rules in the interface block, and the test additions in the fixture block. Adapter call-site wiring (video open failure, audio failure paths) is a separate integrator step and is not part of this packet.

Not in scope: adapter wiring, hardware registration, container track inventory, any change to the DecoderInventory value type. Excerpts are verbatim lines from the pinned product sha; the first comment line of each block is a label added by the packet writer and is not part of the excerpt hash. Fixture blocks are new text proposed by this packet.

```packet-json
[product source removed 2026-12-25: 103 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_lifecycle

```swift id=ex_lifecycle
// Sources/GorAVPlaybackCore/DecoderInventory.swift lines 25-27 @ a34e2cd96b6825932a196424a17cc62962e910a7
public enum DecoderLifecycle: String, Equatable, Sendable {
    case open, draining, failed, closed
}
```

## Excerpt ex_inventory_mark

```swift id=ex_inventory_mark
// Sources/GorAVPlaybackCore/DecoderInventory.swift lines 85-87 @ a34e2cd96b6825932a196424a17cc62962e910a7
    public mutating func mark(_ id: DecoderIdentity, _ lifecycle: DecoderLifecycle) {
        if entries[id] != nil { entries[id]!.lifecycle = lifecycle }
    }
```

## Excerpt ex_store

```swift id=ex_store
[product source removed 2026-12-25: 38 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_test_head

```swift id=ex_test_head
// Sources/decoder-inventory-tests/main.swift lines 1-16 @ a34e2cd96b6825932a196424a17cc62962e910a7
import Foundation
import GorAVPlaybackCore

// Witness for row 195b-55: register/deregister, typed snapshots, duplicate
// refusal with receipt, lifecycle marking, session invalidation fencing,
// ordering by registration sequence.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }

var inv = DecoderInventory()
let v7 = DecoderIdentity(session: 7, handle: 1)
let a7 = DecoderIdentity(session: 7, handle: 2)
let v8 = DecoderIdentity(session: 8, handle: 1)

// T1: register + snapshot
```

## Fixture fx_decoder_inventory_additions

```swift id=fx_decoder_inventory_additions
[product source removed 2026-12-25: 22 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=fx_mark_patch
[product source removed 2026-12-25: 153 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2224 lines of product code; BLOCK 2536(a)]
```
