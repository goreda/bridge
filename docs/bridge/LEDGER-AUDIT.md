# LEDGER audit against gorav main 7bef2be3
Written by the bridge desk 2026-12-11 01:36 (round 170). Run against `archive/docs/LEDGER.tsv` taken from gorav main `7bef2be3ecb5a2eabb07f850f78071b69cd308b8`, received as a file at 01:35.

- file: `LEDGER-7bef2be3-d5acedfd.tsv`, 335442 bytes, sha256 `1547a9ec1b84fd78494df4bd87f72915aab7a5c8d2ada0b1da94372a11289ea7`, 686 lines = one header plus **685 data rows**
- columns: 8, and the eighth is the slice column
- the file itself is not committed here: it is gorav project data and this repository is public, so the sha256 above is what identifies the exact copy this audit was run against
- this supersedes the earlier audit in this file, which was run against a seven-column copy from gorav `d323efd` and had no slice column at all

## The file arrived deduped, and the audit says so rather than naming a defect that no longer exists

685 data rows, and **0 ids appear more than once**. The four capabilities that closed tonight carry one row each, all four at `state=source`. States across the file: `none` 510, `linux-run` 89, `source` 54, `darwin-compiled` 15, `closed` 6, `darwin-run` 3, `owner-delivered` 3, `lane-partial-frozen` 2, `next-capture-native-not-run` 1, `lane-frozen` 1, `blocked-on-frame-path` 1.

The duplicate-id defect existed in the merge commit `50548ec8`, where each of the four carried both a `state=none` row and a `state=source` row. It was repaired in `7bef2be3` before this desk saw the file, so the audit reports the file it received.

## Scope limit, stated once

**50 rows name a receipt path** (`plan/evidence/...` or `docs/receipts/...`). None of those paths exists in any tree the desk holds, so the desk cannot open a single receipt. Every verdict below is therefore about what the row claims, never about what the desk could fetch. This limit applies to the whole audit and is not repeated per row.

## The slice column cannot carry the rule yet

| Slice cell content | Rows |
| --- | --- |
| `M2` | 302 |
| `M3` | 187 |
| `<empty>` | 121 |
| `M4` | 64 |
| `M1b` | 5 |
| `M1a` | 4 |
| `M1c` | 1 |
| `n=42 chain-tree receipt (228 test over 229 ASSParser); 229 ASSTests 29ff217a carries all 42 checks unchanged plus 7 border-colour checks, so the merged run of 29ff217a covers this row` | 1 |

**563 of 685 rows hold a milestone tag in the slice column**, 121 are empty, and 1 row carries a real slice statement (line 685 `CONF-global-sub-color`).

The rule says an empty slice cell means the receipt reproduces from main. That rule cannot be applied to this file while the column holds milestone labels, because a reader cannot tell an empty cell from a cell the generator filled with something else, and 564 cells hold something other than a slice declaration (563 milestone tags plus the one real sentence), so only 121 of 685 cells are empty and even those cannot yet be read as a claim. This is a finding for the gorav team, not something the desk works around: either the milestone tag belongs in its own column, or the slice column has to be cleared before any empty cell can mean anything.

## Why 89 `linux-run` rows do not contradict a capability count of 2

Of the 89 `linux-run` rows, **87 are `TEST-` rows** and only two are capability rows: `CAP-subtitle-track-switch` and `CAP-redirect-credential-guard`. Capability counts exclude `TEST-` rows, so a counts file reporting two `linux-run` capabilities agrees with this ledger rather than contradicting it. Stated here once so the next reader does not read a contradiction into it.

## Counts by class

| Class | Rows | What it means |
| --- | --- | --- |
| a count of checks | 7 | the row names a number of checks |
| green with no number | 3 | the row records a pass and no count anywhere |
| a number that is not a check count | 34 | the row names a number that measures frames, lines, scenarios, codecs, ratios or bytes |
| no number at all | 641 | nothing to reproduce |

## The 7 rows that name a count of checks

