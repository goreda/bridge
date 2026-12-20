# gorav-check-manifest: does the 149-row module snapshot verify itself?

Cut 2026-12-20 03:41 (+03). For: gorav. Class: product card (real product slice; the acceptance is the tree's own
manifest, not a fixture the desk wrote). Accountable: the gorav lane lead (relayed by main).
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## Revision 3

Revision 1 asserted its red lines by grepping strings the script wrote itself, carried a `tools/` exemption the
card does not grant, and left three claims unmeasured. Revision 2 fixed those and still left three gaps, found by
1ns: the revision binding was described in the card but not enforced by the checker, the receipt cut the lines it
had captured, and the pin check matched substrings rather than whole fields.

This revision closes them. The checker itself refuses a tree whose `MAIN-SHA.txt` names no capture ref
(`ref unmeasured: MAIN-SHA.txt names no capture ref`, then FAIL) and refuses a ref that is not 40 hex
(`ref malformed`). Every case prints the lines it captured as `out| ...` beside the exit code it saw as `exit=N`,
so a mismatch or missing line is never trimmed away. The pin check compares whole tab-separated fields. Six cases,
`ALL_CHECKS_PASS n=6`. The card id is unchanged, so a receipt names the revision it measured.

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

- Green: `python3 tools/check-manifest.py` -> `MANIFEST_OK 149/149 listed, 0 unlisted`, exit 0, with
  `UNIQUE 149/149 paths` and `REF 4b651d8d8ff6ae24b576a7ca4522f1fafb867bce rows agreeing 149/149` above it.
- Red: one space appended to `Sources/GorAVCore/Boundary.swift` -> `sha256 mismatch Sources/GorAVCore/Boundary.swift`,
  `MANIFEST_FAIL 148/149 listed, 0 unlisted`, exit 1.
- Missing file: one listed file removed from a copy -> `missing <path>`, `MANIFEST_FAIL 148/149 listed, 0 unlisted`,
  exit 1.
- Only `FILES.tsv` and `MAIN-SHA.txt` may be unlisted. Nothing else is exempt, including the checker: it runs
  from the packet's `files/`, outside the tree it checks, so it is never an unlisted file in that tree.
- The checker prints `PROVENANCE unmeasured` and says what it cannot measure: that these bytes came from the
  named ref cannot be re-derived without the repository. What it does measure is the tree against the manifest,
  the manifest's own uniqueness, and its revision binding (every row's `ref` equals the capture ref in
  `MAIN-SHA.txt`, every `git_blob_sha1` is a 40-hex sha1).
- No capture ref means failure, not a note: a copy with `MAIN-SHA.txt` removed prints
  `ref unmeasured: MAIN-SHA.txt names no capture ref` and `MANIFEST_FAIL 149/149 listed, 0 unlisted`, exit 1.
  The checker enforces the revision binding itself; the wrapper's positive case does not carry it alone.
- Pins are matched on the whole first field, not on a substring: `cut -f1` of the line must equal the anchor.
- `run.sh` runs six cases and prints `ALL_CHECKS_PASS n=6`: the manifest's sha, the pins on their lines, the
  green arm, the red arm, the missing-file arm, and the no-ref arm. Every case prints the lines it captured
  (`out| ...`) and the exit status it observed (`exit=N`), so the receipt carries the evidence, not the verdict.

## What the receipt must show

- The green line and its exit status, printed whole.
- The red line and its exit status, with the file and the byte that was appended.
- The missing-file arm's `missing` line and its exit status, and the no-ref arm's line and exit status.
- The count of rows and the count verified, as numbers, and the `UNIQUE` and `REF` lines the checker prints.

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
