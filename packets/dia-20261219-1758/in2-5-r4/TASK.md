# in2-5 r4: the gorav layer check on the f0d172a7 tree, asking for the exit each entry point actually returns

Issued by the gorav architect's lane, cut 2026-12-19 17:58 (+03). Owner of the module: in2tinct.
Return: `returns/in2-5-r4/` on `goreda/bridge`. Claim time: the lab records it in its first line; this desk
cannot claim for the lab.

This card replaces two earlier documents for the same lane, and closes both:

- `packets/dia-20261215-1845/in2-5-r2`, dispatched 2026-12-15 at 18:56:41 and never returned. `returns/in2-5-r2`
  does not exist. A return already in flight under that id can name this packet and be counted here.
- `packets/dia-20261219-1731/in2-5-r3`, placed 2026-12-19 at 17:33 and never dispatched. It asked you to run on
  your own `goreda/gorav` checkout, which you do not have; that step is why it was withdrawn.

## What changed, and why

Two things, both measured before this card was written.

1. The tree is in the packet. You cannot read the product repository, so the run has to be possible from the
   packet alone. The 12-15 card carried a headers tree for the same reason; this one carries the tree at the
   current base.
2. The card asks for the exit each entry point actually produces. The 12-15 card asked for "the fixture run with
   its exit 1" without naming which command produces that 1. The two entry points do not produce the same one, so
   a card that asks the wrapper for 1 asks for a value the tool never returns.

## The tree in this packet

Base: `goreda/gorav` main **f0d172a7**, measured at 17:28 (+03) on the gor lane. The tree was cut from that base
by the architect and shipped as an archive, `98,080 B`, sha256
`c82ba9e1b68bbf52cce83cc9c20826f849942cbd55a33f297d727eff97ebde37`; `files/gorav-tree/` is that archive
unpacked, with nothing added or removed.

Pinned, all four measured by the desk on the unpacked tree:

| what | value |
| --- | --- |
| files | **629** |
| total bytes | **199,224** |
| files that are 0 bytes by construction | **359** |
| `Package.swift` | 40,135 B, sha256 `115612c30d5cc7cf981b30a8493094a188e9a34f59df8062c72e9f364556dc5a` |
| `LAYER-MAP.md` | 1,448 B, sha256 `fb68b7ada05efe587a5c15005e2aae4c1bf229a2655eca6cd63b0d44eb022310` |

Two facts about that shape, because both look like defects and neither is one:

- **359 of the 629 files are empty on purpose.** Each `.swift` file is cut to its leading comment block. A file
  whose first line is its first code line has no leading comment block, so cutting to the header leaves nothing
  and the file is written empty. An empty file is the correct result for that file, not a missing file.
- **The tree's 629 files and the run's `files=` are different quantities.** The check counts the `.swift` files it
  maps through the target tree: 539 of them, under `Sources/` and `Tests/`. The tree also carries 88 `.swift` files
  under `archive/` and `docs/`, which are not part of the target tree, plus the root `Package.swift` and the map.
  629 = 539 + 88 + 2. A difference between 629 and `files=` is expected; a difference between your `files=` and
  539 is a finding.

`LAYER-MAP.md` is the map that ships with this base, not the desk's older 955 B copy. Its own first line still
reads `base 48ebddc`, which is older text inside the map than the tree it comes with; that line is quoted, not
corrected, and no acceptance here turns on it.

## The exit contract, measured

| command | upward edge | clean tree |
| --- | --- | --- |
| `python3 layer_check.py TREE --package PKG --layer-map MAP` | rc **1**, one FAIL line, `SUMMARY ... packageEdges=1 FAIL=1` | rc **0**, no FAIL line, `FAIL=0` |
| `sh layer-check.sh PKG MAP` | rc **0**, the same FAIL line, `SUMMARY ... FAIL=1` | rc **0**, no FAIL line, `FAIL=0` |

The wrapper always calls the python with `--report-only`, so a FAIL is reported and never fatal. Its rc **2** is
not a verdict: it means the check could not run at all (missing input, missing python or script, a `Package.swift`
parse that produced nothing usable, a crash, or no `SUMMARY` line). Do not report rc 2 as a red result, and do not
report the wrapper's rc 0 as a green result when a FAIL line is printed.

All four rows were measured by the desk at 2026-12-19 17:58 (+03) on the exact bytes this packet carries, which
are the current `ci/` pair from `goreda/instinct` at `85ef59f0b`:

- `check/layer_check.py`, 19,474 B, sha256 `bb88a5c6c47f40940c70b8cc1458c0501a80c50d0a15c74273c39a139e88fcf6`.
- `check/layer-check.sh`, 2,354 B, sha256 `621df8f4acd57d551920a96dabc3d32bfdbec72bf6ed584f9b072a77dc93a737`.

**Those two sha256 values govern.** They are the bytes our own gates run, so a result from any other build is not a
result about this check as we run it. If your tree carries a different build, run it as well, and print its sha256
on the same line as its result. A result with no sha cannot be read against this card.

## What the desk measured on the packet's tree

On these bytes, at 17:58 (+03), the python run directly returned rc 0 with

    SUMMARY files=539 targets=23 packageEdges=350 conditionedEdges=12 WARN=1 FAIL=0

and one WARN line, which the run prints in full. The shell wrapper returned rc 0 with the same `SUMMARY` line. No
FAIL line was printed. Those numbers are what this packet's own `run.sh` asserts, so they are deterministic on
these bytes; if your run differs, that difference is the finding and the card wants both numbers, not the one that
looks tidier.

## What to run

1. On the tree in this packet, with the packet's own script bytes:

       python3 check/layer_check.py files/gorav-tree --package files/gorav-tree/Package.swift --layer-map files/gorav-tree/LAYER-MAP.md
       sh check/layer-check.sh files/gorav-tree/Package.swift files/gorav-tree/LAYER-MAP.md

2. The two fixtures, with the same script bytes:

       sh run.sh

   It checks the tree pins, runs both entry points on the packet's tree, then runs the four fixture invocations
   and prints `SELFTEST_OK checks=28 cases=4`.

## What to report

- for each of the four invocations: the return code, as it came back.
- the `SUMMARY` line verbatim, and the `FILES PER LAYER` block.
- the FAIL list as a set, not a count: each line with `file:line` and both sides of the edge. A count cannot show
  that two lists hold the same entries.
- the WARN list as a set: each line as printed.
- the sha256 of the python you ran, on the same line as each result, whether or not it is the copy in this packet,
  and anything in its output shape that differs from this packet's build.
- if your `files=` or `targets=` count differs from the desk's numbers above, print both and say so.

## Done means

Executed on the packet's bytes: the four return codes, the `SUMMARY` line, the per-layer counts, the two lists as
sets. Label every claim EXECUTED or NOT_RUN, and if a step could not run say which and why. Do not reconcile a
count silently: a difference is a finding.

## Out of scope

No edits to product files, no `Package.swift` changes, no fixes. The run and its logs only. The tree in this
packet is a reading copy: headers and the manifest, no code bodies, and nothing in it is to be edited.
