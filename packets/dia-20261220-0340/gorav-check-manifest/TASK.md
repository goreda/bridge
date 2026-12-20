# gorav-check-manifest: does the 149-row module snapshot verify itself?

Cut 2026-12-20 03:41 (+03). For: gorav. Class: product card (real product slice; the acceptance is the tree's own
manifest, not a fixture the desk wrote). Accountable: the gorav lane lead (relayed by main).
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

`snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv` carries 149 rows of `path, bytes, sha256, git_blob_sha1,
ref`. Every packet the feed cuts copies module files and pins them by sha, and nothing proves the snapshot those
pins were read from still matches its own record. The same gap as the middots manifest, on the Swift table, and it
needs no Swift to close: the checker is Python.

This card adds `tools/check-manifest.py` (shipped with the card, in `files/`) and proves it in both directions
against the snapshot: green on the tree as it stands, red on a copy with one space appended to
`Sources/GorAVCore/Boundary.swift`.

## Pins

Read off `snapshots/main-bytes/gorav-4b651d8d-modules`, whose `FILES.tsv` is sha256 `79712b16a9a82ffc47605f3f2289221f756e1e717ef312d96a4bbc4ad886a4ed`. The manifest is tab
separated, so a pin's anchor is the row's first field and the line is identified by its number.

| pin | file:line | the anchor (the row's first field) | role |
| --- | --- | --- | --- |
| `p1` | `snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv:1` | `path` | measurement (the header) |
| `p2` | `snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv:6` | `Sources/GorAVCore/Boundary.swift` | target (the tampered file's row) |

## Acceptance

Needs `python3` (3.8 or newer) and nothing else; no Swift toolchain, no Xcode.

- Green: `python3 tools/check-manifest.py` -> `MANIFEST_OK 149/149 listed, 0 unlisted`, exit 0.
- Red: one space appended to `Sources/GorAVCore/Boundary.swift` -> `sha256 mismatch Sources/GorAVCore/Boundary.swift`,
  `MANIFEST_FAIL 148/149`, exit 1.
- Only `FILES.tsv` and `MAIN-SHA.txt` may be unlisted.

## What the receipt must show

- The green line and its exit status, printed whole.
- The red line and its exit status, with the file and the byte that was appended.
- A third case of your own: a listed file removed from a copy, and the `missing` line it prints.
- The count of rows and the count verified, as numbers.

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
