# in2's 13 cards: which one can produce an evidenced return tonight (measured 2026-12-12 00:35)

The measure is the owner's: the lab's job is code that enters the product and solves a problem, not documents, and not card counts. So each card is judged on one question - **can it produce a file + sha + a measured result that a product line consumes** - and the answer is grounded in the card's own target and run line.

## Can, tonight, with no conversion

| card | product file | run line the card names | why it works |
| --- | --- | --- | --- |
| in2-185 | `GorAVSubtitles/SubtitleTrack.swift` | `swift run subtitle-track-tests` | patch card, SwiftPM target, in2's own Swift 6.0.3 Linux runs it |
| in2-186 | `SubtitleTrack.swift` + `ASSParser.swift` | `swift run subtitle-ass-tests` and `subtitle-track-tests` | two runnable targets, both named in the card |
| in2-187 | `GorAVSubtitles/SubtitleSchedule.swift` | the schedule test target, with a measured timing line | patch card with a timing measurement, which is evidence a run happened |

Three cards. Each is a product-file patch with a runnable test target, so the evidence file is a copy of the returned file, its sha256 and the run's own `ALL_CHECKS_PASS n=<int>` - nothing has to be invented.

## Cannot, and the one-line reason

| card | reason |
| --- | --- |
| in2-188 | `GorAVEmbeddedShell` is macOS-only; the card itself says the wiring is NOT_RUN and goes to team 2 as a patch - in2 cannot produce a run, and a NOT_RUN is not evidence |
| in2-189 | same, and its own text names the two lines (`:117`, `:1749`) it cannot compile |
| in2-190 | same, lines `close()` and `:1721` |
| in2-191 | new file, no consumer as it stands: `ToneMappingSelection` would land beside a `ColorStage` nobody constructs - needs conversion to a call-site card first |
| in2-192 | same: `GamutSelection`, consumer `ColorStage.swift:117` exists but the card must patch toward it |
| in2-193 | same: `SaturationSelection`, consumer `StageGeometry.swift:63/:76` |
| in2-194 | no consumer in the widened closure (zero hits for `SurfaceIntent`) - withdraw |
| in2-195 | `computeDynamicPeak` has no reader but its own declaration - withdraw |
| in2-196 | no consumer (zero hits for `CacheState`) - withdraw |
| in2-197 | `HLSCacheBudget` is read by a comment, not by code - withdraw |

## What that means for the lane

- **185, 186, 187 go to 1ns** under the 6-hour rule (all three are 34 hours old with no return). They are SwiftPM targets and run on macOS; the receiving lab returns the file, its sha and its run line, in `EVIDENCE.md`, and `tools/check-return-evidence.py` is the gate.
- **188, 189, 190 go to 1ns as well**, not because they are late but because they were always macOS work delivered as patches to team 2. That is 1ns's lane by construction.
- **191, 192, 193 are converted** to product-file patches against the three consumer lines above, then dispatched.
- **194 to 197 are withdrawn** with the measurement in the table, not with an opinion.

So the in2 leg ends this round with **three cards that can produce evidence tonight (185-187), three that belong to the macOS lab (188-190), three to convert (191-193) and four withdrawn (194-197)** - and the honest number for "in2 evidenced returns today" stays **0** until one of the first three comes back with a file and a run.
