# capture-includes

Project: gor. Kind: guard.

One claim, in three faces: the include list does not describe the tree it claims to copy. The 20 December capture
(`snapshots/bea7bd8d...`) carries `archive/gor/build.sh` and `archive/gor/INSTALLED-VERSION.tsv` at the gor root and nothing
else, where all six older gor captures carry 23 root-level files; it carries `Tests/Structure` and no other Tests
subdirectory, where the older ones carry 197 to 206 including `Tests/gorTests`; and it records
`archive/gor/tools/export_headless_driver.sh` as `100644`, so a guard that runs it dies on PermissionError rather than on its
subject.

The mechanism is not against package manifests: the same capture carries `archive/gor/Packages/gorav/Package.swift` and
`archive/gor/Packages/gorav/Sources/cache-parity-tests/Package.swift`. The gap is the shape the desk was asked to look for -
a subtree named explicitly while the manifest beside it is not - and it is at the gor root, not one level down.

## Mode: recorded for every file, and the tree does not always match the record

`files/mode-matrix.tsv` is the second measurement, per capture: file count, how many the manifest calls executable, and how
many files the committed tree disagrees with.

| capture | files | executable in manifest | tree disagrees |
| --- | --- | --- | --- |
| the six older ones | 2155 to 2180 | 23 | 4 each, the same four: `gor-diagnostics.sh`, `gor-selftest.sh`, `install-r62.sh`, `scripts/arch-check.sh` |
| the 20 December one | 815 | 5 | 0 |

So mode is recorded for every captured file and committed faithfully in the 20 December capture - and the six older ones
commit four files as `100644` while their own manifests say `100755`. The 20 December capture's mode problem is upstream of
that: it recorded five executables out of 815 files, and `tools/export_headless_driver.sh` is not one of them. The manifest
and the tree agree with each other and both disagree with a tree in which that driver runs.

## Tests: one subdirectory against about two hundred

`files/tests-and-driver.tsv`: the 20 December capture carries `Tests/Structure` and nothing else. The six older captures
carry 197, 198, 197, 206, 206 and 202 subdirectories, `gorTests` among them in every one. The list names `Tests/Structure`
alone, which is why.

## The record

`files/root-files-matrix.tsv` is the measurement: every file that sits directly under `archive/gor` in any of the seven
captures, with yes/no per capture. The six older ones agree on 23 of them; the 20 December one carries one of those 23.

`files/gorav-level.tsv` shows the other level for contrast: `Package.swift` and `source-lock.json` are carried by all seven.

## The list, before and after

Before, extracted verbatim from the 20 December `README-SCOPE.md` (`files/scope-before.txt`): `archive/gor/build.sh`,
`archive/gor/INSTALLED-VERSION.tsv`, `archive/gor/Sources/gor`, `archive/gor/Packages/gorav/Sources` with its
`source-lock.json` and `Package.swift`, `archive/gor/Tests/Structure`, `archive/gor/architecture`, `archive/gor/docs/receipts`,
`archive/gor/docs/MAC-SESSION.md`, and `archive/gor/tools/*.py|*.sh`. No root-level file other than `build.sh` and the
version record.

After (`files/include-list.tsv`): the same list plus the 22 root-level files, `archive/gor/Tests/gorTests`, and one rule row
- preserve the recorded mode for every captured file - each with a reason. The ones that matter most
are the root `Package.swift` (the manifest), `ffmpeg-provider.lock` (the provider lock that sits beside the tree),
`gorav-197d-pin.json` (a pin record), `.swift-format` (the config the format gate reads), and the four tree-level docs. The
rest are the root-level tools and test scripts the older captures carried.

## What this packet does not do

It does not re-cut the 20 December capture and it does not claim the 22 files still exist at ref `bea7bd8d`. It records that
they existed at the six refs whose captures carry them, and that the list named none of them; a capture made from the new
list either carries them or reports them missing, and either outcome is readable, which the present silence is not.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