| LEDGER line | Row | The number it names | Where the number comes from | Reproduces from main today |
| --- | --- | --- | --- | --- |
| 618 | `TEST-M2-VOBSUB-PARITY-01` | checks: 57 | kit C suite in the same cell | only from the named receipt, which the desk cannot open; the number is the kit C suite's own check count, not a count of Swift `check(...)` statements |
| 619 | `TEST-M2-PGS-PARITY-01` | checks: 55 | kit C suite in the same cell | only from the named receipt, which the desk cannot open; the number is the kit C suite's own check count, not a count of Swift `check(...)` statements |
| 620 | `TEST-M2-CROP-PARITY-01` | (40 checks) | kit C suite in the same cell | only from the named receipt, which the desk cannot open; the number is the kit C suite's own check count, not a count of Swift `check(...)` statements |
| 683 | `CONF-global-sub-font-size` | ALL_CHECKS_PASS n=30 | the counted Swift run line in the same cell | yes: product `937c3bce` and test `97373ba3` are on main, run log at `returns/1ns-224/logs-v2/` |
| 684 | `CONF-global-sub-ass-override` | ALL_CHECKS_PASS n=76 | the counted Swift run line in the same cell | yes: products `3842a558` and `435ebcf6` are on main, run log at `returns/1ns-225/logs-v2/` |
| 685 | `CONF-global-sub-color` | ALL_CHECKS_PASS n=42 | the counted Swift run line in the same cell | **no, chain tree only**, and the slice column says so: 228's test `851c7d30` is not on main, 229's `29ff217a` carries all 42 checks plus 7 |
| 686 | `CONF-global-sub-border-color` | ALL_CHECKS_PASS n=49 | the counted Swift run line in the same cell | yes: product `82549e21` and test `29ff217a` are on main, run log at `returns/1ns-229/logs-v2/` |

## The 3 rows that are green with no number

| LEDGER line | Row | What the cell says |
| --- | --- | --- |
| 638 | `TEST-M1-SUBTITLE-SRT-RERUN-01` | `product 4eeba4dd…; ALL_CHECKS_PASS rc0; logs+receipt plan/evidence/2026-11-16-model-target-reruns/` |
| 639 | `TEST-M1-SUBTITLE-ASS-RERUN-01` | `product 4eeba4dd…; ALL_CHECKS_PASS rc0; logs+receipt plan/evidence/2026-11-16-model-target-reruns/` |
| 640 | `TEST-M1-SUBTITLE-TRACK-RERUN-01` | `product 4eeba4dd…; ALL_CHECKS_PASS rc0; logs+receipt plan/evidence/2026-11-16-model-target-reruns/` |

These are the same shape as tonight's three hollow greens (1ns-221, 214 v3, 215 v2): a run that exits zero and asserts something, with no number anyone can check. `TEST-M1-SEEK-FAMILY-RERUN-01` (line 652) carries the same bare `ring-reset ALL_CHECKS_PASS` inside an otherwise numbered cell, so it is one row with a hollow leg rather than a hollow row.

Proposed slice sentence for all four: `receipt is a bare ALL_CHECKS_PASS rc0 with no check count; no number was recorded, so none can be reproduced from main or anywhere else`.

Note the line numbers moved between the two copies the desk has seen: these three were lines 642, 643 and 644 in the seven-column copy, and are 638, 639 and 640 here.

## The 34 rows whose number is not a check count

Each row below names a number, but the number measures something other than executed check statements. The number is not wrong; it is answering a different question, so it cannot be the card's `n`.

| LEDGER line | Row | The number it names |
| --- | --- | --- |
| 3 | `CAP-hevc10` | `300 frames` |
| 6 | `CAP-untagged` | `300 frames` |
| 10 | `PROP-duration` | `16 scenarios` |
| 62 | `CAP-device-format` | `3 sample` |
| 68 | `CAP-source-hls` | `65 lines` |
| 69 | `CAP-source-http` | `6 tests` |
| 575 | `DEF-aac-seek0-redecode` | `4 codec` |
| 576 | `DEF-mp3-seek0-redecode` | `4 codec` |
| 577 | `DEF-opus-seek0-redecode` | `4 codec` |
| 578 | `DEF-ac3-seek0-redecode` | `4 codec` |
| 579 | `DEF-eac3-seek0-redecode` | `4 codec` |
| 584 | `TEST-W-gdb-d53` | `13 test` |
| 607 | `TEST-M2-ARCHIVE-PCM-01` | `20/20` |
| 612 | `TEST-M2-TRANSFER-MAC-01` | `0/131057` |
| 614 | `TEST-M2-CONTINUITY-TICK-01` | `61/4410000` |
| 615 | `TEST-M1-CODEC-MATRIX-D3-01` | `15 codecs` |
| 616 | `TEST-M2-HTTP-LIVE-01` | `99/96078` |
| 625 | `TEST-M2-MARGIN-PARITY-01` | `10 scenarios` |
| 626 | `TEST-M1-PTSDUR-PARITY-01` | `16 scenarios` |
| 628 | `TEST-M4-MUSICMODE-PARITY-01` | `12/80` |
| 629 | `TEST-M2-HLS-PARITY-01` | `65 lines` |
| 630 | `TEST-M2-YTDLP-PARITY-01` | `57 scenarios` |
| 631 | `TEST-M2-CURVE-PARITY-01` | `1145 lines` |
| 652 | `TEST-M1-SEEK-FAMILY-RERUN-01` | `16/0` |
| 653 | `TEST-M4-DEMUX-PARITY-01` | `5/0` |
| 654 | `TEST-M1-MISC-TARGET-RERUN-01` | `27/0` |
| 655 | `TEST-M1-PARITY-PIXEL-RERUN-01` | `4/4` |
| 658 | `CAP-vt-hevc-zero-copy` | `75 frames` |
| 659 | `CAP-vt-hevc10-zero-copy` | `300 frames` |
| 660 | `CAP-dav1d-av1-decode` | `0/191` |
| 664 | `CAP-ytdlp-process-source` | `57scenarios` |
| 668 | `TEST-WT-SELECTION-SHIELD-01` | `1766/0` |
| 669 | `TEST-PHOTON-V7-REAL-EGL-01` | `1080/1440` |
| 672 | `TEST-PHOTON-V4-PICTURE-01` | `183/7091` |

