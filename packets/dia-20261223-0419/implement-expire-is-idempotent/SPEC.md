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
cutoff. At this base the pts path has no window filter at all: `ptsTimes` and the `completed >= cutoff` filter are the 0320
patch's addition, not the base's, so this card says only that it leaves those lines alone. The change
makes the cut idempotent: the same `now` leaves the same samples, and a later `now` still drops what has aged out.

## Two conditions on the return

These are conditions, not requests. A return that misses either is answered as a draft.

1. The return carries the build log and the output of its own tests, run from its own tree. A return without
   them is a draft, not work that stands.
2. The return names the same base this card names - `gorav 7a353238743367701e7d84fc97eee1791b5d6ffe` - so a re-cut can be compared against it.

## The question this card answers

does calling `expire(now:)` twice with the same `now` leave the interval count unchanged, and does the patch leave the
pts lines exactly as it found them (at this base, unfiltered; on a tree carrying 0320, filtered)?

## Acceptance, written one by one

1. the rig runs the Swift target on the product side and the assertion `interval_count_after_repeat == before` holds
   on it (9 -> 9 on the architect's measurement);
2. the patch does not touch the pts lines: its hunks leave `ptsDeltas` and `ptsTimes` as they are, and the returned
   diff shows that. (The absolute completion-time filter is not in the base at 7a3532387 - the 0320 patch adds it - so
   this card claims that it does not touch those lines, not that it preserves a filter the base does not have.);
3. composition: on a tree that carries the 0320 patch (`ptsTimes` + cutoff), 0419 applies cleanly, and the order is
   0320 then 0419 - two patches on one file are verified in that order and not assumed;
4. the base file is not in the packet, and the patch touches `FrameCadence.swift` only.

Who owns which half: the rig's Swift run is the product side's (ours). 1ns owes the patch and its own isolated Linux
test; the rig clause is not theirs to satisfy, and a return without it is not a missing piece of their work.

A model run of the shipped source is not this acceptance: the architect measured the algorithm as a model, and the
card asks for the Swift target on the rig. A return that shows only a model run is not a return on this card.

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=none repeat=9->9 pts=untouched
compose=0320-then-0419` line, and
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
the window's own origin so a repeated `now` is a no-op. The patch touches neither `ptsDeltas` nor `ptsTimes`: at this base
there is no `ptsTimes` and no cutoff filter to preserve - the 0320 patch adds them - so the diff shows those lines
untouched rather than a filter kept. Nothing else in the file
changes.

## Out of scope

Whether the change is the right one for the product, and behaviour beyond the question above.

## What the packet carries

`files/witness-main.swift` (the test), `files/check.py` (measures a returned capture),
`files/fixtures/capture-shape.txt` (the record the witness prints on a green path), `files/arms.tsv` and
`files/mutate.py` (one arm per rule), `files/pins.tsv` (the base), `files/claim-fields.txt`,
`files/dependencies.txt`, `files/SECRET-SCAN.txt`. `bash run.sh` measures the shape capture green and each arm red
on its own check alone.

Landing note: 0320 has not landed. If 0419 lands while 0320 has not, the two patches travel together and in that
order, and the DISPATCH row says so.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the rig runs the Swift target with the returned patch and prints `ALL_CHECKS_PASS n=5` with `interval_count_after_repeat == before`; the change carries one LEDGER row recording the behaviour.
