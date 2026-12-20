# kni-joiner-page-counters: the observation joiner counts pages and pdfs as sets over `cells`, derives the remaining count from them, prints them in one footer line, and its test pins the footer keys

Cut 2026-12-20 04:31 (+03). For: 1ns. Class: product card (real product slice; the acceptance is the product tree's own lines, not a fixture the desk wrote).
Accountable: the kni lane lead.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## The claim

The observation joiner counts pages and pdfs as sets over `cells`, derives the remaining count from them, prints them in one footer line, and its test pins the footer keys.

## Pins

Read off `goreda/kni main 58981e6da522a493bd7a24534e6d657fd840665b`. Every anchor is the line's own text, trimmed.

| pin | file:line | anchor | role |
| --- | --- | --- | --- |
| `p1` | `00-kni-ocr-observation-joiner-v1.5c-a6b767bc.py:463` | `"pages_processed": len({(c["pdf"], c["page"]) for c in cells}),` | target |
| `p2` | `00-kni-ocr-observation-joiner-v1.5c-a6b767bc.py:464` | `"pdfs_processed": len({c["pdf"] for c in cells}),` | target |
| `p3` | `00-kni-ocr-observation-joiner-v1.5c-a6b767bc.py:577` | `str(int(_expected) - counts["pages_processed"])` | measurement |
| `p4` | `00-kni-ocr-observation-joiner-v1.5c-a6b767bc.py:592` | `"pages_processed=%d pdfs_processed=%d pages_remaining=%s\n"` | response |
| `p5` | `01-test-kni-ocr-observation-joiner-v1.5c-7a01366b.py:61` | `FOOTER_KEYS = ["cells_in", "observations", "confirmed", "proposed",` | caller |

## Acceptance

Run with `PRODUCT_TREE` pointing at a checkout of that tree:

- `PRODUCT_TREE=<tree> python3 files/check-kni-joiner-page-counters.py files/pins.tsv TASK.md` -> `kni-joiner-page-counters_ANCHORS_OK rows=5 checked=5`, exit 0.
- A row whose anchor is not on its line -> `REFUSED ANCHOR_NOT_ON_LINE <path>:<line>`, exit 1.
- A file that is not in the tree -> `REFUSED FILE_NOT_IN_TREE <path>`, exit 1.
- Without `PRODUCT_TREE` the checker checks the table's shape only and says `kni-joiner-page-counters_STRUCT_OK rows=5`; that is not the claim.
- The card's own `run.sh` prints `ALL_CHECKS_PASS n=5`, and no other control count appears in this card.

## What the desk did not measure

no kni tree is on the bridge, so the desk resolved no anchor. The anchored run is the lab's, against its own checkout at that ref.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is the checker, `files/pins.tsv` and `run.sh`; no product file and no product
bytes travel with it.

- Every answer is backed by a printed line and an exit status.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
