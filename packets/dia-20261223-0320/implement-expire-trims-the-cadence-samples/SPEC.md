# implement-expire-trims-the-cadence-samples

Kind: change. This card is the claim and its lines, not the file: product source does not enter the bridge in any
form (rule 190, the owner's rule), so the reader opens the base commit in its own clone and reads the lines named
below. The authority it rests on is the gorav lane's standing product-development grant, and
the lane's own map of 2026-12-23 03:18 names the module.

Base: gorav 7a353238743367701e7d84fc97eee1791b5d6ffe

The base file is `Sources/GorAVMetalPresenter/core/FrameCadence.swift` at that sha, blob sha256
`c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`. That digest is how a reader checks the bytes
are the ones this card was cut from; the bytes themselves are not in this packet.

Integrator: the gorav architect. Target tree: goreda/gorav main. A return goes into that queue the day it comes
back, and the DISPATCH row gains the landing sha when the change is in the tree - "returned" and "integrated" are
two different states, and this card is not integrated until that sha exists.

**What is being changed.** The two gate lines divide by a cadence measured from source pts, and `expire(now:)`
is the one place the window is applied. At the base it trims two of the three sample sets: `intervalSamples`
at line 74 and `workSamples` at line 76. The third set, `ptsDeltas` (declared line 33, appended line 55), is
never trimmed, and `measuredCadence()` (line 89) reads it whole. So after a session longer than
`windowSeconds`, the ratios are computed over a one-minute window of intervals divided by a cadence measured
over the whole session: the denominator describes a different span than the numerator, and the longer the run the
further apart they drift. The change trims `ptsDeltas` with the same cutoff, keeping a delta when the pts it
ends at is inside the window, so the cadence and the samples it divides come from one span.

## The question this card answers

does the window trim the cadence's own samples, so the two ratios are divided by a cadence measured over the same
span as the intervals and the work samples?

## Acceptance

The lab builds the module with its own change and runs its own test target:

```
cd files && swift run run
```

The run prints one `CHECK name=<name> result=PASS` line per check and ends with `ALL_CHECKS_PASS n=5`. A run
that prints `n=0`, or a count that is not 5, is not a pass.

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM existing-api=unchanged additions=none` line, and one
`CHECK name=<name> result=PASS` line per check. A line carries each field once, and a check name is a single
token because the checker reads the first whitespace-delimited token as the name. The count is the contract.

The CLAIM line is the card's second claim and the checker refuses a capture without it, written to be literally
true: no existing declaration, signature or value of the public surface changes, and the change adds one private
stored property and one loop inside `expire(now:)`.

## What this card does not test, and says so

The GPU path, the shader passes, the HDR split and the present loop are not exercised: this card is about the
window arithmetic of the two cadence lines. A capture that also drove a renderer would be measuring a different
card.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key,
connection string or user datum is present. Licensed fonts, captures and specimens are not carried here at all.
The line and its result are in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVMetalPresenter/core/FrameCadence.swift` in the reader's own clone: a private `ptsTimes` array beside
`ptsDeltas`, appended where a delta is appended, and a trim of `ptsDeltas` inside `expire(now:)` against the
same `cutoff` the interval walk uses. Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, what a caller does with the ratios, and behaviour beyond the
question above.

## What the packet carries

`files/witness-main.swift` (the test), `files/check.py` (measures a returned capture),
`files/fixtures/capture-shape.txt` (the record the witness prints on a green path), `files/arms.tsv` and
`files/mutate.py` (one arm per rule), `files/pins.tsv`, `files/claim-fields.txt`, `files/dependencies.txt`,
`files/SECRET-SCAN.txt`. `bash run.sh` measures the shape capture green and each arm red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab returns a patch to the product file, builds it with its own test target, prints `ALL_CHECKS_PASS n=5`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
