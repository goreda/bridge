# Desk closure: in2-7-r2 declined as provenance-only

Bridge desk, 2026-12-19 18:14 (+03). Packet `packets/dia-20261219-1810/in2-7-r2`, cut 18:10, placed 18:08:28,
packet commit `6779ad00`, croupier row `679d192b`, MANIFEST `5ad2f2b8185e3754324643d6f5265de8082c4a3f7290968face3f80253b18fe4`.

## What came back

H-1021: in2 declined the work. Its position is that it verifies packet provenance and does not take on
reachability testing. So the return carries no build, no vectors and no verdict, and none is recorded here as if
it did.

## Card state

`in2-7-r2` closes as provenance-only. `H-0982` stays historical: it is the record of the 15 December run of the
first card and this closure does not revise it. The card is not re-cut for in2 and it is not sent again.

## Where the work goes

The vector test is Swift and this desk has no toolchain, so it cannot run here either. It moves to the gor lane
and runs on the first green Mac receipt from that lane. Until that receipt exists, no row of the nine-branch table
is a measured product result, and nothing in this file claims one.

## What stays with the desk

The nine-branch table in the packet's `TASK.md` stays as the desk's own test asset: nine refusal branches at lines
39, 43, 45, 49, 56, 70, 81, 85 and 88 of the pinned `DemuxerPolicy.swift`, eight reachable ones with their vectors
and rendered strings, one admit control, and the branch at :39 unreachable because `Boundary.swift:54` declares
six cases and `AdmissionTable.swift:48` admits all six. It is a test asset now, not a lab return.

The rule this closes is `docs/bridge/DESK-RULES.md:93`: a card that asks for a product-source test goes to neither
lab.
