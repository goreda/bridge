# 1ns-217 r2: callerless triage, revised per desk decision 20261210-1400

Desk decision read: returns/DESK-DECISIONS-1NS-20261210-1400.md at bridge 6306e877 (round 151). Revision applied to the disposition column only, plus explicit "no public caller" caller cells on the affected rows. Read-only: no private source access, no product changes, no repo or bridge writes.

What changed (desk decision 20261210-1400 paragraph 1):
- Six of the seven caller-row verdicts are now park: in2-19, in2-23, in2-30, in2-31, in2-34, in2-38. Each parks per desk decision 20261210-1400 until a caller is shown at file:line; each reason keeps the desk-recorded wiring-card context (in2-141/152/153/155, in2-148). Each caller cell now says explicitly: no public caller, 0 files across the three public gorav trees, control symbols present; any delivery-branch caller is desk-recorded on the REACH row only, NOT_RUN, prerequisite: goreda/gorav main or delivery-branch clone.
- in2-39 stays caller-row: the one row with a file:line claim (SeekLegDriver.swift:56, desk contract docs/run5-seek-contract.md on 32cac29, grep -cF = 1, re-run and pasted).
- The five drop rows stand unchanged, desk-recorded: git cat-file -t on all five superseding shas returns "Not a valid object name" in the bridge clone (pasted again); NOT_RUN, prerequisite: delivery-branch clone. This matches the desk's paragraph 2.

New counts: 17 data rows, 7 fields each; 1 caller-row / 11 park / 5 drop. The 11 park rows each carry a decision number (20261207-1715, 20261207-1745/1815, 20261210-0130, T6 with 20261210-0200, and 20261210-1400 on the six revised rows).

Measured vs not run, for the desk's paragraph 3: what the architect asked for (callers at file:line on the delivery branch) is not derivable from the public trees, and this return does not create it. Measured here: the 17-row set re-derived from REACH minus in2-26/in2-27 (EXECUTED, matches the 200 triage); every module symbol absent from all three public gorav trees (EXECUTED, 432-Swift-file snapshot included; controls GorAVEmbeddedSession/SubtitleController/FFmpegSoftwareDecoder hit 38/25/78); the three desk-contract file:line greps returning 1 (EXECUTED). NOT_RUN: every caller claim about gorav main (3bfae06) or the delivery branch, the five drop shas, in2-4/in2-6 fixture-verbatim claims (held files Sensing.swift/Eyes.swift, grain hold 338421ea), in2-34's Wireframe.swift site (Dec-6 packet copies, not a tip).

Secret scan on the tsv: 0 lines. Attribution guard: 0. v1 table kept alongside as callerless-triage.v1.tsv for the diff.