## What is left

641 rows carry no number to audit at all. The desk proposes to leave them alone and report them as a count rather than turn a ledger audit into a project, as instructed. Of the whole file, 641 have nothing numeric to reproduce and 44 carry a number of some kind, of which 7 are check counts.

## How to reproduce this classification

The rule is mechanical and can be re-run on any later copy of the file: a row is in the counted class when its evidence cell matches `checks: <n>`, `(<n> checks)` or `ALL_CHECKS_PASS n=<n>`; it is green-with-no-number when the cell contains `ALL_CHECKS_PASS` and no count marker of any kind; it is in the other-number class when it contains a number-with-unit (frames, lines, scenarios, codecs, vectors, samples, steps) or an `a/b` ratio; everything else carries no number. No row was classified by reading a receipt, because none could be opened.

## Next pass: the ninth column

goreda's resolution of the slice-column defect is a new ninth column, `receipt_scope`: slice keeps the milestone tags untouched, `receipt_scope` carries the sentence where a receipt is not reproducible from main and stays empty where it is, and the gorav team is filling it for the seven counted rows and the three bare greens. When the next copy of the file arrives, the desk re-runs this classification and **checks the ten sentences against the rows they belong to** rather than re-deriving them, so the pass answers one question: does each sentence name the right row and the right reason.

## Pass 2, 2026-12-11 01:41 (round 172): the nine-column file, checked against a stated expectation

File: `LEDGER-receipt-scope-c060b272.tsv`, 337062 bytes, sha256 `2702ed06434e356febf7773f47c348cd7cea17584b9f69b7906863333b1c9f37`, 686 lines = header plus 685 data rows, **9 columns**, `receipt_scope` appended as the ninth. Received as an attachment; there is no path to it on the bridge and the file is not committed here for the same reason as before.

### What changed between the two copies, checked by id rather than relayed

Comparing the two copies row by row on id: the same 685 ids in both, none added, none removed, and **exactly one field differs across all 685 rows**: `CONF-global-sub-color`'s slice cell is now empty and its sentence sits in `receipt_scope`, byte-identical to the text that was in the slice cell. Every other field of every other row is unchanged, including milestone, state and evidence. The ninth column is additive, which is what a rule change should look like.

### Counts, read off the file

- 685 data rows, 597 capability rows, 88 `TEST-` rows, **0 ids appearing twice**
- capability states: `none` 510, `source` 54, `darwin-compiled` 15, `closed` 5, `owner-delivered` 3, `darwin-run` 3, `linux-run` 2, `lane-partial-frozen` 2, `next-capture-native-not-run` 1, `lane-frozen` 1, `blocked-on-frame-path` 1
- slice column: `M2` 302, `M3` 187, `M4` 64, `M1b` 5, `M1a` 4, `M1c` 1 = **563 milestone labels, untouched**, and **122 empty**
- the three classes are unchanged by the new column: 7 rows with a count of checks, 3 bare greens, 34 rows whose number is not a check count, 641 with no number

### The ten rows, checked against the expectation rather than re-derived

