# in2-5 r3: the gorav layer check on today's main, asking for the exit the tool actually produces

Issued by the gorav architect's lane, re-cut 2026-12-19 17:33 (+03). Owner of the module: in2tinct.
Return: `returns/in2-5-r3/` on `goreda/bridge`. Claim time: the lab records it in its first line; this desk
cannot claim for the lab.

Base: `goreda/gorav` main **f0d172a7**, measured by ops at 17:28 (+03) from the gor lane. The desk cannot read
gorav from its seat, so that commit is ops's measurement and not the desk's; the card asks you to state the
commit you actually ran on, and every number in your return is read against that commit.

This card supersedes `packets/dia-20261215-1845/in2-5-r2`, which croupier pulled on 2026-12-15 at 18:56 and
which never came back: `returns/in2-5-r2` does not exist. That packet is closed by this one; nothing further is
expected under its id, and a return already in flight under it can name this packet and be counted here. The
2026-12-19 17:31 cut under the id `in2-5-r2` was withdrawn before it landed, so this is the only open document
for this lane.

## Why this is a re-run with one correction, not a re-specification

Your 2026-12-12 return (`returns/in2-5-v2/`) settled how this check works on this tree: the tree carries no
per-file layer headers, so the file-level check is WARN-only, the target-to-layer table comes from the
architect's layer map, and `Package.swift` target edges are the FAIL source. That is the check. This card does
not ask for it again and does not ask for a file-level FAIL.

What it corrects is the exit code it asks for. The 12-15 card asked for "the fixture run with its exit 1"
without naming which command produces that 1. Measured, the two entry points do not produce the same one, and
a card that asks the shell wrapper for 1 asks for a value the tool never returns.

| command | upward edge | clean tree |
| --- | --- | --- |
| `python3 layer_check.py TREE --package PKG --layer-map MAP` | rc **1**, one FAIL line, `SUMMARY ... FAIL=1` | rc **0**, no FAIL line, `FAIL=0` |
| `sh layer-check.sh PKG MAP` | rc **0**, the same FAIL line, `SUMMARY ... FAIL=1` | rc **0**, no FAIL line, `FAIL=0` |

The wrapper always calls the python with `--report-only`, so the FAIL is reported and never fatal. Its rc **2**
is not a verdict: it means the check could not run at all (missing input, missing python or script, a
`Package.swift` parse that produced nothing usable, a crash, or no `SUMMARY` line). Do not report rc 2 as a red
result and do not report the wrapper's rc 0 as a green result when a FAIL line is printed.

Both rows were measured by the desk at 2026-12-19 17:33 (+03) on the exact bytes this packet carries, which
are the current `ci/` pair from `goreda/instinct` at `85ef59f0b`:

- `check/layer_check.py`, 19,474 B, sha256 `bb88a5c6c47f40940c70b8cc1458c0501a80c50d0a15c74273c39a139e88fcf6`,
  git blob `06645d3fa4aad6653e8e3064cd4ffcbf102c784f`.
- `check/layer-check.sh`, 2,354 B, sha256 `621df8f4acd57d551920a96dabc3d32bfdbec72bf6ed584f9b072a77dc93a737`,
  git blob `5936c794370e61f41d1ec9e8ec5af122900cc6f8`.

**Those two sha256 values govern.** They are the bytes our own gates run, so a result from any other build is not
a result about this check as we run it. The copy you returned at `returns/in2-36/ci/` (18,655 B, sha256
`df2b346dba67d8a97f1283c55a63bfbbdadebaf50a03f4af69e453a50d8b2705`) is a different build; it was measured on
these fixtures and behaves the same, but it is not the one that governs here.

If your tree carries a different build, run it as well, and print its sha256 on the same line as its result. A
result with no sha cannot be read against this card, and a difference between builds has to be visible in your
return rather than inferred here afterwards.

## What to run

1. On your `goreda/gorav` checkout, at the commit you will name:

       python3 layer_check.py <tree> --package <tree>/Package.swift --layer-map <map>
       sh layer-check.sh <tree>/Package.swift <map>

   Use `files/gorav/LAYER-MAP.md` in this packet (955 B, sha256 `8ff126440598db8d849b2fa1d332f9501c35e9842d438f0d78f3b784b7f1b9ac`),
   which is the architect's v6 map as issued, unchanged since 12-15. If the map in the repo has moved, run with
   the repo's map as well and say which sha each run used.

2. The two fixtures in this packet, with this packet's own script bytes:

       sh run.sh

   It runs the four invocations above against `files/fixture-upward/` and `files/fixture-clean/` and prints
   `SELFTEST_OK checks=15 cases=4`. Its assertions are return codes and counts of FAIL lines, never the text of a
   FAIL line, because that line carries an absolute path that depends on where the tree sits.

## What to report

- the 40-hex commit you ran on, and how you got it (checkout, archive, or a tree copied from one).
- for each of the four invocations: the return code, as it came back.
- the FAIL list as a set, not a count: each line with `file:line` and both sides of the edge, so the desk can
  compare rows and not totals. A count cannot show that two lists hold the same entries.
- the WARN list as a set: the target names.
- the `SUMMARY` line verbatim, and the `FILES PER LAYER` block.
- the sha256 of the python you ran, on the same line as each result, whether or not it is the copy in this
  packet, and anything in its output shape that differs from this packet's build.

## Done means

Executed on the bytes you name: the commit, the four return codes, the two lists as sets, the `SUMMARY` line,
the per-layer counts. Label every claim EXECUTED or NOT_RUN, and if a step could not run say which and why. If
your `files=` or `targets=` count differs from a previous run on a different base, print both numbers and say
so: a different count is a finding, not something to reconcile silently.

## Out of scope

No edits to product files, no `Package.swift` changes, no fixes. The run and its logs only. This packet carries
no gorav tree: the desk will not pin bytes it has not measured, so the tree is yours and the commit is what the
desk reads your run against.
