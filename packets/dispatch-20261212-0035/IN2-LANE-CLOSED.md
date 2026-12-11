# The in2 leg closes: three returns owed, three moved, three converted, four withdrawn (2026-12-12 00:40)

Owner's order, four items, in the order they were given.

## 1. in2-185, 186, 187 - the return directories are open and waiting

`returns/in2-185/`, `returns/in2-186/`, `returns/in2-187/` each carry an `EVIDENCE.md` with the card's own command and target pre-filled and nothing else: the desk does not write a run it did not make. The gate refuses all three right now (`RETURN_EVIDENCE_FAIL ... no toolchain line`), which is the true state - **zero evidenced returns** until the lab writes its own toolchain, `result: ALL_CHECKS_PASS n=<int>` and a `file:` line whose sha256 the gate re-computes.

The three are the only in2 cards that can produce that tonight: patch cards, runnable SwiftPM targets, and in2's Swift 6.0.3 runs them.

## 2. in2-188, 189, 190 - moved to 1ns, and NOT_RUN is not evidence

`GorAVEmbeddedShell` is macOS-only and their own text says so: the wiring diff is delivered as a patch for team 2 with `NOT_RUN on macOS`. A NOT_RUN is a statement about the machine, not a result; the gate refuses it and so does the desk. They belong to the lab that has macOS.

## 3. in2-191 converted, and cut as a product-file patch

`packets/dia-20261212-0035/in2-191v2/` - `ColorStage.swift` patched in place (base `daf6de8a`, patched `5f3628d8`, 37 added lines, no new file), consumer `ColorStage.swift:88` in `ColorStage.plan`, producer `ColorStage.swift:44` (the `curveOverride` field). Eleven checks, two of which read the plan's own receipt to prove the value reaches the consumer. No policy row: it is a patch to a file the policy already lists.

in2-192 (`GamutSelection`) and in2-193 (`SaturationSelection`) convert the same way and are next: both are fields of the same `DisplayTarget`, so they chain behind 191 - 192 against `ColorStage.swift:117` (`target.gamut`), 193 against `DisplayTarget.init?`'s `0...2` guard and `StageGeometry.swift:63`'s `u.saturation != 1` refusal.

## 4. in2-194, 195, 196, 197 withdrawn

Each one was measured against the widened closure before it was withdrawn, and the measurement is the reason, not an opinion: `SurfaceIntent` zero hits, `computeDynamicPeak` only its own declaration, `CacheState` zero hits, `HLSCacheBudget` read by one comment. A card that lands a file nothing calls is a card count, not product work.

## What the leg's numbers are now

- **in flight: 3** (185, 186, 187), all with a return directory open and a command pre-filled
- **evidenced returns: 0**, and it stays 0 until one of those three writes its own run
- **moved to the macOS lab: 3** (188, 189, 190)
- **converted: 1 of 3** (191 cut; 192, 193 next)
- **withdrawn: 4** (194-197)