| LEDGER line | Row | Expected | Found | Verdict |
| --- | --- | --- | --- | --- |
| 618 | `TEST-M2-VOBSUB-PARITY-01` | kit C suite sentence naming 57 | `57 checks is the kit C suite's own check count, not a count of Swift check(...) expressions…` | correct, and 57 matches the row's own `checks: 57` |
| 619 | `TEST-M2-PGS-PARITY-01` | kit C suite sentence naming 55 | same sentence with 55 | correct, matches the row's `checks: 55` |
| 620 | `TEST-M2-CROP-PARITY-01` | kit C suite sentence naming 40 | same sentence with 40 | correct, matches the row's `(40 checks)` |
| 638 | `TEST-M1-SUBTITLE-SRT-RERUN-01` | bare rc0 sentence | `receipt is a bare ALL_CHECKS_PASS rc0 with no check count, so no number was recorded and none can be reproduced` | correct |
| 639 | `TEST-M1-SUBTITLE-ASS-RERUN-01` | bare rc0 sentence | same | correct |
| 640 | `TEST-M1-SUBTITLE-TRACK-RERUN-01` | bare rc0 sentence | same | correct |
| 685 | `CONF-global-sub-color` | chain-tree sentence verbatim | identical to the text that stood in its slice cell | correct |
| 683 | `CONF-global-sub-ass-override` | empty, reproduces from main | empty | correct by design |
| 684 | `CONF-global-sub-font-size` | empty, reproduces from main | empty | correct by design |
| 686 | `CONF-global-sub-border-color` | empty, reproduces from main | empty | correct by design |

No sentence landed on a row it does not describe: the seven populated cells are exactly the seven rows the classification puts in the counted and bare-green classes, and the three counted rows that reproduce from main are exactly the three that stay empty.

The three empty cells are correct, but they are correct **by rule, not by the file**: nothing in `receipt_scope` yet says "reproduces from main", so a reader still has to know the rule. The follow-up commit that writes that phrase into those three cells makes the column self-describing, and the desk will check it when it appears rather than assume it.

### One column this audit does not settle

The custody column is not audited here. goreda reports that the `PlaybackRegistry` exclusion is impossible because its public types are referenced thirty times outside its own file, including by the macOS audio sink, so the sentence that gates 11 and 12 route only through `DecoderInventoryStore` is under a per-reference check. Until that check reports, no row's custody claim is treated as settled by this desk.

## Pass 3, 2026-12-11 01:47 (round 176): the file after `0c01c0c7`, and the export that unblocks the queue

**Audited file: `LEDGER-9col-defbb568-f73a78dc.tsv`, sha256 `defbb5684c447ee202db451b42f3a1b21dac289d4baab03d0096f482d8eb40ef`.** Base cited as **our main sha `0c01c0c7`** (the export below is `git archive` of that commit), not as a local commit sha: the desk's own shas are a different namespace from the repo's and a base nobody can resolve is worse than no base line at all.

### Counts, read off the file

- 686 lines = header + **685 data rows**, 9 columns, **0 ids appearing twice**
- `receipt_scope` populated on **10 rows** (was 7): 618, 619, 620, 638, 639, 640, 683, 684, 685, 686
- slice column unchanged: `M2` 302, `M3` 187, `M4` 64, `M1b` 5, `M1a` 4, `M1c` 1 = **563 milestone labels**, 122 empty
- the three classes are unchanged: 7 rows with a count of checks, 3 bare greens, 34 rows whose number is not a check count, 641 with no number

### The ten sentences, and the nuance this closes

| LEDGER line | Row | `receipt_scope` now says | Verdict |
| --- | --- | --- | --- |
| 618 | `TEST-M2-VOBSUB-PARITY-01` | kit C suite sentence with 57 | unchanged, correct |
| 619 | `TEST-M2-PGS-PARITY-01` | kit C suite sentence with 55 | unchanged, correct |
| 620 | `TEST-M2-CROP-PARITY-01` | kit C suite sentence with 40 | unchanged, correct |
| 638 | `TEST-M1-SUBTITLE-SRT-RERUN-01` | bare rc0 sentence | unchanged, correct |
| 639 | `TEST-M1-SUBTITLE-ASS-RERUN-01` | bare rc0 sentence | unchanged, correct |
| 640 | `TEST-M1-SUBTITLE-TRACK-RERUN-01` | bare rc0 sentence | unchanged, correct |
| 685 | `CONF-global-sub-color` | chain-tree sentence, byte-identical to its earlier text | unchanged, correct |
| 683 | `CONF-global-sub-font-size` | `reproduces from main` | new, and it closes the nuance the desk raised: the column is now self-describing rather than rule-dependent |
| 684 | `CONF-global-sub-ass-override` | `reproduces from main` | new, same |
| 686 | `CONF-global-sub-border-color` | `reproduces from main` | new, same |

So the column now answers the reader's question in every one of the ten cells: seven say why the number cannot be reproduced from main, three say it can. No cell in the column requires the reader to know a rule.

### Custody, audited for statement rather than for cleanliness

The per-reference check closed with the bad answer, so the audit's question is narrow: **is the gap stated correctly, and in the places a reader would be standing when they get it wrong.**

