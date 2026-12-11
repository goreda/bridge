# Arch-2420 item 6: up to ten in flight per lab (2026-12-12 02:33)

## What is actually dispatchable, measured

| lab | in flight before | dispatched now | ceiling today | what the gap needs |
| --- | --- | --- | --- | --- |
| in2 | 0 (leg closed at 00:52) | **3** (237, 238, 259) | 3 | seven more **new cuts**: each needs a product file, a consumer line and a compile check before it can be dispatched |
| 1ns | 5 (191, 276 v3, 185, 186, 187) | 0 | 5 | five more new cuts, same condition |

The three sent to in2 are the only cards whose **base file has not moved** and whose test target the Linux lab can actually run (`swift run subtitle-track-tests` on the `GorAVSubtitles` module). Everything else in the queue fails one of those two:

- 194-197: withdrawn on measurement (no consumer in the widened closure).
- 188-190: `GorAVEmbeddedShell` is macOS-only, so no Linux run exists.
- 191, 192, 193: already landed or packaged.
- 275, 279, 280: consumers live in the `gor` app tree or outside every closure the desk holds.
- 232, 233, 234-236, 209, 240: stale bases - each needs a re-cut before it can run anywhere.

## What ten per lab actually costs

A card is not a row: it is a product file, a consumer line, a test that goes red on the base, and a compile check before it is cut. Seven more for in2 and five more for 1ns is twelve cuts. At tonight's measured pace - three cuts in the last two hours, each with one or two red runs to correct - that is the rest of the night, and it needs the ops queue free between cuts.

So the honest statement is: **three dispatched now, not ten**, and the way to ten is a cut sequence, not a dispatch instruction.

## Evidence, unchanged

`toolchain:`, `command:`, `result: ALL_CHECKS_PASS n=<int>`, `file: <sha256> <return path> -> <product path>`, gated by `tools/check-return-evidence.py`. A return without its own run is `okunamadi`, and two hours of silence puts a line in the report and moves the card to the lab that can run it.
