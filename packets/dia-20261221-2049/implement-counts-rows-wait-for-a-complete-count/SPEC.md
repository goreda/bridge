# implement-counts-rows-wait-for-a-complete-count

Project: gor. Kind: measure.
Base: gor 0c4100db1

One claim: the counts-mode key map is total over the families the mode can emit, and the rows it prints are a count
table only when nothing was left unevaluated. Measured over the gate as the tree ships it (`files/gate.sh`, 27444
bytes, sha256 `08fff5a53905e8170758221fda3d778d3514b26296dc4fad106e673781f099a9`).

**The key map is total.** The gate's text carries 40 violation families. 29 are owned: the nine `gate12:` families
cannot reach the counter in this mode (`g12 = is_gor and files_list is None and not counts_mode`, `gate.sh:177`) and
two are the mode's own "I could not evaluate this" refusals. Rendered with their own placeholders, 29 of 29 reach a
full `(path, rule)` key - 22 take the path from `rel_of`'s scan of the message text, and 7 from a branch inside
`count_key`: four vendor-drift families to `Packages/gorav`, the gorav target-dir family to its own path, `missing
docs/STATIONS.tsv` to `docs/STATIONS.tsv`, and the zero-valid-header state to `.`.

**The rows print before the completeness decision.** `gate.sh:527` prints the `(path, rule, count)` rows and
`gate.sh:529` decides whether the count was complete. A tree with one unreadable Swift file therefore prints the same
three rows a complete tree prints, then `check-structure: COUNTS INCOMPLETE: unevaluated file (read error:
UnicodeDecodeError): .../Broken.swift` and exits 1. The row set does not change between the two runs; the exit code
and one trailing line do. A reader of stdout alone cannot tell the partial table from the complete one.

Two fixture trees are built by `files/check.py` in a temp dir and run against the carried gate: a complete tree (3
rows, exit 0) and the same tree plus one file carrying invalid UTF-8 (3 identical rows, the refusal line, exit 1).

## What this packet checks, and what it does not

Nine checks: the 40-family census and the 29/29 key coverage; the seven branch-supplied paths; the two fixture runs
and the equality of their row sets; the source order of the row loop against the completeness decision; and two arms
that show the checks can fail - moving the row loop after the decision flips the order check, and a `rel_of` that
returns `None` drops the coverage to 17 of 29.

The carried gate is the tree's text and the fixture trees are the check's own. The product is NOT_RUN, and the packet
measures the gate's current order rather than a repaired one; the repair is a one-hunk move of the row loop, and it
belongs to whoever lands the change, not to this packet.

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `count_key`, `rel_of`, `COUNTS INCOMPLETE`,
`sorted(counts)` - and `files/check.py` reads each of them out of `files/gate.sh`.

**Deliverable.** One patch, `implement-counts-rows-wait-for-a-complete-count.patch`, carrying the coverage model and
its two fixture runs over the gate at `0c4100db1`, the acceptance tests named above, and exactly one LEDGER row.

**What this image is.** A measurement, not a change: the packet carries the gate as the tree ships it and runs it
twice over fixtures it builds itself. The gate is not modified and the product is NOT_RUN.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `0c4100db1`, the acceptance tests named above, and one LEDGER row.
