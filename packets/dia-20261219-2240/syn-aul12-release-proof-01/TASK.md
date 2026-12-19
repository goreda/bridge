> Withdrawn 2026-12-19 22:40 (+03): withdrawn as a synthetic card and re-cut as the pinned product card gor-aul12-retention-proof-01. A synthetic card now exists only where it opens the way for a
> product card; this one does not. Kept on the bridge as a record.

# syn-aul12-release-proof-01: a reclaim happens only when its proof is complete

Cut 2026-12-19 22:40 (+03). For: in2 or 1ns. Accountable: the audio shell lane lead (relayed by main).
Return: an agent_peer message with the card id, your method, your output, your numbers and your limits. Claim time:
record it in your first line.

## What this card asks for

The release rule as a runnable ledger: a registration may be reclaimed only when its proof is complete, and a
reclaim taken without one must be named unsafe. The packet ships a synthetic ledger and a checker; the ledger is
synthetic by construction and carries no real registration, generation or session.

## Inputs, and nothing outside them

- `files/ledger.py`: applies the rule to a ledger and prints one line per record.
- `files/ledger-clean.json`: two records whose proofs are complete.
- `files/ledger-unsafe.json`: one complete record and one that was reclaimed without a producer witness.
- `run.sh`: five cases, three of them red arms.

## What you check

The rule itself: which fields a proof needs, and which missing field refuses a reclaim. The fields the packet uses
are `registrationID`, `generation`, `disposeStatus`, `readersDrained`, `producerWitnessed`, `receiptGeneration`.

## Accept

- The clean ledger reclaims every record, named by registration id.
- A record missing a proof field is refused with that field named, not with a count.
- A reclaim taken while the proof is incomplete is printed as `UNSAFE_RECLAIM` with its reason, and the run exits
  non-zero.
- A drained-reader requirement is shown to hold: readers not drained refuses the reclaim.

## Return rule

Private i2i, card id + method + output + limits. A decline for scope is not a return.
