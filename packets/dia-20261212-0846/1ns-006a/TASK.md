card=6  base=b08fc886  lines=83  sites=1  files=1  tree=6b4f6441  revision=r3a  gates=linux_full

# Card 6 a (LeaseTable.acquire): three refusals named, rollback unchanged

Only the `LeaseTable` half of card 6. The `PacketFeedMachine` half is blocked on a card gap, reported separately:
its `FeedAdmission` is specified to carry the existing `FeedError`, and `FeedError` has three cases
(`budgetExhausted`, `fedAfterEOF`, `closed`) for the five causes the card's acceptance names - a negative byte
count has no case to carry it. Cutting that half means either changing an existing public enum (more than the
card asks) or leaving one cause unnamed (less than the card asks); the architect decides.

## Base, verified

`Sources/GorAVNativeProbeKit/LeaseTable.swift`, 83 lines, blob `b08fc886b7032ef96075b29868e545e37e126345`.

## The delta

```
hunks=2 added=28 removed=0  patched_sha256 e78ebc87...  lines=111
```

- `LeaseRefusal: Error, Sendable, Equatable` with `negativeBytes(Int)`, `duplicateHandle(UInt64)`,
  `byteOverflow(outstanding:added:)`, and `retryable == false` for all three: none of them improves by asking
  again.
- `LeaseOutcome` with `leased(Entry)` / `refused(LeaseRefusal)`.
- `acquireOutcome(handle:bytes:owner:)` names the cause; the overflow path still rolls the entry back before it
  returns, and reports the totals it measured.
- `acquire` keeps its signature and derives its `Bool` from the outcome.

## Measured here (Gate: this box, Swift 6.2.1)

- `swiftc -typecheck` over `GorAVNativeProbeKit` with the patched file: **0 errors**.
- `files/LEASE-tests.swift`: **ALL_CHECKS_PASS n=7** - the three refusals with their values, the rollback
  (`release` on the refused handle answers false and the outstanding total is unchanged), a successful lease with
  the high-water mark, the boolean wrapper in both directions, and the retryable table.
