# 1ns-404: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** The card adds `subStartOutcome` beside `subStart` in `SubtitleCueOutput`, and nothing in the product
reads either. Measured 2026-12-19 05:47 +03 against `snapshot:gorav-4b651d8d-modules@4b651d8d`:

- `subStart` appears once in the whole module - its own declaration at `Sources/GorAVSubtitles/SubtitleCueOutput.swift:94`.
  Zero call sites.
- `subStartOutcome`, the symbol this card would add, appears nowhere in the tree.

The feed's own `consumer_call_sites` for the mined line is 0, which agrees. A green run would have landed a file nothing reads:
rule 50, a row with no caller is a file, not a fix.

**Where the evidence stays, so the day it re-opens nothing has to be reconstructed:**

- Packet: `packets/dia-20261219-0540/1ns-404/` - `TASK.md`, the patched `SubtitleCueOutput.swift`, `SUBSTART-tests.swift`,
  `run.sh`. One command `sh run.sh`, expected `ALL_CHECKS_PASS n=10`.
- Return path it would have used: `returns/1ns-404/` (never created; nothing was run).
- Spec: `docs/feed/specs/1ns-404/SPEC.json` and its `patched/` + `tests/` were removed by `feed.py reject`, which is the kill
  path; the packet above carries the same bytes and is the artifact to re-cut from.
- Pool row: `rejected`, with the reason. Mined line: `SubtitleCueOutput.swift` line 96, sha1
  `ac1302bfa8ec3c6538449b1aa89e14ef44cd025a`, state `rejected` - so the miner will not propose it again.

**Re-open condition, exactly one:** the first product line that reads a sub-start, with its caller named. When that line exists,
the candidate is re-mined from the new tree and cut against the caller's bytes; until then this card stays dead.

## Correction, 2026-12-19 05:49 +03: it was run, and it passed

The kill above was written at 05:47 from the tree, and the page had already moved: the lane claimed this card at `G1320`
(05:44) and returned it at `G1321` (05:47) with `packets/dia-20261219-0540/1ns-404` at `f434ec26`, 02:45:18 to 02:45:28 UTC,
exit 0, 10 of 10. So the run exists and it is clean; the expected count was 10 and the lane measured 10.

The kill does not rest on a missing run and is not weakened by a passing one. The product has no reader for either symbol -
`subStart` once, its own declaration at `SubtitleCueOutput.swift:94`; `subStartOutcome` nowhere - so a green run lands a file
nothing calls. That is rule 50 exactly: a green run is not the criterion, a caller is. Re-open condition unchanged: the first
product line that reads a sub-start, with its caller named.
