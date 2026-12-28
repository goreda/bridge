# implement-fetch-calls-carry-their-deadline

Kind: change. This card is the claim and its two lines, not the file: the product source is read in the reader's own
clone at the base below.

Base: middots 9148d1f8deb3e85b0c8d4a7dd55007b285e8937b

Integrator: the middots seat. Target tree: goreda/middots main. A return goes into that queue the day it comes
back, and the DISPATCH row gains the landing sha when the change is in the tree - "returned" and "integrated" are
two different states.

**What is being changed.** The seat measured the app's fetch calls on 2026-12-23 and found seven call sites, of
which two carry no deadline: `app.js:1389` (the counters request) and `app.js:2452` (the `/state` request). A
call with no `AbortSignal` has no local bound: if the peer stalls, the request waits until the platform gives up,
and the caller cannot cancel it when the view it belongs to goes away. The change gives both calls an
`AbortController` with its own timeout, so each call ends on its own after a bounded wait even when no view ever
tears down, and passes the `signal` so a departing view cancels the same controller.

## Two conditions on the return

These are conditions, not requests. A return that misses either is answered as a draft.

1. The return carries the build log and the output of its own tests, run from its own tree. A return without
   them is a draft, not work that stands.
2. The return names the same base this card names - `middots 9148d1f8deb3e85b0c8d4a7dd55007b285e8937b` - so a re-cut can be compared against it.

## The question this card answers

do the counters call at `app.js:1389` and the `/state` call at `app.js:2452` end on their own after a bounded wait,
does the caller cancel the same controller when the view goes away, and do the five call sites that already carry a
deadline keep theirs?

## The two halves of the acceptance, and why both

A signal alone is not a deadline. If the controller is only aborted by the view's teardown, a call made by a view
that stays open still waits for the peer forever, which is the defect this card is about. So the acceptance has two
halves and a return that shows one is not a return on this card:

1. each of the two calls ends on its own after a bounded wait, with the timeout armed at the call site;
2. a departing view aborts the same controller, so teardown cancels a call that is still waiting.

## Acceptance

The lab builds the app with its own change and runs its own test target:

```
cd files && swift run run
```

The run prints one `CHECK name=<name> result=PASS` line per check and ends with `ALL_CHECKS_PASS n=5`. A run that
prints `n=0`, or a count that is not 5, is not a pass. The lab's own suite is the behavioural half: a stalled peer
must not hold the two calls open, and the abort must be observable.

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=abortsignal` line, and one
`CHECK name=<name> result=PASS` line per check. A line carries each field once, and a check name is a single token
because the checker reads the first whitespace-delimited token as the name. The count is the contract.

The CLAIM line is the card's second claim and the checker refuses a capture without it, written to be literally
true: no exported function, route or response shape changes, and the addition is an abort signal at two call sites.

## What this card does not test, and says so

The five call sites that already carry a deadline, the service worker, and the mail and admin surfaces are not
exercised: this card is about the two calls that have no bound. A capture that also drove them would be measuring
a different card.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key,
connection string or user datum is present. No product source is carried here at all. The line and its result are
in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `app.js` in the reader's own clone: an `AbortController` per call at line 1389 and line 2452, a timeout
armed on each controller at the call site, the `signal` passed in the fetch options, and the abort wired to the
view's teardown. Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, the retry policy around the two calls, and behaviour beyond
the question above.

## What the packet carries

`files/witness-main.swift` (the test), `files/check.py` (measures a returned capture),
`files/fixtures/capture-shape.txt` (the record the witness prints on a green path), `files/arms.tsv` and
`files/mutate.py` (one arm per rule), `files/pins.tsv` (the base and its blob), `files/claim-fields.txt`,
`files/dependencies.txt`, `files/SECRET-SCAN.txt`. `bash run.sh` measures the shape capture green and each arm
red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab returns a patch to `app.js` with its own tests, prints `ALL_CHECKS_PASS n=5`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
