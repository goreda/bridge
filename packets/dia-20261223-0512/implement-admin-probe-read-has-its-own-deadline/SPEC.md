# implement-admin-probe-read-has-its-own-deadline

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196).

Base: middots 4bbfd36dd711

Integrator: the middots seat. Target tree: goreda/middots main.

**What is being changed.** The admin probe's fetch at `app.js:1358` passes the signal its caller supplied and has no
deadline of its own, so a stalled peer leaves the probe waiting as long as that caller does not abort. This card gives
that read a scoped deadline of its own, and the caller's own abort still wins: the deadline is an upper bound, not a
replacement for the caller's signal.

The reads at `app.js:1409` and `:2491` are out of scope here, and this base is why: at 4bbfd36d none of the three reads
is inside `withScopedReadDeadline`. Those two get their own deadline from the 0345 card, which has not landed and whose
patch sits behind the retention decision. This card therefore makes no claim about them and its acceptance does not
depend on 0345 landing first or after.

## The question this card answers

does the admin probe read at `app.js:1358` end on its own after a bounded wait the way the reads at `:1409` and
`:2491` do, while an abort from its caller still ends it sooner?

## Acceptance, written one by one

1. the fetch at `app.js:1358` acquires a scoped deadline of its own - it ends after a bounded wait on a stalled peer
   even when its caller never aborts;
2. the caller's abort still wins: when the caller aborts, the read ends then, not at the bound;
3. a test that is red without the wrap and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=scopeddeadline site=app.js:1358` line, and
one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

The other two reads (`:1409`, `:2491`), the mail and admin surfaces and the storage layer are not exercised: this card
is about the one read, and the other two belong to the 0345 card.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `app.js` in the lab's own clone: the probe fetch at line 1358 wrapped in `withScopedReadDeadline` with the
caller's signal still composed in. Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, and behaviour beyond the question above.

## What the packet carries

`files/witness-main.swift`, `files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`,
`files/mutate.py`, `files/pins.tsv`, `files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`.
`bash run.sh` measures the shape capture green and each arm red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab returns the patch with a test that is red without the wrap and green with it, and `ALL_CHECKS_PASS n=5`; the change carries one LEDGER row recording the behaviour.
