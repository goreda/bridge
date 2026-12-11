# Dispatch batch 1 under arch-2400 (2026-12-12 00:35 +03)

Arch-2400 sets the lab leg: up to **10 independent cards per dispatch per lab**, the return directory is opened by goreda **at dispatch**, a return counts **only with an evidence file**, a card with **no return in 6 hours** is re-given to the other lab, and the 2-hour report carries **in-flight count per lab** and **evidenced return count**.

## Measured state at 00:35

| lab | cards in flight | of those past 6 h | evidenced returns today |
| --- | --- | --- | --- |
| 1nstinct | **1** (1ns-284) | 0 | **3** (281 `3cf3fec2`, 282 `d3328a0d`, 285 `a360519b` per the owner's relay) |
| in2tinct | **13** (in2-185 to in2-197) | **13** | **0** |

`1ns-283` is **not** in this count: the tree holds no packet for it (`ls -d packets/*/1ns-28*` gives 280, 281, 282, 284 only, and `QUEUE-1NS.md` never names 283). It cannot be dispatched from here until its packet exists.

in2 packet times, oldest first: 185-187 `dia-20261210-1425`, 188-190 `dia-20261211-0020`, 191 `13:53`, 192-194 `15:13`, 195-197 `15:33`. The newest is 9 hours old, the oldest 34. Under arch-2400 item 3 every one of them is past the re-give threshold.

## The 1ns batch: one card ready, and why it is not ten

**Ready now: `1ns-284`** (`packets/dia-20261211-2313/1ns-284`, green compile check `CARD_COMPILE_OK GorAVPlaybackCore ALL_CHECKS_PASS n=11`, chain `d3328a0d -> 10098499 -> 0d921aa6`). Return directory to open: `returns/1ns-284/`.

Four candidates exist and each has a precondition the desk cannot clear alone:

| card | what it would be | precondition |
| --- | --- | --- |
| 1ns-276 | product patch: remove the `max(1, frameW)` / `max(1, frameH)` clamp at `MetalPresenter.swift:513`, let the named refusal carry the degenerate input | `GorAVMetalPresenter` is **not** in the standing compile recipe (three modules only). Ops needs a recipe line for it, or the patch lands unchecked |
| 1ns-275 | call-site card: `effectiveVideo` producer `MetalPresenter.swift:1478-1482`, publisher `GorAVEmbeddedSession.swift:2424`; the **consumer is outside** every closure the desk holds | the consumer line, from the owner or ops |
| 1ns-279 | call-site card: producer `GorAVEmbeddedSession.swift:2345`, consumer `Sources/gor/Playback/Gorav.swift:492-498` (owner's measurement) | the desk's repo holds no `gor` app sources at all (`src/gor@5b41d868/` carries only `Resources`), so the consumer line cannot be read, only quoted |
| 1ns-280 | same shape as 279, producer `:2344`, consumer `Gorav.swift:492-498` | same |

So reaching ten on 1ns needs five or six **newly cut** cards, each a product-file patch with its call site, and each goes through a compile check **before** it is cut. That queue is currently held by 273v3 v2 and 285's receipt.

## The in2 batch: thirteen cards, and a collision the desk will not paper over

All thirteen are **new-file cards** on `GorAVPlaybackCore` or `GorAVSubtitles` (`ToneMappingSelection.swift`, `PeakComputeSelection.swift`, `HLSBitrateAssessment.swift`, and so on), and the measured fact from tonight is that a new file alone never reaches the product tree. That is exactly the shape rule 52 bans and the shape that produced six packaged-but-not-landed cards on the 1ns side.

So the 6-hour re-give cannot simply move them across: re-giving them to 1ns would re-give the banned shape, and the receiving lab would produce thirteen more packaged files. Three honest options, and the choice is the owner's:

- **(a) re-give as they are**, accepting that the return is a packaged file and the row is closed only when a consumer calls it;
- **(b) re-cut each as a call-site card** before it moves - which is design work per card, not a handoff;
- **(c) withdraw the thirteen** and refill both labs from the product-file rows instead.

The desk's recommendation is **(b) for the rows that have a consumer in the widened closure and (c) for the rest**, because in2-191 already names a real gap (`RenderGraph.curveID` has no caller in the export) and in2-195/197 name constants with no decision behind them - those can be cut against a call site; the others cannot.

## Return directories to open at dispatch

```
returns/1ns-284/            (ready)
returns/in2-185/ .. returns/in2-197/   (only if the owner takes option (a) or (b))
```

Each directory gets `EVIDENCE.md` from `returns/EVIDENCE-TEMPLATE.md`, and `python3 tools/check-return-evidence.py returns/<id>` is the gate: `RETURN_EVIDENCE_OK <id> files=<n> tests=<n>` or a named failure.

## Not done in this round, stated so it is not mistaken for done

- No new card was cut. The parent's "yeni kart yok" until 285/273v3 verdicts still stands, and the ops compile queue is the gate.
- No return directory was created. goreda opens them at dispatch, per arch-2400 item 1.
- `W0-6` is **not** in this tree (`grep -rn "W0-[0-9]"` over the repo, excluding snapshots: zero hits). The evidence checker above is written to stand in for it; if W0-6 lives somewhere else, its path decides which one is the gate.

## Decisions applied (owner, 2026-12-12 00:02), and the measured (b)/(c) split

**(b) convert to a call-site card and hand over** - the consumer is visible in the widened closure (`packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/Sources`, 120 files):

| card | what it produces | consumer measured in the closure |
| --- | --- | --- |
| in2-191 | the join between the configured tone-map string and `ToneMapCurve` | `ColorStage.swift:88` reads `target.curveOverride`; `RenderGraph.swift:148` packs `plan.curve` into the uniforms. The stage's **construction site is outside** the closure - the same shape as 275, producer and reader inside, constructor outside |
| in2-192 | gamut selection | `ColorStage.swift:117` passes `target.gamut` into the derived stage |
| in2-193 | saturation selection | `StageGeometry.swift:63` refuses when `u.saturation != 1`; `:76` derives `saturationAdjustment` |

**(c) withdraw** - no reader anywhere in the widened closure, so the file would land beside the tree and change nothing:

| card | what it produces | measurement |
| --- | --- | --- |
| in2-194 | `SurfaceIntent.swift` | zero hits for `surfaceIntent` / `SurfaceIntent` in 120 files |
| in2-195 | `PeakComputeSelection.swift` | `computeDynamicPeak` appears exactly once: its own declaration, `StageGeometry.swift:75`. The constant has no reader to become a decision for |
| in2-196 | `CacheStateReport.swift` | zero hits for `cacheState` / `CacheState` |
| in2-197 | `HLSBitrateAssessment.swift` | `HLSCacheBudget` is read by nothing but a comment in `CacheTuningPolicy.swift:163`; `goravPinned` has no caller |

**Not part of the (b)/(c) split, because they are already patch cards and not new files:**

- **in2-185, 186, 187** patch `Sources/GorAVSubtitles/SubtitleTrack.swift` and run `swift run subtitle-track-tests` on in2's own Swift 6.0.3 - in2 can run these, so they stay.
- **in2-188, 189, 190** are macOS-only (`GorAVEmbeddedShell`), and their own text says so. Under the 6-hour rule they move to **1ns**, which is the lab that has macOS.

So the in2 lane after this decision: **6 cards stay or move as patch cards (185-190), 3 convert (191-193), 4 withdraw (194-197).** Converting 191-193 is cut work - each becomes a product-file patch with its consumer line above and its own compile check - and none of it is done yet.

## Recovery and holds, same round

- **`1ns-283`'s packet is back.** It was lost from the tree, not from history: `git checkout 94a685d8 -- packets/dia-20261211-2252/1ns-283` restores nine files, and the restored `HUDStateModel.patched.swift` hashes to `100984991f2f9804...` - the same `10098499` the round-325 chain names, so this is the card that landed in delivery `a360519b`, not a reconstruction.
- **`1ns-276` is held, not re-cut** (`packets/dia-20261211-1901/1ns-276/WAITING.md`): the card is a patch to `GorAVMetalPresenter/MetalPresenter.swift:513` and `GorAVMetalPresenter` is not in the standing three-module compile recipe. Ops is adding the recipe line; the card moves when it exists.

## Landed, confirmed by the owner 2026-12-12 00:04

Three cards are in the product tree, and the record now says so with the numbers the owner gave:

| card | gorav main | delivery | product file | file sha256 | compile |
| --- | --- | --- | --- | --- | --- |
| 1ns-283 | `2a064b2c` | `a360519b` | `Sources/GorAVPlaybackCore/HUDStateModel.swift` | `10098499` | `CARD_COMPILE_OK ALL_CHECKS_PASS n=11` |
| 1ns-284 | `3045c76f` | `a360519b` | `Sources/GorAVPlaybackCore/HUDStateModel.swift` | `0d921aa6` | `CARD_COMPILE_OK ALL_CHECKS_PASS n=11` |
| 1ns-285 v2 | `f0105838` | `a360519b` | `Sources/GorAVPlaybackCore/HUDStateModel.swift` | `9ab0425c` | `CARD_COMPILE_OK ALL_CHECKS_PASS n=11` |

**No packet directory is required for a landed card** - the bytes are in the tree, and the tree is the record. The 283 packet was restored from `94a685d8` earlier this round and its patched file hashes to `10098499`, which matches this row; it stays as history, not as a precondition.

So the 1ns lane's `LANDED` count today is **five**: 281, 282, 283, 284, 285 v2. `PACKAGED`-only cards are still 275, 276, 277, 278, 279, 280.

## Rule 53: a new-file card carries its policy.tsv row

The owner's second point: a new file makes the architecture assessment report **unreviewed policy**, and the batch needed four rows (three gorav reading files plus `CropDecisionTests`) before it returned FAIL to PASS. So a new-file card ships `files/POLICY-ROW.tsv` in the same packet, printed by `tools/policy-row.py`, with its `POLICY_ROW_OK columns=8` line. Patch cards need none.

This changes the arithmetic on the in2 conversions: **191, 192 and 193 convert to patch cards, so they need no policy row**; the withdrawn four would each have needed one.

## 1ns-276 hold lifted

`GorAVMetalPresenter` is in the recipe as of `c347d79d`, **Darwin only**, so 276 is out of the waiting list and ready to compile before its cut. Its `WAITING.md` keeps both the lift and the earlier note.
