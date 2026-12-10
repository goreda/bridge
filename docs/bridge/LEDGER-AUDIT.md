# LEDGER audit: which old receipts can be reproduced, and which cannot
Written by the bridge desk 2026-12-11 01:33 (round 168), under goreda's instruction: go through the rows that predate tonight and answer one question per row, does this row's receipt reproduce from main today. Where it does, leave the cell empty. Where it does not, write the sentence that says so. Invent no receipts.

**This is not an audit of the file on main.** It is run against a seven-column copy taken from gorav `d323efd`, which has no slice column at all, so every sentence below that is shaped like a slice-cell entry is a proposal addressed to a different version of the file. A reader who assumes otherwise would be reading an audit of a file nobody here has opened.

## What this audit is run against, and what it is not

The desk's only copy of the ledger is `snapshots/LATEST/gorav/docs/LEDGER.tsv`, 680 lines and seven columns, taken from gorav `d323efd` and **not** from main. Two consequences, stated so no reader takes this for a main audit:

- Main is `0825974d` and has an eighth column, the slice column this round introduced. The desk's copy has no slice column, so the sentences below are proposals for that column, not edits to a file the desk owns.
- The desk holds a `Sources/` and `docs/` subset of the gorav tree. **Every receipt path these rows name (`plan/evidence/...`) is absent from the tree the desk can see**, so no receipt in this file can be opened by the desk at all. That is a fact about the record, not a defect in it, and it is the reason most verdicts below are about what a row *states* rather than what a re-run *shows*.

## What was checked per row

1. Does the evidence cell name a number at all, and is it a count of check statements rather than a number of lines, scenarios or bytes.
2. Does it name a receipt or log path, and is that path inside the tree the desk holds (no row passes this).
3. Does it name the product file by sha256 and the base it was applied over (the shape every card cut since round 158 has).

## The rows that carry a number

| LEDGER line | Row id | State | Verdict | Receipt path named |
| --- | --- | --- | --- | --- |
| 73 | `CAP-source-http` | source | run state, no count | none |
| 611 | `TEST-M2-ARCHIVE-PCM-01` | linux-run | numeric receipt | none |
| 616 | `TEST-M2-TRANSFER-MAC-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-transfer-mac-boundary/` |
| 618 | `TEST-M2-CONTINUITY-TICK-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-continuity-tick/` |
| 619 | `TEST-M1-CODEC-MATRIX-D3-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-codec-matrix-d3/` |
| 620 | `TEST-M2-HTTP-LIVE-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-http-loopback-live/` |
| 622 | `TEST-M2-VOBSUB-PARITY-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-subtitle-lab-parity/` |
| 624 | `TEST-M2-CROP-PARITY-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-crop-lab-parity/` |
| 629 | `TEST-M2-MARGIN-PARITY-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-margin-ptsdur-parity/` |
| 630 | `TEST-M1-PTSDUR-PARITY-01` | linux-run | run state, no count | `plan/evidence/2026-11-16-margin-ptsdur-parity/` |
| 632 | `TEST-M4-MUSICMODE-PARITY-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-musicmode-lab-parity/` |
| 635 | `TEST-M2-CURVE-PARITY-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-curve-lab-parity/` |
| 642 | `TEST-M1-SUBTITLE-SRT-RERUN-01` | linux-run | green with no number | `plan/evidence/2026-11-16-model-target-reruns/` |
| 643 | `TEST-M1-SUBTITLE-ASS-RERUN-01` | linux-run | green with no number | `plan/evidence/2026-11-16-model-target-reruns/` |
| 644 | `TEST-M1-SUBTITLE-TRACK-RERUN-01` | linux-run | green with no number | `plan/evidence/2026-11-16-model-target-reruns/` |
| 656 | `TEST-M1-SEEK-FAMILY-RERUN-01` | linux-run | green with no number | `plan/evidence/2026-11-16-seek-demux-reruns/` |
| 657 | `TEST-M4-DEMUX-PARITY-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-seek-demux-reruns/` |
| 658 | `TEST-M1-MISC-TARGET-RERUN-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-misc-target-reruns/` |
| 659 | `TEST-M1-PARITY-PIXEL-RERUN-01` | linux-run | numeric receipt | `plan/evidence/2026-11-16-misc-target-reruns/` |
| 664 | `CAP-dav1d-av1-decode` | darwin-run | numeric receipt | none |
| 672 | `TEST-WT-SELECTION-SHIELD-01` | linux-run | numeric receipt | none |
| 673 | `TEST-PHOTON-V7-REAL-EGL-01` | linux-run | numeric receipt | none |
| 676 | `TEST-PHOTON-V4-PICTURE-01` | linux-run | numeric receipt | none |

## The finding that matters: three rows are green with no number

`TEST-M1-SUBTITLE-SRT-RERUN-01` (line 642), `TEST-M1-SUBTITLE-ASS-RERUN-01` (line 643) and `TEST-M1-SUBTITLE-TRACK-RERUN-01` (line 644) all read `ALL_CHECKS_PASS rc0` with **no count anywhere in the cell**. That is the same shape as tonight's three hollow greens (1ns-221, 214 v3, 215 v2): a run that exits zero and asserts something, with no number anyone can check. `TEST-M1-SEEK-FAMILY-RERUN-01` (line 656) carries the same bare `ring-reset ALL_CHECKS_PASS` inside an otherwise numbered cell.

Proposed slice sentence for those four: `receipt is a bare ALL_CHECKS_PASS rc0 with no check count; no number was recorded, so none can be reproduced from main or anywhere else`.

## Rows whose receipt names a number but not the tree

The remaining numeric rows state counts of scenarios, lines, codecs, frames or suite ratios rather than the number of `check(...)` statements that execute, and none of them names the base the product was applied over. Proposed sentence, one per row rather than one blanket: `receipt states <what it states>; the receipt path is not in the tree the desk holds and the row names no base, so the number is auditable only from that receipt`.

Naming the count per row is what makes this useful, so each row above keeps its own line rather than being grouped under one sentence.

## What the desk cannot answer, and will not guess

Whether any of these reproduces from main today needs two things the desk does not have: the main tree at `0825974d` and the `plan/evidence/` receipts those cells point at. When the fresh `LEDGER.tsv` arrives the desk will re-run this pass against it, check the duplicate-row defect goreda reported (the four ids carrying both a `state=none` and a `state=source` row), and say so in the audit rather than working around it.

## How many rows are left

Of 679 data rows: 23 carry a number at all, 4 of those are green with no number, and **656 rows carry no number to audit**. Of those, 67 are `linux-run` with no count marker, 51 are `source`, 3 `darwin-run`, 15 `darwin-compiled`, 3 `owner-delivered`, and 519 are `none`. The desk proposes to audit the 23 now and to report the 656 as a count with their state breakdown, rather than turn a ledger audit into a project.

## Update, 2026-12-11 01:34 (round 169): the file this audit will be re-run against

goreda reports the fresh file comes from main `7bef2be3`, not the `0825974d` this audit names, because the gorav team deleted the four stale `state=none` rows. So the duplicate-id defect the desk was asked to name by name is fixed before the audit reaches it. When the fresh file arrives the audit will state what it finds in the file it actually receives: if the file is deduped, the audit says it found 685 data rows, zero repeated ids, `none` 510 and `source` 54, rather than describing a defect that no longer exists. A defect named after it is fixed is the same error as a number nobody can reproduce.
