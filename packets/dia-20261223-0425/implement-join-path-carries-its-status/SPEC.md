# implement-join-path-carries-its-status

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196), and the packet names the base commit so the lab can check the bytes it already has.

Base: middots 9148d1f8deb3e85b0c8d4a7dd55007b285e8937b

Integrator: the middots seat. Target tree: goreda/middots main. A return goes into that queue the day it comes back,
and the DISPATCH row gains the landing sha when the change is in the tree.

**What is being changed.** The middots seat measured the app's join paths on 2026-12-23: two of them carry their own
state - `authMode` and a status plus message at `sync.js:288-295` and `sync.js:398` - and one does not. The join path
at `sync.js:511` returns without a status, so a caller cannot tell a failed join from a join that did not run. The change
gives that path the same state the two beside it already carry, and leaves those two as they are.

## The question this card answers

does the join path at `sync.js:511` carry its own status and message after a failed join, while the two paths at
`sync.js:288-295` and `sync.js:398` answer as they did?

## Acceptance, written one by one

1. the join path at `sync.js:511` carries a status and a message, in the shape the two paths beside it use;
2. the two paths at `sync.js:288-295` and `sync.js:398` are unchanged - the returned diff touches neither;
3. the lab's own test shows the state after a failed join, and the base file is not in the packet (rule 196).

Who owns which half: the lab returns the patch and its own test output. The product-side run is ours, and a return
without it is not a missing piece of the lab's work.

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=statusline site=sync.js:511` line, and one
`CHECK name=<name> result=PASS` line per check. A line carries each field once, and a check name is a single token.

## What this card does not test, and says so

The mail and admin surfaces, the browser's storage layer and the recovery store are not exercised: this card is about
one join path's answer. A capture that also drove them would be measuring a different card.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `sync.js` in the lab's own clone: the join path at line 511 returns the status and message the two paths
beside it return, and nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, and behaviour beyond the question above.

## What the packet carries

`files/witness-main.swift` (the test), `files/check.py` (measures a returned capture),
`files/fixtures/capture-shape.txt`, `files/arms.tsv` and `files/mutate.py` (one arm per rule), `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`. `bash run.sh` measures the shape capture
green and each arm red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab returns the patch with its own test output and `ALL_CHECKS_PASS n=5`; the change carries one LEDGER row recording the behaviour.
