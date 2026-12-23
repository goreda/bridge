# implement-expire-is-idempotent

Kind: change. This card is the claim and its lines, not the file: the base file travels to the lab over its own
private channel (rule 196), and the packet names the base commit and the base blob sha256 so the lab can check the
bytes it already has.

Base: gorav 7a353238743367701e7d84fc97eee1791b5d6ffe

The base file is `Sources/GorAVMetalPresenter/core/FrameCadence.swift` at that sha, blob sha256
`c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`. Those bytes are not in this packet.

Integrator: the gorav architect. Target tree: goreda/gorav main. A return goes into that queue the day it comes
back, and the DISPATCH row gains the landing sha when the change is in the tree.

**What is being changed.** `expire(now:)` cuts the interval samples by walking from `firstCompleted` (line 65) and
subtracting `windowSeconds`. `firstCompleted` is set once, at the first accepted present (line 44), and never
advances, so the walk is cumulative from a fixed origin. Applying the same `now` twice walks the same cumulative
distance twice: on the architect's measurement the interval count drops 9 -> 1 on the second call with the same
cutoff. The pts path is unaffected because it filters on an absolute completion time, not on the walk. The change
makes the cut idempotent: the same `now` leaves the same samples, and a later `now` still drops what has aged out.

## The question this card answers

does calling `expire(now:)` twice with the same `now` leave the interval count unchanged, and does the pts path
answer as it did?

## Acceptance, written one by one

1. the rig runs the Swift target and the assertion `interval_count_after_repeat == before` holds on it (9 -> 9 on
   the architect's measurement);
2. the pts behaviour does not change: `measuredCadence()` still filters on absolute completion time, and the
   capture records that;
3. the base file is not in the packet, and the patch touches `FrameCadence.swift` only.

A model run of the shipped source is not this acceptance: the architect measured the algorithm as a model, and the
card asks for the Swift target on the rig. A return that shows only a model run is not a return on this card.

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=none repeat=9->9 pts=absolute` line, and
one `CHECK name=<name> result=PASS` line per check. A line carries each field once, and a check name is a single
token because the checker reads the first whitespace-delimited token as the name. The count is the contract.

## What this card does not test, and says so

The GPU path, the renderer and the gate ratios themselves are not exercised: this card is about one function's
idempotency. A capture that also drove a renderer would be measuring a different card.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key,
connection string or user datum is present. No product source is carried here (rule 196). The line and its result are
in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVMetalPresenter/core/FrameCadence.swift` in the lab's own clone: the interval cut walks from
the window's own origin so a repeated `now` is a no-op, with the pts filter untouched. Nothing else in the file
changes.

## Out of scope

Whether the change is the right one for the product, and behaviour beyond the question above.

## What the packet carries

`files/witness-main.swift` (the test), `files/check.py` (measures a returned capture),
`files/fixtures/capture-shape.txt` (the record the witness prints on a green path), `files/arms.tsv` and
`files/mutate.py` (one arm per rule), `files/pins.tsv` (the base), `files/claim-fields.txt`,
`files/dependencies.txt`, `files/SECRET-SCAN.txt`. `bash run.sh` measures the shape capture green and each arm red
on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the rig runs the Swift target with the returned patch and prints `ALL_CHECKS_PASS n=5` with `interval_count_after_repeat == before`; the change carries one LEDGER row recording the behaviour.
