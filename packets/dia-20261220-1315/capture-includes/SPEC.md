# capture-includes

Project: gor. Kind: guard.

One claim: the 20 December capture (`snapshots/bea7bd8d...`) carries `archive/gor/build.sh` and
`archive/gor/INSTALLED-VERSION.tsv` at the gor root and nothing else, while all six older gor captures carry 23 root-level
files there. 22 of those 23 are missing from the 20 December capture, and `archive/gor/Package.swift` is one of them.

The mechanism is not against package manifests: the same capture carries `archive/gor/Packages/gorav/Package.swift` and
`archive/gor/Packages/gorav/Sources/cache-parity-tests/Package.swift`. The gap is the shape the desk was asked to look for -
a subtree named explicitly while the manifest beside it is not - and it is at the gor root, not one level down.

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

After (`files/include-list.tsv`): the same list plus the 22 root-level files, each with a reason. The ones that matter most
are the root `Package.swift` (the manifest), `ffmpeg-provider.lock` (the provider lock that sits beside the tree),
`gorav-197d-pin.json` (a pin record), `.swift-format` (the config the format gate reads), and the four tree-level docs. The
rest are the root-level tools and test scripts the older captures carried.

## What this packet does not do

It does not re-cut the 20 December capture and it does not claim the 22 files still exist at ref `bea7bd8d`. It records that
they existed at the six refs whose captures carry them, and that the list named none of them; a capture made from the new
list either carries them or reports them missing, and either outcome is readable, which the present silence is not.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
