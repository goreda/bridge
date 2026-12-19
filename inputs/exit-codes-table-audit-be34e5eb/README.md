> **Superseded** by `inputs/exit-codes-table-audit-4c05aab75953`. The table changed shape the same day:
> it now names a symbol, not a line, so this package's `TABLE-SITES.tsv` (which compared claimed
> lines against the pin) has no successor and its pin is one commit behind. Kept as the record of
> what the first cut measured.

# Input package: exit code table audit (in2)

Pinned input for the card *exit code table audit*. This is input, not a card and not a verdict: it
carries the bytes, the manifests and the raw extractions, and it says where each number came from.
Every count below was produced from the files in this directory at cut time.

## Pin

| | |
|---|---|
| repository | `goreda/instinct` (repo of record, rule 87) |
| ref | `mac-source-sync-20261103` |
| commit | `be34e5ebf5f2423c2b2ca82b4bf2c1768155dbb0` |
| cut at | 2026-12-19 15:56 +03 |
| paths | as they exist at that commit; `archive/gor/` is the delivery tree, `docs/EXIT-CODES.md` is the table |

The bridge holds no copy of this tree. Nothing here was taken from a bridge snapshot.

## What is in here

| path | what it is |
|---|---|
| `files/` | full bytes of every disclosed source file, at its path at the pin |
| `files/docs/EXIT-CODES.md` | the table itself, full bytes (5684 B, 72 lines, sha256 `60dcd0db219599864c1a168ffe49c5033eba8bc93b7ac8f62a62fd8d88acca06`) |
| `FILES.tsv` | every file in the scan: path at pin, sha256, bytes, lines, class, disclosure state |
| `EXIT-CALLS.tsv` | every line carrying `exit(` in a Swift file: path, line, kind (`code` / `comment` / `string`), text |
| `SITES.tsv` | every `exit(` call in the app tree, with the expression it passes and the codes that expression can yield (`literal`, `ternary`, `variable`) |
| `TABLE-SITES.tsv` | every file:line the table names, with the actual text at that line at the pin |
| `SOURCE-SHA256.json` | the manifest, in the bridge's pinned-source shape |
| `held/` | the files not disclosed whole, as verbatim exit-site ranges |
| `SHA256SUMS` | `sha256sum -c SHA256SUMS` reproduces every byte here |

## Scope, measured

* 513 Swift files at the pin carry `exit(`; 1413 occurrences. Of those, 1397 are in code, 14 in
  comments, 2 inside string literals. `EXIT-CALLS.tsv` marks which is which, because a scan that
  cannot tell them apart reports both.
* The app tree `archive/gor/Sources/gor/` has 29 lines carrying `exit(` in 9 files: **22 calls in code**
  (8 files), 5 comment mentions and 2 inside string literals. `SITES.tsv` is the 22 with the expression
  each one passes: 13 literals, 3 lines carrying ternaries (`Gates.swift:238`, `:274`,
  `AppDelegate-Menu.swift:1049`), and 6 that pass a variable (`main.swift:18,19,23,24,25`,
  `Export/UI.swift:1941`). The comment and string mentions are in `EXIT-CALLS.tsv` with their kind, so
  nobody has to guess which of the 29 is a call.
* Non-Swift: 1623 tracked files at the pin also contain `exit(` (1196 `.py`, 157 `.mjs`, 28 `.sh`, and
  patches, diffs and archives). They are **not** in this package. They are scripts and tools, not the
  app's exit paths, and the table is a Swift table. If the card wants them, they are cut from the same
  pin, not from this package.

## Held, and why

Five files carry a private runtime message id in a comment or doc comment. A private id does not go to
the labs, so those files are not disclosed whole; each is listed in `SOURCE-SHA256.json` under `held`
with its sha256, bytes and line count, and `held/` carries the verbatim text around every `exit(` site
with the held lines replaced by a marker and named by line number.

| file | bytes | lines | held lines |
|---|---|---|---|
| `archive/gor/Sources/gor/App/AppDelegate-Menu.swift` | 122669 | 1874 | 488 |
| `archive/gor/Tests/DeepVolume199j/baseline-ThreeD.swift` | 856631 | 12438 | 22 lines, 11398-11840 |
| `archive/gor/Tests/GorAVLogLines/main.swift` | 7519 | 89 | 77, 80 |
| `archive/gor/Tests/portable/PhotonWire/main.swift` | 32753 | 400 | 392 |
| `archive/gor/Tests/portable/SubtitleMenuCommands/main.swift` | 2377 | 44 | 16 |

The ranges are not a redacted whole file and are not labelled as one. `AppDelegate-Menu.swift` is the
one the card needs (`:1038` and `:1049`), and both lines are in
`held/archive__gor__Sources__gor__App__AppDelegate-Menu.swift.exit-sites.txt` with 25 lines of context
either side.

## Measured at cut: the table's own claims against the pin

`TABLE-SITES.tsv` is the raw extraction: for each file:line the table names, the text at that line at
the pin. Reading it, most rows resolve and four do not:

| table says | at the pin that line is | the exit call in that file is at |
|---|---|---|
| `Camera/Runtime.swift:1137` `exit(75)` | `try sampler.run()` | `:1157` `exit(75)` |
| `Camera/Runtime.swift:1343`, `:1344`, `:1469`, `:1885` `exit(0)` | none of the four is an exit call | `:1390`, `:1391`, `:1516`, `:1940` |
| `ThreeD/Prepare.swift:1205` "64 bad job" | the guard's own line, `else { return 64 }` | not an exit call: the code arrives through `return` |
| `Camera/Runtime.swift:487` | a `map` over stages, not an exit | listed as a packet path, not a site |

That is a measurement, not a verdict. It does not say the table is wrong about the codes; it says the
line numbers in it were read at a revision before the camera heartbeat patch moved the lines below it,
and a reader who checks the table by line number at this pin will not find the call there. The card
decides what to do with that.

## How to use it

    sha256sum -c SHA256SUMS              # every byte here
    column -t -s$'\t' SITES.tsv          # what the app can exit with, and how
    column -t -s$'\t' TABLE-SITES.tsv    # what the table claims, against the pin
    column -t -s$'\t' FILES.tsv          # identity of every file, disclosed or held

A file here is evidence of the pin only. It is not the current state of the tree: the tree moves, the
package does not.
