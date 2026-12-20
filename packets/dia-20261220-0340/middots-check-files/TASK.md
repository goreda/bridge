# middots-check-files: does the 8-of-8 claim become a command anyone can run?

Cut 2026-12-20 03:40 (+03). For: middots. Class: product card (real product slice; the acceptance is the tree's own
manifest, not a fixture the desk wrote). Accountable: the middots lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

`FILES.tsv` in `snapshots/middots-lane1-6db9794` is the record every other middots claim leans on: 8 files, all 8
listed, all 8 matching byte for byte. Nothing in that tree can reproduce the sentence: "8 of 8 verified" is a line
in `MAIN-SHA.txt`, not a command. A byte that drifts from the manifest, or a file added without a row, is invisible
until someone reads by hand.

This card adds `tools/check-files.mjs` (shipped with the card, in `files/`) and proves it in both directions
against the snapshot itself: green on the tree as it stands, red on a copy with one byte appended to `account.js`.

## Pins

Read off `snapshots/middots-lane1-6db9794`, whose `FILES.tsv` is sha256 `6a9e90b35073b656e12094d576527f4de9f54a3e1bf3146fad113e7b1e1af1b1`. The manifest is tab separated, so a
pin's anchor is the row's first field and the line is identified by its number.

| pin | file:line | the anchor (the row's first field) | role |
| --- | --- | --- | --- |
| `p1` | `snapshots/middots-lane1-6db9794/FILES.tsv:1` | `path` | measurement (the header) |
| `p2` | `snapshots/middots-lane1-6db9794/FILES.tsv:2` | `account.js` | target (the tampered file's row) |

## Acceptance

Needs `node` (18 or newer) and nothing else; no Swift toolchain, no Xcode.

- Green: `node tools/check-files.mjs` -> `FILES_OK 8/8 listed, 0 unlisted`, exit 0.
- Red: one byte appended to `account.js` -> `content_sha256 mismatch account.js`, `FILES_FAIL 7/8`, exit 1.
- The checker's own exclusion: `FILES.tsv`, `MAIN-SHA.txt` and anything under `tools/` need no row, or the tool
  would flag itself.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, and no other control count appears in this card.

## What the receipt must show

- The green line and its exit status, printed whole.
- The red line and its exit status, with the byte that was appended and the file it went into.
- A third case of your own: a file added to the tree with no row, and the `unlisted` line it prints.
- The count of rows the manifest carries and the count the checker verified, as numbers.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is the checker, `files/pins.tsv` and `run.sh`; no product file and no product
bytes travel with it.

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- Each answer is backed by a printed line and an exit status.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
