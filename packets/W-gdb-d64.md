# W-gdb-d64: 195b-64 follow-on: transport snapshot witness across a coordinated seek (rev 2)
> rev 2026-11-16-r4: pin rolled a34e2cd -> bb49fc6 (VT zero-copy/product merges moved FFmpegSoftwareDecoder.swift); the stale excerpts were re-located to identical content at new line ranges and their hashes recomputed; every other excerpt re-verified byte-identical at bb49fc6.

> rev 2026-11-16-r2: excerpt ranges/hashes rebound to pin 8786bfe3 (Team A log-verify fixes: 040 whole-file 1-137, d59 ex_store 119-155, d64 ex_test_tail 115-134, G0761 hash map added, stale header shas replaced). Supersedes the 2026-11-16 minting only after a fresh gate-flow run_proof binds to these bytes
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


Rev 2 after the ops semantic gate. active-transport-tests H1..H16 never seek. Rev 2 drives the coordinated seek (SeekRequest, tryBegin, execute, completion), which advances the revision only on nativeReady (GorAVSeekContract.swift), so the revision fence is witnessed non-vacuously: H17 requires nativeReady, H18 requires the new revision to equal expected.advanced() and the receipt's nextRevision, H19 requires the pre-seek revision to be refused stale. H21 no longer fails when the byte counter is unknown before the seek (the contract allows nil); when it is known, it must stay known and not decrease. A 20 s watchdog bounds a seek that never completes. If a check fails, fix ActiveTransportSnapshot.capture or the binding fence in FFmpegSoftwareDecoder.activeTransportSnapshot and return it with the patch.

Not in scope: cache percentage, seconds buffered, paused-for-cache or stall inference (the contract forbids them), HUD/native display, HTTPS provider, the legacy seek(toSeconds:) path. Excerpts are verbatim lines from the pinned product sha; the first comment line of each block is a label added by the packet writer and is not part of the excerpt hash. Fixture blocks are new text proposed by this packet.

```packet-json
[product source removed 2026-12-25: 96 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_test_setup

```swift id=ex_test_setup
// Sources/active-transport-tests/main.swift lines 75-78 @ bb49fc662158f07782baab1c8e8acc940dd07068
let decoder = FFmpegSoftwareDecoder()
try decoder.pinLocalRoots([root])
decoder.remoteOpenOptions = SourceOpenOptions(openDeadlineSeconds: 5)
let sid = SessionID(uncheckedEpoch: 9601)
```

## Excerpt ex_test_tail

```swift id=ex_test_tail
[product source removed 2026-12-25: 21 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_snapshot_api

```swift id=ex_snapshot_api
// Sources/GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift lines 92-104 @ bb49fc662158f07782baab1c8e8acc940dd07068
    public func activeTransportSnapshot(source: SourceToken, session: SeekSessionID,
                                        revision: SeekRevision) -> Result<ActiveTransportSnapshot, ActiveTransportRefusal> {
        l3OnQueue {
            // EOF ends decoding but the retained AVIO remains observable until close.
            guard currentSid != nil, let fmt,
                  let binding = seekState.currentBinding() else { return .failure(.notOpen) }
            guard currentSid == session.rawValue, binding.token == source,
                  binding.session == session, binding.revision == revision else { return .failure(.staleBinding) }
            return .success(ActiveTransportSnapshot.capture(fmt.pointee.pb.map { UnsafePointer($0) },
                source: source, session: session, revision: revision))
        }
    }
    private var fmt: UnsafeMutablePointer<AVFormatContext>?
```

## Excerpt ex_trybegin

```swift id=ex_trybegin
// Sources/GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift lines 309-314 @ bb49fc662158f07782baab1c8e8acc940dd07068
    public func tryBegin(_ request: SeekRequest) throws -> any SeekTransaction {
        try seekState.tryBegin(request) { [self] record in
            nativeQueue.async { [self] in performSeek(record) }
        }
    }
    private func performSeek(_ record: ProviderSeekReservation) {
```

## Excerpt ex_seek_request

```swift id=ex_seek_request
[product source removed 2026-12-25: 24 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_seek_transaction

```swift id=ex_seek_transaction
// Sources/GorAVNativeProbeKit/GorAVSeekContract.swift lines 534-546 @ bb49fc662158f07782baab1c8e8acc940dd07068
public protocol SeekTransaction: Sendable {
    var identity: SeekEventIdentity { get }
    var correlationID: SeekCorrelationID { get }
    var session: SeekSessionID { get }
    var request: SeekRequest { get }
    /// Provider-issued reserved revision (= expectedRevision.advanced() as validated at queue-turn).
    /// PINNED HANDSHAKE (finding 2): the provider validates expected and computes next; the core
    /// ADOPTS this issued value before execute and does not hold a separately reserved revision.
    var reservedRevision: SeekRevision { get }
    func execute() throws
    func completion() async -> SeekReceipt
    func requestCancellation()
}
```

## Excerpt ex_seek_outcome

```swift id=ex_seek_outcome
[product source removed 2026-12-25: 24 lines of product code; BLOCK 2536(a)]
```

## Excerpt ex_seek_admission

```swift id=ex_seek_admission
// Sources/GorAVNativeProbeKit/GorAVSeekContract.swift lines 723-732 @ bb49fc662158f07782baab1c8e8acc940dd07068
            guard request.expectedRevision == b.2 else { throw SeekRefusal.stale(expected: request.expectedRevision, actual: b.2) }
            guard request.correlationID.rawValue > lastCorrelation else { throw SeekRefusal.unsupported("replayed correlation") }
            guard capabilityValue.seekable, capabilityValue.originKnown,
                  request.target.rounding == .floorToKeyframe,
                  request.target.requestedFlags & ~Int32(1) == 0 else { throw SeekRefusal.unsupported("unsupported seek target or flags") }
            guard request.target.position.value >= 0 else { throw SeekTimeError.targetBeforeOrigin }
            let next = try b.2.advanced()
            let id = try mint.issue()
            let value = ProviderSeekReservation(identity: SeekEventIdentity(source: b.0, transactionID: id), request: request, revision: next)
            coordinated = true; lastCorrelation = request.correlationID.rawValue; active = value
```

## Excerpt ex_snapshot_type

```swift id=ex_snapshot_type
[product source removed 2026-12-25: 32 lines of product code; BLOCK 2536(a)]
```

## Fixture fx_transport_seek_tests

```swift id=fx_transport_seek_tests
[product source removed 2026-12-25: 43 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]
