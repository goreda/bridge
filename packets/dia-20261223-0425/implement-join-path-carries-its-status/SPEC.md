# implement-join-path-carries-its-status

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196), and the packet names the base commit so the lab can check the bytes it already has.

Base: middots 9148d1f8deb3e85b0c8d4a7dd55007b285e8937b

Integrator: the middots seat. Target tree: goreda/middots main. A return goes into that queue the day it comes back,
and the DISPATCH row gains the landing sha when the change is in the tree.

**What is being changed.** The same capability failure answers two ways. In `join()`, `sync.js:398` returns
`{ok:false, error:..., status:(capability.status===undefined?0:capability.status)}` - it carries a status. In
`changeCode()`, `sync.js:511` returns `{ok:false, error:"the sync service did not answer"}` - it carries none. A caller
of `changeCode()` cannot tell which failure it hit. The change gives `:511` the status field `:398` already carries (0
when the capability has none), and leaves `:398` and `:288-295` as they are. This is not a failed join: `:511` is the
capability check of the code-change path.

## The question this card answers

does the capability failure at `sync.js:511` (in `changeCode()`) carry a status the way its join neighbour at
`sync.js:398` does, while `:398` and `:288-295` answer as they did?

## Acceptance, written one by one

1. `sync.js:511` carries a `status` field in the shape `:398` uses - `0` when the capability has none, the capability's
   own status otherwise;
2. `sync.js:398` and `sync.js:288-295` are unchanged - the returned diff touches neither;
3. the lab's own test shows that a failed `changeCode()` carries a status, and the base file is not in the packet
   (rule 196).

Who owns which half: the lab returns the patch and its own test output. The product-side run is ours, and a return
without it is not a missing piece of the lab's work.

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=statusline site=sync.js:511` line, and one
`CHECK name=<name> result=PASS` line per check. A line carries each field once, and a check name is a single token.

## What this card does not test, and says so

The mail and admin surfaces, the browser's storage layer and the recovery store are not exercised: this card is about
one capability return's shape. A capture that also drove them would be measuring a different card.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `sync.js` in the lab's own clone: the capability return at line 511 gains the `status` field `:398` carries
(0 when undefined), and nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, and behaviour beyond the question above.

## What the packet carries

`files/witness-main.swift` (the test), `files/check.py` (measures a returned capture),
`files/fixtures/capture-shape.txt`, `files/arms.tsv` and `files/mutate.py` (one arm per rule), `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`. `bash run.sh` measures the shape capture
green and each arm red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab returns the patch with its own test output and `ALL_CHECKS_PASS n=5`; the change carries one LEDGER row recording the behaviour.
