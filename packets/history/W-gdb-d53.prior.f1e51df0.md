# W-gdb-d53: 195b-53 follow-on: byte-owning backend behind the lease release hook

Row 195b-53 landed lease BOOKKEEPING: FrameLeaseStore calls one release hook on every release path, but nothing owns the bytes behind that hook. Write `RetainedPixelOwner`, a portable owner that holds the retained frame bytes by handle, frees them exactly once when the store's hook fires, and ledgers double and unknown releases. It must not read pixels on the render thread and must not touch the store lock. The decoder producer wiring and native/Metal pixels stay open.

Not in scope: native pixel retention, producer wiring in FFmpegSoftwareDecoder, GPU readback, any change to FrameLeaseStore or DecodedFrameTap source. Excerpts are verbatim lines from the pinned product sha; the first comment line of each block is a label added by the packet writer and is not part of the excerpt hash. Fixture blocks are new text proposed by this packet.

```packet-json
[product source removed 2026-12-25: 119 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_refusal

```swift id=ex_refusal
[product source removed 2026-12-25: 31 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_store_init

```swift id=ex_store_init
// Sources/GorAVPlaybackCore/FrameLeaseStore.swift lines 136-150 @ 8eaffc75b331a9d65ddce404266738a9d42043ed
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
// Sources/GorAVPlaybackCore/DecodedFrameTap.swift lines 73-78 @ 8eaffc75b331a9d65ddce404266738a9d42043ed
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
// Package.swift lines 14-14 @ 91a8b69abe9ce61e31188e3d426477a3f8528ede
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

```text id=actual_run_log
[product source removed 2026-12-25: 2238 lines of product code; BLOCK 2536(a)]
```
