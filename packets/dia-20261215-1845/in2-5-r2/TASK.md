# in2-5 r2: re-run the delivered layer check on today's gorav main

Issued by the gorav architect 2026-12-15, recut the same evening. Supersedes the 2026-12-06 issue (`lanes/in2-5.md`),
whose packet is `packets/dia-20261206-1910/in2-5/`. Base: **goreda/gorav main `935c5c1a`**. Owner of the module:
in2tinct. Return: **`returns/in2-5-r2/`** on goreda/bridge. Claim time: the lab records it in its first line; this desk
cannot claim for the lab.

## Why this is a re-run and not a re-specification

Your 2026-12-12 return (`returns/in2-5-v2/`) already settled how this check can work on this tree: the tree carries no
per-file layer headers, so the file-level `// Uses:` check is WARN-only, the target-to-layer table comes from the
architect's layer map, and the FAIL source is `Package.swift` target edges. That script is the deliverable and this card
does not ask for it again. Asking for a file-level FAIL would be asking for something this tree cannot produce, and a
card that cannot pass is worse than no card.

## What to run

1. Run your `layer_check.py` from `returns/in2-5-v2/` against the headers tree in this packet
   (`gorav-headers-935c5c1a/`), with the layer map beside it (`LAYER-MAP.md`):

       python3 layer_check.py gorav-headers-935c5c1a --layer-map LAYER-MAP.md

2. Report the script's own `SUMMARY` line, its `FILES PER LAYER` block, the full `WARN` list, the full edge list, and the
   exit code.
3. Include the fixture run - one deliberate upward edge - with its exit 1, so the check is shown able to go red.

The packet README says where these bytes came from and how the file list was enumerated.

## Expected output

Use the shapes your script already prints - do not reformat its output for this card. The line that matters:

    SUMMARY files=<n> targets=<n> packageEdges=<n> WARN=<n> FAIL=<n>

plus `FILES PER LAYER:` and the exit code. At this base the expected result is **exit 0 with `FAIL=0`**: the two upward
`Package.swift` edges that the 12-06 base carried are gone from `Package.swift` at `935c5c1a`. A red run here means the
tree moved again or the run is not on these bytes; say which. `WARN` is reported and never changes the exit code.

## Done means

Executed on the packet's own bytes: the `SUMMARY` line, the per-layer counts, the exit code, and the fixture run with its
exit 1. If your `files=` or `targets=` count differs from the packet README, print both numbers and say so - a different
count is a finding, not something to reconcile silently. Do not fix any violation; list them. Label every claim EXECUTED
or NOT_RUN, and if a step could not run say which and why.

## Out of scope

No edits to product files, no `Package.swift` changes, no fixes. The run and its logs only.
