# Landing receipt: the delivery ref on 2026-12-11

Written by ops from the ref itself. `goreda/instinct`, branch `mac-source-sync-20261103`. Every
sha256 below was recomputed on the tree at that commit, not carried over from the patch.

## The three commits, in order

| Ref | What it is | Patch | Gates |
| --- | --- | --- | --- |
| `2664153060824a7b7ee821551b82c242c742d16a` | `--emit` reads the parent when it is local and never fetches; every ceiling names its reference; `Tests/Architecture/ratchet_reference_test.py` lands as the gate test for both branches | `emit-reference-and-parent-read.patch`, 369 lines, `f3a2be16605f9f7df758665a76608bfd8991a8de4418c535ae4a363dd303b9ce` | manifest_tree_test PASS, integrity-only rc=0 |
| `f0fe6b1c19292609cc6e1bfe9ad6a01ab9b4cc3e` | Eleven update-path sites record a non-blocking finding in `architecture/update-findings.tsv`; check-structure keeps its 4000 ceiling and loses its 150 floor | `check-structure-floor-retired.patch` `dd17449e…` plus `update-path-batch.patch` 363 lines `67da158168a38be93531d284f8f1b0b4970b6163bf7484041285355491075fa1` | manifest_tree_test PASS, integrity-only rc=0, full `Tests/Architecture/run.py` ALL PASSED, `bash -n build.sh` rc=0 |
| `4f7b8766ee1991a434f9b66435390a14cdd816a9` | The geometry half of PPController moves out of the 4074-line file: 48 declarations, 540 lines, verbatim | `ppcontroller-geometry-split.patch`, 1294 lines, `bc8592c8e275e1501f105e0b3caa0cb243fb1936313ae4b07fbeaf9c67442928` | manifest_tree_test PASS, integrity-only rc=0, full `run.py` ALL PASSED, check-structure PASS (no gate12 line) |

File sha256 at `4f7b8766ee`, shortened: `build.sh 51f59f5183a1`, `tools/architecture.py 952ab89d`,
`tools/push_gate.py bd98fd69`, `Tests/Architecture/run.py 9f633908`,
`architecture/policy.tsv 410da49f` plus the new file's row, `architecture/update-findings.tsv
74280c24`, `Tests/Architecture/update_findings_test.py 30713b1d`,
`Tests/Structure/push_gate_rename_tolerance_test.py e2f3e93b`, `tools/check-structure.sh
b84389d4`, `Sources/gor/Controller/PPController.swift 690627a3`,
`Sources/gor/Controller/PPController+Geometry.swift 6ccfc74c`, `architecture/arch-baseline.tsv
96d40b6c` (2228 rows, none added or removed), `docs/CONTRACT.md c79494e2`.

`manifest.tsv` and `delivery.tsv` were produced by `--emit` on the ref for every commit, never
taken from a patch, and two runs give the same bytes. The `policy.tsv` docs bulk row and the new
file's policy row likewise came out of the tool; ops' value for the docs bulk row is
`0e8d7345a59521c7970bd60154d725ec3b36aa053ae71a4f599a45dfc562c31c`, which happens to equal the
lane's, and that is a coincidence of the two trees rather than a carried-over value.

## The measurements, each naming its shape

At `2664153060`: `--emit`, parent commit present (`HEAD^ bb5473632bef`, 280 rule keys), then the
reviewed baseline (2227 rows) -> unmapped 0, new-forbidden-edges 0, debt 292/34119, targets 148,
files 14120, PASS, findings 0. Without `--emit`, parent present (`HEAD^ e688f438556d`, 280 rule
keys), then the delivered graph record, then zero -> the same seven numbers.

At `4f7b8766ee`: `--emit`, parent present (`HEAD^ 266415306082`, 280 rule keys) -> unmapped 0,
nfe 0, debt 292/34119, targets 148, files 14123, PASS, findings 0. `--report` on the clean tree
prints `update-path: 11 mapped site(s) in architecture/update-findings.tsv; 0 fired row(s)`.

One property of `--emit` worth knowing: it reads the previous inventory from the on-disk
`architecture/manifest.tsv` (lines 930-933) and reports the symmetric difference as `unmapped`
(line 1056). On a tree whose files were just added by a patch and whose manifest has not been
rewritten yet, the first run therefore prints `unmapped` equal to the number of new files and the
second prints 0. That is a property of the tree, not of the clone: a cold worktree at `f0fe6b1c19`
with a first-ever `--emit` printed `unmapped=0` and changed nothing, because the committed manifest
already lists every file. `manifest.tsv` is itself a delivery row, so an install gets a current
manifest and the owner sees 0 on his first run. The gate that catches the real case is
`manifest_tree_test`.

## What nobody has proved, in plain words

**Nobody on either side can compile the PPController split.** AppKit and Metal are absent from
both environments, so the strongest check available was `swiftc -parse`, which proves syntax and
nothing about scoping, dispatch or the class/extension boundary. The move was acceptable to land
because the install rolls back by itself, but his Mac is the first real compiler this change will
meet, and native build and XCTest are NOT_RUN. The same applies to the four gorav products on
gorav main, whose merged-tree build and test numbers are the gorav team's report and not an ops
measurement.
