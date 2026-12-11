# 1ns-285 v2, retrospective evidence (written 2026-12-12 00:12)

Everything here is grounded in the packet the card was cut from (`packets/dia-20261211-2340/1ns-285/`) and the owner's landing relay (2026-12-12 00:04): gorav main `f0105838`, delivery `a360519b`, `HUDStateModel.swift` sha256 `9ab0425c`, `CARD_COMPILE_OK ALL_CHECKS_PASS n=11`.

**One field is open, and the gate is right to refuse until it is closed: the toolchain version.** The desk's receipt for that compile is the line `CARD_COMPILE_OK GorAVPlaybackCore ALL_CHECKS_PASS n=11` from `tools/check-card-compile.sh`; it records the modules, the diagnostics count and the test result, and **no compiler version**. Writing `6.1.2` here would be inventing a fact from an unrelated Linux lane-c receipt, which is the same failure as the `inherited ops green n=8` example: a number that came from somewhere other than this run. Ops holds that line and one word from them closes it.

The three files are copied here from the packet, so the sha256 lines describe bytes that exist beside them, not bytes in another directory.

`basefile:` on `NEG-tests.swift` is deliberate: the test file is the return's own check, not product content, so it is carried and hashed but never copied into the tree.
