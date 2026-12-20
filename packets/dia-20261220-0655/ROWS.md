# Eight claims, 2026-12-20 06:55 +03

Written from the two published trees on the bridge at `b35b3ae91`:

* `snapshots/main-bytes/gorav-4b651d8d-modules` (149 files, five module directories, MAIN-SHA.txt, FILES.tsv)
* `snapshots/middots-lane1-6db9794` (eight files, FILES.tsv, MAIN-SHA.txt)
* `deliveries/gor-inventory-provenance-20261219` and `-r2` (the delivery lane's own evidence directories)

Every path a row names exists on the bridge at that commit. Each claim is one sentence, measured
today and true today, in the silent-drift class: a number, a name, an edge, a scope, or "these two
things are the same". Every acceptance below runs on `python3` and POSIX only - no Swift, no node,
no Xcode, no git - so all eight are cuttable under the current rule.

Each SPEC.md cut from these rows must carry the line
`Executable acceptance is run by: <lab>, on <tree/ref>, with python3; the desk does not run it`.

| id | claim | files | how it is measured |
|---|---|---|---|
| gorav-manifest-bytes | FILES.tsv's `bytes` column is the size on disk of the file its row names, for all 149 rows, and every row carries the same five columns (path, bytes, sha256, git_blob_sha1, ref). | `snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv`, `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/**` | python3 reads FILES.tsv, `os.path.getsize` on each path under the same directory, compares to the column; prints `BYTES_OK 149/149` and fails `BYTES_MISMATCH <path> <listed> <actual>` or `COLUMN_COUNT <line> <n>`, exit 1. |
| gorav-decl-unique | The 149 Swift files under Sources declare 606 top-level types, and no type name is declared twice in the closure. | `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/**` | python3 scans column-0 declaration lines (struct, enum, class, protocol, actor), strips attributes and modifiers, keys by (kind, name), prints `DECLS 606` and `DUPLICATES 0`, and fails `DUPLICATE <kind> <name> <file:line> <file:line>` or `DECL_COUNT <n>`, exit 1. |
| gorav-platform-imports | Exactly three files import a platform module directly - `import Darwin` at `PlatformHeatSources.swift:3` and `import Glibc` at `NodeSourcePreparation.swift:5` and `YtdlpProcessSource.swift:5` - and each of the three is the line directly under its own guard (`#if canImport(Darwin)` or `#if os(Linux)`); no other file in the closure imports Darwin or Glibc. | `Sources/GorAVPlaybackCore/CaptureStats/PlatformHeatSources.swift`, `Sources/GorAVPlaybackCore/NodeSourcePreparation.swift`, `Sources/GorAVPlaybackCore/YtdlpProcessSource.swift`, `Sources/**` | python3 counts `^import (Darwin\|Glibc)` across Sources (must be 3), and for each hit reads the line above and requires it to be a guard naming that platform; prints `PLATFORM_IMPORTS 3 guarded=3` and fails `UNGUARDED <file:line>` or `COUNT <n>`, exit 1. |
| gorav-import-edges | The closure's cross-module imports are exactly five edges with these multiplicities - GorAVCore to GorAVCAtomics 1, GorAVNativeProbeKit to GorAVCore 2, GorAVPlaybackCore to GorAVCore 12, GorAVPlaybackCore to GorAVNativeProbeKit 9, GorAVPlaybackCore to GorAVCAtomics 1 - and no file imports anything outside the five modules except Foundation, FoundationNetworking, CoreVideo, Darwin and Glibc. | `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/**` | python3 groups every `^import X` line by the importing module directory, prints the edge table with counts plus the external module set, and fails `EDGE_SET <edge> <count>` or `EXTERNAL <module>` on any difference; exit 1. |
| gorav-file-shape | All 149 files under Sources end with a newline byte, and none of them contains a CRLF pair. | `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/**` | python3 reads the last byte and scans the bytes for `\r\n`; prints `SHAPE 149/149 newline=149 crlf=0` and fails `NO_TRAILING_NEWLINE <path>` or `CRLF <path>`, exit 1. |
| middots-cache-token | In the four browser files the lane ships, every relative module specifier (55 occurrences) ends with the identical query token `?v=20261211-capture-chip-r2`, and no other `?v=` value appears anywhere in the eight files. | `snapshots/middots-lane1-6db9794/account.js`, `app.js`, `sync.js`, `wipe-recovery.js`, `service/src/magic-link-routes.mjs`, `service/test/rebind-double-submit.test.mjs`, `test/auth-detach-notice-browser.mjs`, `test/wipe-stranded-sentence-browser.mjs` | python3 extracts specifiers from the `from`, `import` and `require(` forms, keeps the ones starting with `.`, requires the token suffix on each, and collects every `?v=` value in the eight files into a set that must be exactly that one token; prints `CACHE_TOKEN 55 tokens=1` and fails `BARE_SPECIFIER <file> <spec>` or `OTHER_TOKEN <token>`, exit 1. |
| middots-import-resolution | Of the 47 distinct relative specifiers the eight files use, exactly four resolve to a file the lane itself carries (`./account.js`, `./sync.js`, `./wipe-recovery.js`, `../src/magic-link-routes.mjs`) and the other 43 resolve outside the lane. | the eight files above | python3 strips the `?v=` suffix, normalises each specifier against its importing file's directory, compares the result to the eight paths, prints `INSIDE 4 OUTSIDE 43` with the four names, and fails `INSIDE_SET <names>` or `COUNT <inside>/<outside>`, exit 1. |
| delivery-manifest-selfcheck | In `deliveries/gor-inventory-provenance-20261219` and `deliveries/gor-inventory-provenance-20261219-r2`, every MANIFEST.tsv row's `bytes` and `sha256` equal the file it names in that same directory, and the row set is the directory's file set - 6 rows in the first, 3 in the second, nothing unlisted and nothing missing. | `deliveries/gor-inventory-provenance-20261219/MANIFEST.tsv` and its six files, `deliveries/gor-inventory-provenance-20261219-r2/MANIFEST.tsv` and its three files | python3 parses each MANIFEST.tsv, hashes every named file, compares bytes and sha256, and diffs the listed set against the directory listing; prints `MANIFEST_OK <dir> rows=<n>` and fails `BYTES <path>`, `SHA <path>`, `UNLISTED <path>` or `MISSING <path>`, exit 1. |

## Not claimed, and why

The delivery lane's four changes of today - the import gate, the provider recipe, the build.sh whisper
pin and `record_installed_version` - are not on the bridge, so no row names them. The only recent capture
of that tree on the bridge is `inputs/exit-codes-table-audit-4c05aab75953`, and its 515-row FILES.tsv
carries no `build.sh`, no provider recipe and no install-version file. `build.sh` exists only in the
November snapshots (`snapshots/LATEST` is marked stale, "do not read"); `record_installed_version`
appears nowhere in the tree. A capture of the instinct tree at the delivery ref has to land on the
bridge before those four can be claimed.

## One finding, not a card

`deliveries/gor-inventory-provenance-20261219` splits its sites into `delta-new.tsv` and
`delta-not-reproducible.tsv`, and the split is not disjoint: the site `speed` at
`archive/gor/Sources/gor/UI/MenuActions.swift:250` appears in both files, and each file also carries one
row twice - `sub-pos` at `PPControllerMenuQueries.swift:26` in delta-new, at `:19` in
delta-not-reproducible. 656 + 644 rows against 1,091 in the regenerated inventory. If the two files are
meant to partition, one row is double-counted; that is a defect in the delivery lane's own evidence, not
a claim, so it is reported here and not cut.
