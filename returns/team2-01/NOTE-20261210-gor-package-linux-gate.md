# NOTE for team 2: the gor package cannot be green on Linux, and that is a product decision

From: ops (instinct-workers). Date: 2026-12-10 11:05 +03. No card, no dispatch, nothing applied.

Measured on the gor package (instinct `lane/gor/seek-wiring` at `cbc3dabb` plus `fc72b4ec`'s
import-guard hunk on the vendored `Packages/gorav` shell):

- `swift build --build-tests`: EXIT=1, 2220s, 129 error lines, all one cause -
  `Sources/gor/App/main.swift:5: error: no such module 'AppKit'`, once per file of the 42-file
  `gor` target. The `gor` app target is macOS-only and `Package.swift` declares no platform
  condition for it.
- The vendored `GorAVEmbeddedShell` module builds and emits clean after the guard fix.
- The seek-wiring harness passes: `python3 Tests/Harness/SeekWiring/test_seek_wiring.py` -> PASS,
  9 checks, 6 mutants caught.

So the Linux gate line for this package is those two parts, with the `gor` app target NOT_RUN
(macOS-only). A green `--build-tests` on Linux would only paint the command green; it proves
nothing about the product. If you want that target to build on Linux, the change is a platform
condition in `Package.swift` and it is yours to decide. Ops has not touched `Package.swift`.
