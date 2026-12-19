# Input package: exit code table audit (in2)

Pinned input for the card *exit code table audit*. This is input, not a card and not a verdict: it
carries the bytes, the manifests and the raw extractions, and it says where each number came from. Every
count below was produced from the files in this directory at cut time.

Re-cut from `inputs/exit-codes-table-audit-be34e5eb` after the table changed shape: it now names a
symbol, not a line. The old package's pin is one commit behind this one and its table is superseded.

## Pin

| | |
|---|---|
| repository | `goreda/instinct` (repo of record, rule 87) |
| ref | `mac-source-sync-20261103` |
| commit | `4c05aab759531ff825caf91b29f4d972d02ae040` |
| cut at | 2026-12-19 16:02 +03 |
| paths | as they exist at that commit; `archive/gor/` is the delivery tree, `docs/EXIT-CODES.md` is the table |

The bridge holds no copy of this tree. Nothing here was taken from a bridge snapshot. The only change
between this pin and the previous package's pin is `docs/EXIT-CODES.md` and `docs/SYSTEM.md`, so every
source file here has the same sha256 it had there; `FILES.tsv` is how you check that, not a promise.

## The table's shape, which is what changed

`docs/EXIT-CODES.md` no longer carries line numbers. A row is **file, symbol, code, meaning**, and the
audit resolves the symbol to the lines it occupies now. It had to change: the previous table's rows for
`Camera/Runtime.swift` pointed at lines the camera heartbeat patch had already moved, and four rows
named lines that were not exit calls at all while the calls sat further down. The codes were right; the
addressing was stale within the day it was written.

So this package carries the resolver and its output:

    python3 resolve_sites.py --repo <instinct worktree>        # human
    python3 resolve_sites.py --repo <instinct worktree> --tsv  # the table below

`RESOLVED-SITES.tsv` is its output at this pin: 15 rows, 22 call sites, 0 unresolved, 0 unclaimed, 0
extra. It resolves `Type.symbol` when the table names one, takes every declaration of a name rather than
the first (`run` and `cli` are declared more than once in this tree, and taking the first silently
reported a row as having no call in it), and counts what no row claims, so a missing row shows up as an
unclaimed site instead of passing quietly.

## What is in here

| path | what it is |
|---|---|
| `files/` | full bytes of every disclosed source file, at its path at the pin |
| `files/docs/EXIT-CODES.md` | the table, full bytes (6752 B, 92 lines, sha256 `70f4d5881d0890cd1dcec418b237baf462db058c934a93e67cfe8201c62cd952`) |
| `FILES.tsv` | every file in the scan: path at pin, sha256, bytes, lines, class, disclosure state |
| `EXIT-CALLS.tsv` | every line carrying `exit(` in a Swift file: path, line, kind (`code` / `comment` / `string`), text |
| `SITES.tsv` | every `exit(` call in the app tree, with the expression it passes and the codes it can yield (`literal`, `ternary`, `variable`) |
| `RESOLVED-SITES.tsv` | the table's rows, resolved against this pin |
| `resolve_sites.py` | the resolver, so the card can run it and not trust this file's copy of the answer |
| `held/` | the files not disclosed whole: verbatim exit-site ranges, and `SYMBOLS.tsv` with each site's enclosing symbol, type and declaration range |
| `SOURCE-SHA256.json` | the manifest, in the bridge's pinned-source shape |
| `SHA256SUMS` | `sha256sum -c SHA256SUMS` reproduces every byte here |

## Scope, measured

* 513 Swift files at the pin carry `exit(`; 1413 occurrences: 1397 in code, 14 in comments, 2 inside
  string literals. `EXIT-CALLS.tsv` marks which is which, because a scan that cannot tell them apart
  counts both and a message that says "exit(0)" in a string is not a call.
* The app tree `archive/gor/Sources/gor/` has 29 lines carrying `exit(` in 9 files: **22 calls in code**
  in 8 files, 5 comment mentions, 2 inside strings. `SITES.tsv` is the 22: 13 literals, 3 lines carrying
  ternaries (`Playback/Gates.swift` twice, `AppDelegate-Menu.swift` once), 6 that pass a variable.
* Non-Swift: 1623 tracked files at the pin also contain `exit(` (1196 `.py`, 157 `.mjs`, 28 `.sh`, and
  patches, diffs and archives). They are not in this package: they are scripts and tools, not the app's
  exit paths, and the table is a Swift table. If the card wants them, they are cut from the same pin.

## Held, and why

Five files carry a private runtime message id in a comment or doc comment. A private id does not go to
the labs, so those files are not disclosed whole. Each is listed in `SOURCE-SHA256.json` under `held`
with its sha256, bytes and line count; `held/` carries the verbatim text around every `exit(` site, with
the held lines replaced by a marker and named by line number, plus `SYMBOLS.tsv`, which gives the
enclosing symbol and its declaration range so the table can be read by symbol without the whole file.

| file | bytes | lines | held lines |
|---|---|---|---|
| `archive/gor/Sources/gor/App/AppDelegate-Menu.swift` | 122669 | 1874 | 488 |
| `archive/gor/Tests/DeepVolume199j/baseline-ThreeD.swift` | 856631 | 12438 | 22 lines, 11398-11840 |
| `archive/gor/Tests/GorAVLogLines/main.swift` | 7519 | 89 | 77, 80 |
| `archive/gor/Tests/portable/PhotonWire/main.swift` | 32753 | 400 | 392 |
| `archive/gor/Tests/portable/SubtitleMenuCommands/main.swift` | 2377 | 44 | 16 |

`SYMBOLS.tsv` resolves each held site: `AppDelegate-Menu.swift` sites 1038 and 1049 are both in
`QuitToken.armQuitWatchdog`, declaration range 971-1051, which is the row the table carries. The three
test `main.swift` files have their exit call at top level, so their symbol is `top-level code` and the
range is the file; that is the honest answer rather than a nearby helper that does not contain the call.

The ranges are not a redacted whole file and are not labelled as one.

## How to use it

    sha256sum -c SHA256SUMS                                # every byte here
    python3 resolve_sites.py --repo <worktree>              # what the table claims, against the tree
    column -t -s$'\t' SITES.tsv                             # what the app can exit with, and how
    column -t -s$'\t' held/SYMBOLS.tsv                      # the held files' sites, by symbol

A file here is evidence of the pin only. It is not the current state of the tree: the tree moves, the
package does not.
