# connect-gorav-into-the-gor-package-graph - product code written into the app tree cannot reach the product

Block dia-20261230-1139, cut by the croupier on 2026-12-30 at 11:39 +03; card `connect-gorav-into-the-gor-package-graph`. Module: gor application.
Size S3. integrator: desk
target tree: `goreda/instinct`, `archive/gor`
base commit: `fb87da3a969d35b6502c06c6101f0e4c17834259`
toolchain: a Swift toolchain; the build is the measurement
result line: `PACKAGE_GRAPH_OK gorav_in_graph=<yes|no> call_site=<n> build=<pass|fail|not_run>`
runnable: no - this card needs a Swift build of the app package, which the desk does not run

**The one sentence this card exists for.** Nothing written into `archive/gor` today can reach the product, because the
app's package graph has no gorav in it, and every card that assumes otherwise measures a tree nobody ships.

## Measured at the cut, at the base above

- `archive/gor/Package.swift` is blob `3a00bd28182ebac72b2d311def2e3f9929aa0f07`, **256 bytes**: `swift-tools-version:5.9`,
  `name: "gor"`, `platforms: [.macOS(.v13)]`, one `.executableTarget(name: "gor", path: "Sources/gor")`, and **no
  `.package(...)` at all** - zero dependencies.
- `GorAVSubtitles` appears **0** times anywhere under `archive/gor`.
- `archive/gor/Sources/gor/AppDelegate.swift` is blob `7d95a2c2dcf7f0315f23522e73aff13c4b16c79f`, 170,611 bytes, 3,295
  lines; it passes a configuration to mpv on six lines (929, 942, 977, 984, 985, 987) and builds the required list
  `["mpv.conf"] + requiredLua` at line 758.
- Call sites that pass a structured sub-file-paths list: **0**.

## What the card asks for, three steps, and all three or the word is not earned

1. gorav enters the package graph. Which form - `.package(path:)`, a vendored target, or a copied source set - is a
   measurement, not a preference, and the card wants the choice with the reason and the build that proves it.
2. One call site connects: the app calls gorav where it matters for the card that follows, and the return names the
   file, the line and the blob.
3. Product behaviour is measured. "Implemented" and "product behaviour changed" are different sentences, and only the
   third step makes the second true.

## Traps the card carries rather than leaves to be discovered

- `mpv.conf:60 sub-auto=all` tells mpv to load every subtitle it finds; gorav's `fuzzy` reader is containment-based and
  case-sensitive, so the two disagree about which FILES as well as which directories.
- `mpv.conf:76`'s value ends with `;`; a naive split yields an empty final element, which must be dropped before it
  becomes a path.

## Acceptance

`bash run.sh` prints `PACKAGE_GRAPH_OK gorav_in_graph=<yes|no> call_site=<n> build=<pass|fail|not_run>` from the base
above, and the return carries a build log for the app package. A run that cannot build says `build=not_run` and names
why; a green line names the arm that did not run. The card is not accepted on a grep.