- The nine custody records name object classes that are all C-level decoder path work: BSF allocations, frame pool holders, the LCEVC path, the NULL contract, attempt-local callback storage, dictionary custody, overlay defaults, the release field, threading. **None names the audio path, `PlaybackRegistry`, `AudioUnitSink`, or any sink.**
- `AudioUnitSink` holds `PlaybackRegistry.shared` at :166 and drives it: reserve :371, rollback through :417, register :424, tombstone :500 and :1312, recovery :1468-:1473, teardown :1544 and :1554. A second lifetime mechanism is live on the macOS audio path, and it is not a type dependency.
- Every row is therefore covered **for the C-level decoder path only**. No passing harness run says anything about the audio lifetime path, and a reading that says otherwise is wrong regardless of which harness passed.

The desk records the gap as a fact about the record, not as a defect in anybody's work: the column is honest about what it covers, and the failure mode it prevents is a reader concluding that a green run closes a lifetime question it never touched.

## Round header convention (round 176 onward)

Every round states, in its first lines: the audited file's sha256, the base cited as either a pre-image file sha256 or the repo's own main sha (never a local commit sha), and the patch's **deleted-line count**, with what is deleted and why if the count is not zero. A patch that only adds cannot take back a file someone else landed; a patch that deletes can, and that is the only case where a wrong base does real damage.

## The export that unblocks the queue (round 176)

`gorav-subtitles-0c01c0c7.tar.gz`, sha256 `9c87bf7eb059758c60b35d93815319dcacd23752af38501892742dc1d1faa2f1`, taken with `git archive` from gorav main `0c01c0c7`. Verified rather than assumed:

- 19 tar entries = 17 `.swift` files plus two directory entries, **158369 bytes** total
- every file's sha256, byte size and line count **matches the accompanying list exactly** (17 of 17, no mismatch), and the tar and the list agree in both directions: no file in the tar is missing from the list and none in the list is missing from the tar
- one discrepancy to record rather than paper over: the list file **as received** hashes to `3f494696405058dbf75e6210008b9310ae6c9be094b968884420501037707db2`, while the covering message gave `d44e151bfec0dc5c3807224683c0b27bb0b5791a2bee9c0c34bae3c17853bdd1` for it. The content is internally consistent with the tarball, so the audit used the bytes it received; the sha in the message names some other copy, and that is worth one line to whoever wrote it.

### Why the queue dried up, counted rather than relayed

Scoped the way the comparison must be scoped, to files under a `Sources/GorAVSubtitles` path (188 such files on the bridge at `ef2b391`):

| Result | Files |
| --- | --- |
| byte-identical copy exists on the bridge | **8**: `EmbeddedCuePacket`, `SubtitleAutoLoad`, `SubtitleCue`, `SubtitleCueDelivery`, `SubtitleSchedule`, `SubtitleSidecarPlan`, `SubtitleSidecarSession`, `SubtitleTrack` |
| only older copies, none matching main | **7**: `ASSParser` (16 copies), `SRTParser` (11), `SubtitleController` (17), `SubtitleCueOutput` (13), `SubtitlePlan` (14), `SubtitleTypography` (17), `VTTParser` (11) |
| no copy at all | **2**: `EmbeddedCueSession`, `SubtitlePacketSequencer` |

The newest snapshot is sharper: `snapshots/LATEST/gorav/Sources/GorAVSubtitles` holds 13 `.swift` files, **1 matches main, 12 differ, and 4 of main's files are missing from it entirely** (`EmbeddedCuePacket`, `EmbeddedCueSession`, `SubtitlePacketSequencer`, `SubtitleTypography`).

A comparison by basename anywhere in the repository gives a different and rosier answer, 14 identical, 2 older, 1 absent, because bare `packets/.../files/SubtitleCue.swift` copies also match. That number is not wrong, it is answering a different question, and the scoped one is the question that matters for a base.

**This is not a mistake anyone made.** The bridge is an archive of per-card copies, so its subtitle files are historical by design. But it means the bridge cannot serve as a base for main bytes, and the queue will dry up again the moment the cards cuttable from main are gone. Standing condition now in `BACKLOG-1NS.md` and `DESK-RULES.md` 15: a card is cut from a snapshot directory `snapshots/main-bytes/gorav-<sha12>/` and its header names that directory plus the blob sha256 of the file it was cut from; the per-card archive is history and never a base. Snapshot `snapshots/main-bytes/gorav-0c01c0c7/` was verified here at 01:50 the same way as the tarball: 17 of 17 files with correct bytes, sha256 and git blob sha1.
