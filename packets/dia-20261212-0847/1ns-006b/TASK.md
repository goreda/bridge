card=6  base=994626d5  lines=117  sites=1  files=1  tree=6b4f6441  revision=r3b  gates=linux_full

# Card 6 b (PacketFeedMachine.feed): five conditions named, saturation still a drainable state

Second half of card 6; the `LeaseTable` half is card 6 a.

## Base, verified

`Sources/GorAVNativeProbeKit/PacketFeedMachine.swift`, 117 lines, blob `994626d5d4d55182009370cb493a7f8dd311d5f4`.

## The card's shape could not carry its own acceptance, and the consumer count settles it

The card specifies `FeedAdmission` carrying "the existing `FeedError`", and `FeedError` had three cases
(`budgetExhausted`, `fedAfterEOF`, `closed`) for the five causes its acceptance names. A negative byte count had
no case to carry it, and folding it into `budgetExhausted` would say a contract violation is drainable.

`FeedError` consumers, measured: `grep -rn 'FeedError' Sources/ Tests/` returns **one line, its own declaration**.
No switch, no caller, inside the module or out. So adding cases breaks nothing, and the card's "existing
`FeedError`" sentence is what needs correcting, not the shape.

```
FeedError            + negativeBytes(Int), + byteOverflow(queued:added:)
FeedAdmission        .admitted(queuedPackets:queuedBytes:) / .saturated(FeedError)
feedOutcome(bytes:)  names the five causes; saturation stays a state
feed(bytes:)         keeps its signature, derives Bool from the outcome
```

```
hunks=2 added=26 removed=6  patched_sha256 3d78f9c5...  lines=137
```

## Measured here (this box, Swift 6.2.1)

- `swiftc -typecheck` over `GorAVNativeProbeKit` with the patched file: **0 errors**.
- `files/FEED-tests.swift`: **ALL_CHECKS_PASS n=9** - the five causes with their values, saturation as a state
  (drain then feed again succeeds), the overflow reason never reading as `budgetExhausted`, the high-water marks
  and counters unchanged on the admitted path, the boolean wrapper in both directions, and the five refusals
  being five different answers.
