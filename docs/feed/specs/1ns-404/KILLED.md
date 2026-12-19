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
