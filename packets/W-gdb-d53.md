# W-gdb-d53: 195b-53 follow-on: byte-owning backend behind the lease release hook
> rev 2026-11-16-r4: pin rolled a34e2cd -> dbd96d4 (Package.swift grew; ex_pkg_target re-located 14-14 -> 16-16, byte-identical, hash unchanged); all excerpts re-verified byte-identical at dbd96d4.

> rev 2026-11-16-r2: excerpt ranges/hashes rebound to pin 8786bfe3 (Team A log-verify fixes: 040 whole-file 1-137, d59 ex_store 119-155, d64 ex_test_tail 115-134, G0761 hash map added, stale header shas replaced). Supersedes the 2026-11-16 minting only after a fresh gate-flow run_proof binds to these bytes
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


Row 195b-53 landed lease BOOKKEEPING: FrameLeaseStore calls one release hook on every release path, but nothing owns the bytes behind that hook. Write `RetainedPixelOwner`, a portable owner that holds the retained frame bytes by handle, frees them exactly once when the store's hook fires, and ledgers double and unknown releases. It must not read pixels on the render thread and must not touch the store lock. The decoder producer wiring and native/Metal pixels stay open.

Not in scope: native pixel retention, producer wiring in FFmpegSoftwareDecoder, GPU readback, any change to FrameLeaseStore or DecodedFrameTap source. Excerpts are verbatim lines from the pinned product sha; the first comment line of each block is a label added by the packet writer and is not part of the excerpt hash. Fixture blocks are new text proposed by this packet.

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_refusal

```swift id=ex_refusal
[product source removed 2026-12-25: 31 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_store_init

```swift id=ex_store_init
// Sources/GorAVPlaybackCore/FrameLeaseStore.swift lines 136-150 @ dbd96d4cf3309d4c31d2f2d96bfbf49f918047b2
    public init(session: UInt64, maxLeases: Int, maxBytes: Int,
                initialGeneration: UInt64 = 0,
                onRelease: @escaping (UInt64, UInt64) -> Void) {
        self.session = session
        self.maxLeases = max(1, maxLeases)
        self.maxBytes = max(1, maxBytes)
        self.generation = initialGeneration
        self.onRelease = onRelease
    }

    /// The only frame session this store serves (set at init).
    public var storeSession: UInt64 { session }
    public var outstandingCount: Int { lock.lock(); defer { lock.unlock() }; return leases.count }
    public var outstandingByteCount: Int { lock.lock(); defer { lock.unlock() }; return outstandingBytes }
    public var currentGeneration: UInt64 { lock.lock(); defer { lock.unlock() }; return generation }
```

## Excerpt ex_tap_attach

```swift id=ex_tap_attach
// Sources/GorAVPlaybackCore/DecodedFrameTap.swift lines 73-77 @ dbd96d4cf3309d4c31d2f2d96bfbf49f918047b2
    public mutating func attachLeaseStore(_ store: FrameLeaseStore, byteEstimate: @escaping @Sendable (NativeFrame) -> Int) {
        precondition(store.storeSession == session, "lease store session must match the tap session")
        self.leaseStore = store
        self.byteEstimate = byteEstimate
    }
```

## Excerpt ex_tap_offerleased

```swift id=ex_tap_offerleased
[product source removed 2026-12-25: 46 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_pkg_target

```swift id=ex_pkg_target
// Package.swift lines 16-16 @ dbd96d4cf3309d4c31d2f2d96bfbf49f918047b2
        .executableTarget(name: "frame-lease-tests", dependencies: ["GorAVPlaybackCore", "GorAVNativeProbeKit", "GorAVCore"], path: "Sources/frame-lease-tests"),
```

## Fixture fx_retained_owner_tests

```swift id=fx_retained_owner_tests
[product source removed 2026-12-25: 48 lines of product code; BLOCK 2536(a)]
```

## Fixture fx_package_additions

```swift id=fx_package_additions
// Package.swift additions (two lines, same style as frame-lease-tests):
// in products: .executable(name: "retained-owner-tests", targets: ["retained-owner-tests"])
// in targets:  .executableTarget(name: "retained-owner-tests", dependencies: ["GorAVPlaybackCore", "GorAVNativeProbeKit"], path: "Sources/retained-owner-tests"),
```

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```swift id=fx_owner_patch
[product source removed 2026-12-25: 50 lines of product code; BLOCK 2536(a)]
```
