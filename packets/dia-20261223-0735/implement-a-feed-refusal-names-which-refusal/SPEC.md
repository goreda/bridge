# implement-a-feed-refusal-names-which-refusal

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196). Return: one patch to `Sources/GorAVNativeProbeKit/PacketFeedMachine.swift` and one LEDGER row.

Base: gorav 97dd3dfdb4

Integrator: the 1ns seat. Target tree: goreda/gorav main. The base is post-0557: this is the module as it stands after
tonight's LeaseTable change, read from the module archive taken at that commit, and `PacketFeedMachine.swift` is 117 lines,
5366 bytes, sha256 8537f0f8e7bc77aa.

**What is being changed.** `PacketFeedMachine.feed(bytes:)` at `Sources/GorAVNativeProbeKit/PacketFeedMachine.swift:50`
answers a `Bool`, and five different facts leave it as the same `false`: the feed already has its EOF queued at `:53`, the
state is not feeding or saturated at `:54`, the caller passed a negative size at `:56`, the byte sum overflowed at `:58`,
and the budget is full at `:59`-`:61`. A caller that reads `false` cannot tell "saturated, suspend and retry" from "closed,
stop for good" from "your size was negative, that is a bug", and the class already declares a `FeedError` enum at `:11`
with `budgetExhausted`, `fedAfterEOF` and `closed` that nothing in the module ever raises.

## The question this card answers

when the feed refuses a packet, does the answer say which of the five refusals it was, while the public `Bool` entry point
keeps its signature and its answers?

## Acceptance, written one by one

1. a module-internal outcome distinguishes the five refusals above - budget full, EOF already queued, a state that
   accepts nothing, a negative size, a byte-sum overflow - and is reachable from the same entry point, which keeps
   answering `Bool` (the shape 0557 established for this module: the typed result is module-internal, the public answer
   does not change);
2. the public surface does not change: `feed`, `feedEOF`, `consume`, `consumeEOF`, `currentState`, `pendingPackets`,
   `reset` and `close` keep their signatures and their answers, and the declared `FeedError` enum is left as it is;
3. the saturated state is still set by the two refusals that set it today, so a caller reading `currentState` sees what it
   sees now;
4. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=feedoutcome site=PacketFeedMachine.swift:50`
line, and one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

The budget arithmetic beyond the refusals, the EOF transition, the reset path and the adapter that calls the feed are not
exercised: this card is about the five answers `feed` gives when it refuses.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVNativeProbeKit/PacketFeedMachine.swift` in the lab's own clone: a module-internal outcome that
names the five refusals of `feed(bytes:)`, with the public surface and the saturated-state behaviour unchanged. Nothing
else in the file changes.

## Out of scope

Whether the change is the right one for the product, the `FeedError` enum's own fate, and behaviour beyond the question
above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
