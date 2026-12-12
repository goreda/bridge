# gorav-kit-01 - the live sidecar kit carries one table of eleven, so "sidecar green" stands on 1/11

Block dia-20261212-1501. Size M1. Owner: 1ns. Provenance: architect block 2447 B5.

## What is wrong, and who sees it

The sidecar suite reports green. That green rests on **one recorded table**: the live kit
`kits/sidecar-fixtures/expected/` carries `t01` alone, while the remaining tables sit in
`archive/kits/sidecar-fixtures/expected/`. A suite that reads one table and passes tells the owner the
sidecar path is verified when ten of its eleven recorded behaviours have never been compared against
anything. This is the "check that cannot go red" shape in its data form: not a broken assertion, a missing
input.

Measured at the cut: the live kit holds `t01` only; the archive copy carries at least `t02`-`t04`. The table
names the desk can name today, from `returns/1ns-185/kits/sidecar-fixtures/expected/`:
`t01-order-tags`, `t02-ssa-normalized`, `t03-unknown-ext-ignored`, `t04-rename`, `t05-replace-source`,
`t06-determinism`; the architect's block names `t09-stale-fencing` and `t10-replace-source` as absent from
the live kit. **The card does not guess the missing names - the lab enumerates them from the archive, and
the run prints the count.**

## The work

1. Bring every table the archive carries into the live kit, one for one, no renaming and no rewriting.
2. **Second read each table before trusting it.** A table carries a basis sentence; where a basis contradicts
   the tree, the tree wins and the basis is corrected with the tree's own line. Precedent from today:
   `t04-unknown-extensions` asserted an extension set the tree does not have - `.vtt` is a known subtitle
   format and `SubtitleTrack.swift:44` loads it - so the table's basis, not the product, was wrong.
3. Run the suite and read its own count line.

## The measurement that turns red to green

The suite prints how many recorded tables it read. That number is the acceptance:

- **green:** `11 of 11 recorded tables`, suite pass, exit 0;
- **the other accepted outcome:** every red table is **named**, with the reason it cannot be brought (absent
  from the archive, or its basis contradicted by the tree and corrected). A count of 10 with an unnamed
  missing table is not an accepted outcome.

A run that reports green while reading fewer tables than the archive carries does not pass, whatever the exit
code says.

## Red first, on the base

On the base the suite reads **1 of 11** and passes. The lab's base log shows that line before any table is
brought over - it is the red, and it is also the proof that the suite's green was standing on one table.

## NOT_RUN

- **macOS: not claimed and not needed.** The tables and the suite are Foundation-only.
- **The archive's full contents were not listed by the desk** (no clone of `goreda/gorav`); the count of
  tables in the archive is the lab's measurement, and the card is accepted only on the run's own line.
