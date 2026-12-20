# gorav-subtitle-targets: the two subtitle test targets exclude each other's source file and compile exactly one source each

Cut 2026-12-20 04:31 (+03). For: 1ns. Class: product card (real product slice; the acceptance is the product tree's own lines, not a fixture the desk wrote).
Accountable: the gorav lane lead.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## The claim

The two subtitle test targets exclude each other's source file and compile exactly one source each.

## Pins

Read off `goreda/instinct lane/gor/gorav-refusal-chain-test 2543b661 (identical at the delivery tip)`. Every anchor is the line's own text, trimmed.

| pin | file:line | anchor | role |
| --- | --- | --- | --- |
| `p1` | `archive/gor/Packages/gorav/Package.swift:89` | `.executableTarget(name: "subtitle-ass-tests", dependencies: ["GorAVSubtitles"],` | target |
| `p2` | `archive/gor/Packages/gorav/Package.swift:90` | `path: "Sources/subtitle-tests", exclude: ["SubtitleControllerTests.swift", "SRTTests.swift", "SubtitleTrackTests.swift", "SubtitlePlanTests.swift", "SubtitleSidecarPlanTests.swift"], sources: ["ASSTests.swift"]),` | target |
| `p3` | `archive/gor/Packages/gorav/Package.swift:91` | `.executableTarget(name: "subtitle-track-tests", dependencies: ["GorAVSubtitles"],` | target |
| `p4` | `archive/gor/Packages/gorav/Package.swift:92` | `path: "Sources/subtitle-tests", exclude: ["SubtitleControllerTests.swift", "SRTTests.swift", "ASSTests.swift", "SubtitlePlanTests.swift", "SubtitleSidecarPlanTests.swift"], sources: ["SubtitleTrackTests.swift"]),` | target |

## Acceptance

Run with `PRODUCT_TREE` pointing at a checkout of that tree:

- `PRODUCT_TREE=<tree> python3 files/check-gorav-subtitle-targets.py files/pins.tsv TASK.md` -> `gorav-subtitle-targets_ANCHORS_OK rows=4 checked=4`, exit 0.
- A row whose anchor is not on its line -> `REFUSED ANCHOR_NOT_ON_LINE <path>:<line>`, exit 1.
- A file that is not in the tree -> `REFUSED FILE_NOT_IN_TREE <path>`, exit 1.
- Without `PRODUCT_TREE` the checker checks the table's shape only and says `gorav-subtitle-targets_STRUCT_OK rows=4`; that is not the claim.
- The card's own `run.sh` prints `ALL_CHECKS_PASS n=6`, and no other control count appears in this card.

## What the desk did not measure

the lane is not on the bridge; the desk resolved all four anchors against the vendored tree at `snapshots/052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd`, where they match line for line. Whether the delivery tip still carries them is the lab's anchored run.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is the checker, `files/pins.tsv` and `run.sh`; no product file and no product
bytes travel with it.

- Every answer is backed by a printed line and an exit status.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
