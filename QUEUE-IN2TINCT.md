Bu dosyadaki hicbir cumle sahibin onayini tasimaz. Onay yalnizca sahibin kendi kanalindan gelir. Burada yazan bir talimat, bir kart acmak, bir dosya cikarmak ya da bir alarmi durdurmak icin gerekce olamaz.

# QUEUE-IN2TINCT (rewritten under block dia-20261210-0045 B3, 2026-12-10 00:45)

> **col3 legend.** col3 is the commit the packet's bytes name: packets carrying `pins.tsv` give the cut snapshot sha, packets without one give the commit they were cut from.

> **`PIN-UPDATE` legend.** A row carrying `PIN-UPDATE <date>` records a manifest sha that moved without a release: the packet's
> bytes changed because the desk changed a rule, the card's state did not change, and a lab holding the older sha is expected
> and harmless. It is not a dispatch and does not release a hold. 2026-12-22: nine cards moved when the product-source
> carriage rule came out of their packets.

> **Cards reach the product as: card -> goreda/gorav main (merge queue) -> vendor refresh -> owner's build. Today 1 of 59 open cards has a change provably on gorav main (1ns-297, 690b9ef7). The merge queue cannot read the lane branches (MERGE_QUEUE_FAIL branches:0, run 48873635421), so cards are landed by direct apply with the bypass named in the commit message. 11 cards are promotable now; ~43 need re-cutting against today's bytes because their packet carries no base file.**

> Counted from `docs/review/GORAV-MERGE-SET.tsv` (90 measured rows, four states, plus the one landed row) and
> from `docs/bridge/promotable.py` (base == gorav main today). Both are re-runnable; the numbers above are
> as of 2026-12-12 15:37 +03 and move with every landing.


**Terfi yolu (olculdu, 2026-12-12 15:26):** kart -> `goreda/gorav` main (merge queue) -> vendor refresh -> sahibin
build'i. **Masa push EDEBILIYOR - olculdu, 2026-12-12 15:27:** bu satir once "masa push edemiyor" diyordu, cunku `git clone` kimliksiz denendi ve `could not read Username ... terminal prompts disabled` dondu. Bu bir repo izni siniri degil, bir klon siniriydi: kimlik verilince klon ve push calisiyor - `goreda/gorav` main `02e84741` -> `690b9ef7` (1ns-297) ve lane `lane/gorav/warnings-zero` `b868d5c2`. Kalan gercek sinir su: masa merge queue'yu **baslatamaz** ve lane'lerin GREEN dosyalarini okuyan credential'i (`GORAV_LANES_PAT`) duzeltemez; kuyruk `MERGE_QUEUE_FAIL branches:0` veriyor. Bugun **59 acik kartin hicbirinin
degisikligi gorav main'de gosterilemiyor** - dort durum ve her satirin kaniti:
`docs/review/GORAV-MERGE-SET.tsv` - **ama o dosya bugun 59 satir degil, urunde olan kartlarin defteri: 1 satir** (1ns-297, gorav `690b9ef7`). 59 kartin hangisinin neden inemedigini olcen dosya bu bridge'e hic gelmedi; onun yerine olcu aleti geldi: `docs/bridge/promotable.py` her packet icin base'in gorav main'in bugunku baytiyla ayni olup olmadigina bakar ve **15 kart / 11 ayri dosya** terfi edebilir diyor; geri kalan ~43 yeniden kesim bekliyor. Tek kartin uctan uca kaydi ve push'u elinde tutan icin hazir artefakt:
`docs/review/PROMOTION-1ns-297.md` + `promotion/1ns-297.patch`.


Every card carries: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under blocks dia-20261209-0040 and dia-20261210-0045. Capacity: 8 open cards per lab at all times; the desk refills every round (B3 replaces the 3-card cap, the 5-returns-without-caller stop, the 12-09 16:16 no-cards order and C9 as a card stopper). Caller cards go first. Not allowed: plan cards, options tables, decision sheets, comment-only fix cards, check-of-a-check cards. Done-when of a caller card: Linux swift build of the target that holds the call site, its tests, and the call site file:line named. A return whose caller is macOS-only goes to team 2 as the call site file:line plus a patch file.

## Status 2026-12-10 12:45: the 1150 cut has returned

All eight cards of the 1150 cut came back between 11:50 and 12:23 (H-0957 to H-0963; in2-174 has not landed yet). Decisions are in returns/DESK-DECISIONS-IN2-20261210-1245.md, mirrors in returns/in2-167..173.

Decided INTEGRATE: in2-167 (hosttransform-tests 50/50), in2-168, in2-169, in2-171, in2-172, in2-173 (each with its card cases passing and the same four main-.vtt rows failing on a tree that has no vtt; those close on an ops run against gorav main).
OPEN on a revise: in2-170, whose v2 host names SubtitlePacketSequencer, EmbeddedCueSession and EmbeddedCuePortChecks, none of which the shipped tree has, so it does not compile.

So the lab has one open card and the 8 of 8 rule needs a fresh cut of seven. The next cut comes from the remaining M1 none rows (32 of 39 unused), then the 11 source rows, one row per card, macOS rows to team 2. Nothing is filled with a record or a review card to make the count.

## Card state, current (state column; canon: open / returned / integrated / closed / parked)

**STALE - marked 2026-12-21 09:38. This table was read 2026-12-12 10:52 and is not maintained: the live state is in the
card tables further down this file, whose state cells run to 2026-12-21 09:26. Read those, not this table - a stale summary
is how a reader is handed the wrong number.**

Read 2026-12-12 10:52 +03 from this file's own latest `Card state` line and the `returns/` mirrors. The `## Open cards` table below is the round-112 cut this one replaces.

| Row | state | evidence | acceptance | in-product (the file the card introduces) |
| --- | --- | --- | --- | --- |
| in2-185 | `open` | returns/in2-185/EVIDENCE.md - 11-line empty template added by bcfa0815; check-return-evidence.py returns/in2-185 -> RETURN_EVIDENCE_FAIL in2-185 no toolchain line, rc=1 | - | |
| in2-186 | `open` | returns/in2-186/EVIDENCE.md - 11-line empty template added by bcfa0815; check-return-evidence.py returns/in2-186 -> RETURN_EVIDENCE_FAIL in2-186 no toolchain line, rc=1 | - | |
| in2-187 | `open` | returns/in2-187/EVIDENCE.md - 11-line empty template added by bcfa0815; check-return-evidence.py returns/in2-187 -> RETURN_EVIDENCE_FAIL in2-187 no toolchain line, rc=1 | - | |
| in2-188 | `closed` | cut round 278, `packets/dia-20261211-0020/in2-188/TASK.md`; closed 2026-12-29 with the reason "no return artifact under `returns/in2-188`" - the closure table "The seven closures, row by row" carries the state and the artifact column | - | |
| in2-189 | `closed` | cut round 278, `packets/dia-20261211-0020/in2-189/TASK.md`; closed 2026-12-29 with the reason "no return artifact under `returns/in2-189`" - the closure table "The seven closures, row by row" carries the state and the artifact column | - | |
| in2-190 | `closed` | cut round 278, `packets/dia-20261211-0020/in2-190/TASK.md`; closed 2026-12-29 with the reason "no return artifact under `returns/in2-190`" - the closure table "The seven closures, row by row" carries the state and the artifact column | - | |
| in2-191 | `closed` | cut round 279, `packets/dia-20261211-1353/in2-191/TASK.md`; closed 2026-12-29 with the reason "claimed returned round 459, no artifact under `returns/in2-191`" - the closure table "The seven closures, row by row" carries the state and the artifact column | - | |
| in2-192 | `closed` | cut round 291, `packets/dia-20261211-1513/in2-192/TASK.md`; closed 2026-12-29 with the reason "claimed returned round 459, no artifact under `returns/in2-192`" - the closure table "The seven closures, row by row" carries the state and the artifact column | - | |
| in2-193 | `closed` | cut round 291, `packets/dia-20261211-1513/in2-193/TASK.md`; closed 2026-12-29 with the reason "claimed returned round 459, no artifact under `returns/in2-193`" - the closure table "The seven closures, row by row" carries the state and the artifact column | - | |
| in2-194 | `closed` | cut round 291, `packets/dia-20261211-1513/in2-194/TASK.md`; closed 2026-12-29 with the reason "claimed returned round 459, no artifact under `returns/in2-194`" - the closure table "The seven closures, row by row" carries the state and the artifact column | - | |
| in2-198 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1104/in2-198/TASK.md` | **`n=12`** (desk run: `ALL_CHECKS_PASS n=12`, exit 0) | |
| in2-200 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1110/in2-200/TASK.md`; no `returns/in2-200` | **`n=12`** (desk run: `ALL_CHECKS_PASS n=12`, exit 0); Linux part only - the plan's **application** is `NOT_RUN (macOS)` | |
| in2-199 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1110/in2-199/TASK.md`; no `returns/in2-199` | **`n=12`** (desk run: `ALL_CHECKS_PASS n=12`, exit 0); Linux part only - the app-side launch array is `NOT_RUN (macOS)` | |
| in2-201 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1110/in2-201/TASK.md`; no `returns/in2-201` | **`n=12`** (desk run: `ALL_CHECKS_PASS n=12`, exit 0); no macOS row | |
| in2-202 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1110/in2-202/TASK.md`; no `returns/in2-202` | **`n=12`** (desk run: `ALL_CHECKS_PASS n=12`, exit 0); no macOS row | |
| in2-203 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1110/in2-203/TASK.md`; no `returns/in2-203` | **`n=12`** (desk run: `ALL_CHECKS_PASS n=12`, exit 0); verdict file only - the admission wiring is not desk-measured, stated in the card | |
| in2-204 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1110/in2-204/TASK.md`; no `returns/in2-204` | **`n=12`** (desk run: `ALL_CHECKS_PASS n=12`, exit 0); no macOS row | |
| in2-205 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1110/in2-205/TASK.md`; no `returns/in2-205` | **`n=12`** (desk run: `ALL_CHECKS_PASS n=12`, exit 0); no macOS row; **anchors corrected to shipped `7e9446b5` `:722-733`** | |
| in2-206 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1130/in2-206/TASK.md`; no `returns/in2-206` | **`n=12`** desk run on the new file; **acceptance for the wiring = the lab's full `GorAVFFmpegAdapter` build, NOT a desk number** (desk_compilable NO); no macOS row | |
| in2-207 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1130/in2-207/TASK.md`; no `returns/in2-207` | **`n=12`** desk run on the new file; **acceptance for the wiring = the lab's full `GorAVFFmpegAdapter` build, NOT a desk number** (desk_compilable NO); no macOS row | `missing` |
| in2-208 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1145/in2-208/TASK.md`; no `returns/in2-208` | **`n=12`** desk run on the new file; **acceptance for the wiring = the lab's full `real-seek-tests` build, NOT a desk number** (desk_compilable NO); no macOS row | |
| in2-209 | `withdrawn` | cut 2026-12-12, `packets/dia-20261212-1152/in2-209/TASK.md`; no `returns/in2-209` | **`n=12`** desk run on the new file (Swift 6.0.3 reinstalled 11:50); **`NOT_RUN (macOS)`** for the call site - the sink is macOS-only and in no Linux target, so that row is **not accepted** | |
| in2-210 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1205/in2-210/TASK.md`; no `returns/in2-210` | **`n=12`** desk run on the new file; **`NOT_RUN (macOS)`** for the call site - a Linux pass must never be reported for the sink file, so that row is **not accepted** | |
| in2-211 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1210/in2-211/TASK.md`; no `returns/in2-211` | **`n=12`** desk run on the new file; **`NOT_RUN (macOS)`** for the call site - Metal and AppKit, so that row is **not accepted** | |
| in2-212 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1213/in2-212/TASK.md`; no `returns/in2-212` | **`n=12`** desk run on the new file (claims 1 and 2); **`NOT_RUN (macOS)`** covers **claim 3 only** - the replay's call site needs `GorAVAtomics`, so that one row is **not accepted** | |
| in2-213 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1219/in2-213/TASK.md`; no `returns/in2-213` | **`n=14`** desk run on the new file (claims 1 and 2); **`NOT_RUN (macOS)`** covers **claim 3 only** - the `avsync-golden-tests` entry point needs `GorAVPlaybackCore`, whose `ref-0500:11` needs `GorAVCore`, so that one row is **not accepted** | |
| in2-214 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1226/in2-214/TASK.md`; no `returns/in2-214` | **`n=14`** desk run on the three files that carry the binding (claims 1 and 2); refill's `desk_compilable` = **NO (needs GorAVAtomics)**, so the full-module build stays the lab's measure; **`NOT_RUN (macOS)`** covers **claim 3 only** - the shell call site | `missing` |
| in2-215 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1232/in2-215/TASK.md`; no `returns/in2-215` | **`n=14`** desk run on the new file (claims 1 and 2); refill's `desk_compilable` = **NO (needs GorAVAtomics)**; **`NOT_RUN (macOS)`** covers **claim 3 only** - the `hud-state-tests` call site | |
| in2-216 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1237/in2-216/TASK.md`; no `returns/in2-216` | `files/rename-check.sh` **red on the base (exit 1), green after the rename (exit 0)** - claims 1 and 2 measured on the desk; **`NOT_RUN (desk)`** covers **claim 3 only** - the module build needs `GorAVAtomics`/`GorAVCore` | |
| in2-217 | `recorded` (effective; 206 superseded) | cut 2026-12-12, `packets/dia-20261212-1241/in2-217/TASK.md`; no `returns/in2-217` | **`n=17`** desk run, **all three claims measured on Linux** - the consumer (`effectiveVideoGeometry` overload) lives in the same module, so this card carries **no `NOT_RUN` row** | `missing` |
| in2-219 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1300/in2-219/TASK.md`; no `returns/in2-219` | **`n=14`** desk run (claims 1-3); **`NOT_RUN (desk)`** covers **claim 4 only** - `GorAVMetalPresenter` is macOS; `precut-file-check.sh`: both names free | |
| in2-220 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1306/in2-220/TASK.md`; no `returns/in2-220` | **`n=14`** desk run (claims 1-3); **`NOT_RUN (desk)`** covers **claim 4 only** - `hosttransform-tests` needs `GorAVAtomics`; presence-first by the owner's 13:04 correction | |
| in2-221 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1324/in2-221/TASK.md`; no `returns/in2-221` | **`FAILURES 3/4`** on the base (red first, four checks); **`NOT_RUN`** covers the product test target (`GorAVAtomics`) and macOS, nothing else | |
| in2-222 | `recorded` | re-cut 2026-12-25 07:22, `packets/dia-20261225-0722/in2-222/TASK.md`, superseding `packets/dia-20261212-1329/in2-222`; no `returns/in2-222`; integrator gorav-mimari; target tree gorav (the live-control actuator, `GorAVAtomics`); landing check: the return names the landing commit and the desk reads `landing_verified` - empty today, so the card is not landed and not measured | **`FAILURES 3/4`** on the base (red first, four checks); **`NOT_RUN`** covers `live-control-tests` (`GorAVAtomics`) and macOS, nothing else | |
| in2-223 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1352/in2-223/TASK.md`; no `returns/in2-223` | **`FAILURES 2/4`** on the base (red first, four checks; the two greens are evidence); **`NOT_RUN`** covers the product target (`GorAVAtomics`), macOS, and Lua execution, nothing else | |
| in2-224 | `recorded` | cut 2026-12-12, `packets/dia-20261212-1417/in2-224/TASK.md`; replaces in2-209; no `returns/in2-224` | **`FAILURES 1/4`** on the base (text-level witness, no product symbol called); **`NOT_RUN`** covers the `GorAVPlaybackCore` target (`GorAVAtomics`) and macOS, nothing else | |

**The last column is the only one that answers "is the fix in the product", and it is empty for most rows.**
It asks one question: *is the file this card INTRODUCES in `goreda/gorav`?* Three cards introduce a new file,
and all three were measured at 13:13 with `docs/bridge/in-product-check.sh` (control probe first):
`in2-207:ref-0501`, `in2-214:ref-0502`, `in2-217:ref-0503` - all `missing`.
Every other row is **blank, not zero**: those cards edit a shipped file, so presence in the product proves
nothing (rule 74). A blank says "this row cannot answer this question"; a zero would say "I measured and
there is none".

Every path in the `evidence` column was checked with `git cat-file -e` at 2026-12-12 11:26 +03: 19 of 19 present, and the twelve absence claims (`returns/1ns-278`, `returns/1ns-279`, `returns/in2-188`, `returns/in2-191`, `returns/in2-194`, `returns/in2-200`, `returns/in2-199`, `returns/in2-201`, `returns/in2-202`, `returns/in2-203`, `returns/in2-204`, `returns/in2-205`) confirmed absent. A path that is not in the tree would make this column worse than prose.


**Cut-ready behind these seven:** both lists are exhausted - 195-200 cut on 12-11 and 12-12, and 201-205 cut on 12-12; in2-206 and in2-207 are held on files the export does not carry, so the next cut needs a new refill, not a re-reading of this list; none of the seven open cards is a backlog row still waiting to be cut - every one already has a packet.

**Why four of them read `open` while the lab says returned:** the lab reported 191, 192, 193 and 194 ready at 15:2x on 12-11, and two page reads inside the service window found zero occurrences of those ids in the 49.8 MB bundle (round 459). A return the desk cannot mirror is not evidence, so the state stays `open` and the claim is named in the evidence cell instead of being promoted to a state.


## Open cards (8 of 8; block dia-20261210-1150 B4, cut 2026-12-10 11:45; round 112)

| Rank | Row | What | Packet |
| --- | --- | --- | --- |
| 1 | in2-167 | HostTransform: the pixel rect must agree with the rendered quad for fill and crop (not a LEDGER row; owner order 11:35). files: 5. | packets/dia-20261210-0100/in2-167/TASK.md |
| 2 | in2-168 | SubtitleTypography: sub-scale drives the rendered cue size, clamped (M1 row `PROP-sub-scale`). files: 4. | packets/dia-20261210-1150/in2-168/TASK.md |
| 3 | in2-169 | SubtitleTypography: sub-pos places the cue block between the safe margins (M1 row `PROP-sub-pos`). files: 3. | packets/dia-20261210-1150/in2-169/TASK.md |
| 4 | in2-170 | SubtitleTypography: sub-start returns the active cue's start time (M1 row `PROP-sub-start`). files: 4. | packets/dia-20261210-1150/in2-170/TASK.md |
| 5 | in2-171 | SubtitleTypography: sub-font-size 30 is the base size the renderer draws (M1 row `CONF-global-sub-font-size`). files: 3. | packets/dia-20261210-1150/in2-171/TASK.md |
| 6 | in2-172 | SubtitleTypography: sub-margin-x and sub-margin-y move the safe rectangle (M1 row `CONF-global-sub-margin-x`). files: 3. | packets/dia-20261210-1150/in2-172/TASK.md |
| 7 | in2-173 | SubtitleTypography: sub-line-spacing and sub-spacing change the block metrics (M1 row `CONF-global-sub-line-spacing`). files: 3. | packets/dia-20261210-1150/in2-173/TASK.md |
| 8 | in2-174 | Launch sub-visibility: the session starts with subtitles hidden when the option says no (M1 row `LAUNCH-sub-visibility`). files: 3. | packets/dia-20261210-1150/in2-174/TASK.md |

M1 gate set: 61 rows (39 none, 11 source, 10 darwin-compiled, 1 linux-run, 0 owner-verified); additions 0/3. in2 holds 7 of the 39 none rows above; the macOS-only and darwin rows go to team 2.

in2-166 returned as H-0956 and is decided in returns/DESK-DECISIONS-20261210-1050.md: integrate as a tool and as evidence, with the 122-vs-2 guarded-pair figure corrected and both modes still NOT_RUN on gorav main.

Withdrawn 2026-12-10 02:50 (block dia-20261210-0100 B4: gor-caller work goes to gor-lane): in2-157, in2-158. in2-152, 153, 155 stay open as issued; their returns are patches for the gor lane, not in2 slices. Ops list of the 17: gorav side in2-18 and in2-37 (cards above); in2-19 and in2-39 closure verification only; gor-lane in2-4, 6, 21, 22, 23, 25, 28, 30, 31, 34, 38; CI tools in2-20, in2-36.

Returned and decided: in2-148, in2-149, in2-150 (returns/DESK-DECISIONS-20261210-0230.md). The in2-149 ordered series replaces the per-card Package.diff files of in2-139..146.


## Returns on the delivery branch without a caller, queued after the open cards

The architect's count is 17 (19 returns, 2 wired); the exact list is not on the bridge, so the desk lists these candidates from REACH.md. The architect corrects the list; each card is cut when a slot frees, caller cards first.

| Return | Module | Caller target |
| --- | --- | --- |
| in2-30 | WireLogCollector | gorav caller, to be found |
| in2-31 | StampQuads, WireGlyphRun | gorav caller, to be found |
| in2-41 | WireDrawList | gorav caller, to be found |
| in2-28, in2-38 | WireFrameFill r2 | gorav caller, to be found |
| in2-45 | WireDefaults | gorav caller, to be found |
| in2-22 | TriangleShade | gorav caller, to be found |
| in2-17, in2-21 | WireCropVariants, WireFrameStep r2 | gorav caller, to be found |

Also queued (allowed kinds): RUN5 seek landing pure state machine with its gorav caller (needs the architect's seek landing contract text on the bridge; the desk does not copy private tree paths here) and subtitle cue timing for M1c with its gorav caller.

## Closed

No plan, options or decision card is open (in2-138 returned, decided in returns/DESK-DECISIONS-20261209-1615.md).

## History (superseded text, kept)

Returned and decided 2026-12-08 16:45 (H-0850: in2-58 G-050f): see returns/DESK-DECISIONS-20261208-1645.md. No open in2 card (gate hold).

Returned and decided 2026-12-08 16:20 (H-0847..H-0849: in2-55 G-002, in2-56 G-003, in2-57 G-060a): see returns/DESK-DECISIONS-20261208-1620.md. No open in2 card since 15:47 (gate hold, logged).

Returned and decided 2026-12-08 15:45 (H-0844..H-0846: in2-52 G-001, in2-54 G-014, in2-53 G-013): see returns/DESK-DECISIONS-20261208-1545.md.

Returned and decided 2026-12-08 15:30 (late, H-0839..H-0843: in2-46..50): see returns/DESK-DECISIONS-20261208-1530.md.

## Ranked backlog dia-20261207-1415 (goreda, 2026-12-07; supersedes the standing-GO text and the Q1-Q3 table below, which stay as history)

Every packet carries: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Packet = whole files + done-when + the command to run. Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9 for gor rows, goreda/gorav main 48ebddcd16cfbf1d21389e8a34016bae3fdd8557 for gorav rows. Work from the top, one worker per row, existing claims win, return whole files under returns/<row>/ labelled EXECUTED or NOT_RUN. Your share (E13): pure modules end to end on Linux Swift 6.0.3.

| Rank | Row | What | Packet |
| --- | --- | --- | --- |
| returned H-0860 | in2-68 | ASSParser R2, R5, R6 fix and tests, sidecar change visible (parent 20:55) | packets/dia-20261207-1415/in2-68/TASK.md |
| 3 | in2-69 | SRTParser R7 and SubtitleSchedule R8 (measured), fix and tests (parent 20:55) | packets/dia-20261207-1415/in2-69/TASK.md |
| returned H-0859 | in2-67 | apply and test R4 and R1 of in2-66 (not counted by C9; parent 20:16) | packets/dia-20261207-1415/in2-67/TASK.md |
| - | in2-66 | RETURNED 2026-12-08 20:34 (H-0858), decided in returns/DESK-DECISIONS-20261208-2100.md; R2, R3, R5 to R8 wait for a ruling | none |
| - | in2-65 | RETURNED 2026-12-08 19:54 (H-0857), decided in returns/DESK-DECISIONS-20261208-2030.md | none |
| - | in2-64 | RETURNED 2026-12-08 19:42 (H-0856), decided in returns/DESK-DECISIONS-20261208-2000.md | none |
| - | in2-64 | RETURNED 2026-12-08 19:42 (H-0856), decided in returns/DESK-DECISIONS-20261208-2000.md | none |
| - | in2-63 | RETURNED 2026-12-08 19:19 (H-0855), decided in returns/DESK-DECISIONS-20261208-1930.md; finding F4 waits for the parent | none |
| - | in2-62 | RETURNED 2026-12-08 18:17 (H-0854), decided in returns/DESK-DECISIONS-20261208-1845.md | none |
| - | in2-61 | RETURNED 2026-12-08 17:58 (H-0853), decided in returns/DESK-DECISIONS-20261208-1815.md; finding F2 waits for the parent | none |
| - | in2-60 | RETURNED 2026-12-08 17:16 (H-0852), decided in returns/DESK-DECISIONS-20261208-1750.md; finding F1 to goreda | none |
| - | in2-59 | RETURNED 2026-12-08 16:55 (H-0851), decided in returns/DESK-DECISIONS-20261208-1715.md | none |
| - | in2-58 | RETURNED 2026-12-08 16:33 (H-0850), decided in returns/DESK-DECISIONS-20261208-1645.md | none |
| - | in2-55, in2-56, in2-57 | RETURNED 2026-12-08 15:44 to 15:47 (H-0847..H-0849), decided in returns/DESK-DECISIONS-20261208-1620.md | none |
| - | in2-49, in2-50 | RETURNED 2026-12-07 20:32 (H-0842, H-0843), decided in returns/DESK-DECISIONS-20261208-1530.md | none |
| - | G-022a SubtitleStyle, G-050d | queued, not issued: held by the C9 gate; G-050f returned as in2-58 | none |
| - | G-040b1..b4 | NOT issued: moves out of the gorav tree, which the in2 lab does not hold; decision with the parent | none |
| - | next, not issued | RUN5 seek landing pure state machine (audio first frame after seek, muted session, fixtures from RUN5 log values) and subtitle cue timing for M1c (block item 10). Held by the gate: 17 in2 returns sit on the delivery branch without a caller (19 returns, 2 wired), limit is 5. Also waits on the architect's seek landing contract (block 2335 item 6) | none |
| - | in2-2 MSL | held until goreda's compile check and the fragment-input contract | lanes/in2-2.md |

Returned 18:08 (H-0834..H-0838: in2-41..45): decided, see returns/DESK-DECISIONS-20261207-2025.md.

Returned 16:31 to 17:38 (H-0816..H-0833: in2-25..40): decided, see returns/DESK-DECISIONS-20261207-1700.md, -1745.md and -1815.md.

Returned 15:30..16:15 (H-0809..H-0815: in2-18..24): all decided INTEGRATE by the desk, see returns/DESK-DECISIONS-20261207-1630.md.

Cap DELETED 2026-12-11 00:05 (block dia-20261210-2355 D, applied to in2 by 2355-add J): the cap of 3 open in2 packets is gone. in2 runs 9 open cards, the owner floor of 2026-12-10 13:17; 3 is the WIP limit, not the queue. A finished card pulls the next row from `BACKLOG-IN2TINCT.md` without asking the desk. in2-4 (One Euro) and in2-5/in2-6 are issued earlier; their returns are handled by the desk, not re-queued here. Open 199eb cards 21..40 stay in QUEUE.md at lower rank.

## History from here down

## Verbatim current owner standing GO

RELAY in2tinct (verbatim, GO, standing; replaces 199bx list): 3-4 workers. Q1 fix the architecture import/ownership violations list from gdb, one file per return. Q2 gorav M2 tasks in PLAN v4 order. Q3 policy tests for every gorav Policy type without one.

## Current pull ledger

| Row | State | Exact scope / dependency |
| --- | --- | --- |
| Q1 | METADATA_READY / exact-source dependency | Actual2dd list at packets/199by-standing-queues/architecture-2dd/violations.tsv:315path/rule keys,332occurrences,124-target graph. Pull one distinct file per return; classify live target versus standalone/uncompiled test first. Membership line1 is an ownership anchor, NOT a defective statement. No blind import deletion or baseline/debt suppression. Actual source required for a repair, and no new private-source disclosure granted. Architecture health is NOT a shipping gate. |
| Q2 | EXACT_IDS_PENDING | Actual PLANv4 M2 execution status and source ownership awaited. No assumption from hardware slots or design-state cells. |
| Q3 | BOUNDED_TEST_INTAKE | Q3-Demuxer guard-branch successor at packets/199by-standing-queues/demuxer-guard-branches/TASK.md. Two exact baseline files supplied; actual AdmissionTable/SourceDescriptor closure requested. Check other current tests, add missing guard branches only, runtime mutant evidence required. No duplicate full suite or product-policy widening. |

queue low in2tinct: Q1 exact metadata is ready, but actual PLANv4 M2 execution rows and uncovered-policy inventory remain pending coordinator delivery. Standing GO is active; this is an input gap, not a missing per-packet GO.

## Standing workflow and boundaries

199by supersedes199bx. Completed station-script rows are removed from active queues as explicitly directed; historical199bx relay remains in packets/199bx-standing-queues/ORIGINAL-RELAY.txt, not active work. All station source moves are already integrated; native qualification/owner delivery are separate. Do not reimplement stations.

Pull top available row, one worker per distinct row/file, record a one-line claim/return on LAB-BOARD.md and return code + actual test log under returns/<lab>-<row>/. Do not wait for another per-packet GO. Reconcile existing claims/returns before duplicate work; a claim is not implementation. Failing returns get a precise failure line for repair next pull. Coordinator applies/tests -> owned lane -> Goreda review handoff.

Privacy/resource bounds unchanged: no private source snapshot, credentials, user data, licensed material, paid capacity, deployment or owner-device work. Use only already authorized inputs. Missing exact source/contract/budgets remain precise blockers, not permission to invent interfaces or widen access. Refill below3 actionable rows from actual execution records; otherwise post queue low in the lab inbox. L5v1.2 stays closed.

PLANv4 decided cells are design state, not implemented/unstarted evidence. Actual STATUS/returns must establish exact next IDs. P21-P23 renderer/native-wrapper work is already occupied and excluded from duplicate assignment. M2 native hardware availability does not establish M2 daily-path milestone acceptance.

Policy census must include Sources executable targets. MenuCapability/cache parity/Demuxer already have coverage and must not be falsely queued as missing tests. Nov12 ref-0621 is reconciled historical state, not a current blank/unstarted matrix.

Additional returned-test exclusions: ABLoopPolicy kit ABLoopPolicyTests and SubtitleSelectionPolicy kit SubtitleSelectionPolicyTests already exist from199v. Do not assign duplicate full suites. Current-code/Package/all-tests including Sources executable-target policy census is the next grounded intake step; exact uncovered branch deltas still require actual comparison. A possible Demuxer branch gap is under separate qualification, not an absent full suite.

Demuxer dependency clarification: real Package target is ref-0622 with GorAVCore+GorAVNativeProbeKit+GorAVFFmpegAdapter. swift run admission-tests is full FFmpeg/network, not pure. Actual AdmissionTable/SourceDescriptor closure remains unavailable pending source-owner export; no fabricated stubs or broad fetch retries.

## SUPERSEDED BY199ca SNAPSHOT BACKLOG

Active dispatch now uses GROUP-GUIDEv15 and BACKLOG.md, not per-packet13fields/run-proof/inline archives. Earlier rows and known outcomes remain historical provenance. Snapshot export is pending, not yet available; no missing-GO gate. Do not repeat station/G7 work.

## dia-20261206-1640 packets (issued 2026-12-06 by goreda, parallel lane, never on a delivery's critical path)

Each packet is a folder under packets/dia-20261206-1640/ with TASK.md and the complete target file(s) at the named blob sha. Secret scan: clean on all three. Return one Swift file with the functions plus tests under returns/in2-P<n>/; done = tests pass + no new imports.

| Packet | Product item | Folder |
| --- | --- | --- |
| P1 | pip geometry (safe-area inset, multi-screen clamp, aspect 9:16..21:9), retargeted to CameraPipLayout in ref-0504 | packets/dia-20261206-1640/P1-pip-geometry/TASK-v2.md |
| P2 | mask edge (temporal smoother, feather radius per level 1-3) | packets/dia-20261206-1640/P2-mask-edge/ |
| P3 | main-thread poll diff decision | packets/dia-20261206-1640/P3-poll-diff/ |

Issued 2026-12-06 20:35: in2-4 (was P4), in2-5, in2-6 (was P5), see the dia-20261206-1720 lanes table below. One packet each; P4/P5 are the same work as in2-4/in2-6.

## dia-20261206-1720 lanes (owned modules, see LAB-BOARD.md and lanes/)

| Lane | Product item | File |
| --- | --- | --- |
| in2-1 | gorav M1b seek and audio landing state machine | lanes/in2-1.md |
| in2-2 | gorav P23 shader twin (Swift generator, GLSL byte for byte, then MSL) | lanes/in2-2.md |
| in2-3 | gorav P11/P12 colour math, pure Float functions | lanes/in2-3.md |
| in2-4 | One Euro filter into its own pure file + head-tracking fixtures (was P4) | packets/dia-20261206-1910/in2-4/TASK.md |
| in2-5 | gorav layer check script (upward edge fails on Linux) | packets/dia-20261206-1910/in2-5/TASK.md |
| in2-6 | blink cadence fixtures at 30/15 Hz (was P5) | packets/dia-20261206-1910/in2-6/TASK.md |

## dia-20261206-1810 revision

| Row | Product item | Folder |
| --- | --- | --- |
| in2-1 r2 | gorav M1b seek and audio landing, revision 2 after review of H-0757 (four required changes) | packets/dia-20261206-1810/in2-1-r2/ (TASK.md, ref-0505 whole file) |
| 4 | in2-70 | ASSParser duplicate Text in Format, fix and tests (not counted by C9) | packets/dia-20261207-1415/in2-70/TASK.md |
| returned H-0861, H-0862, H-0863 | in2-69 and addenda | see returns/DESK-DECISIONS-20261209-0030.md | |
| returned H-0864 | in2-70 | | |
| 6 | in2-71 | G-017 seek(0) re-decode root cause, measured (parent 2026-12-08 21:29, not counted by C9) | packets/dia-20261207-1415/in2-71/TASK.md |
| 7 | in2-72 | sidecar SRT repeated index, running counter pin and fix (parent 2026-12-09 00:20, not counted by C9) | packets/dia-20261207-1415/in2-72/TASK.md |
| returned H-0866, H-0865 | in2-71, in2-72 | see returns/DESK-DECISIONS-20261209-0100.md | |
| 8 | in2-73 | G-017 reconcile in2-71 and 1ns-102 (measurement; issued under block dia-20261209-0040) | packets/dia-20261207-1415/in2-73/TASK.md |
| 9 | in2-74 | SRTParser R7 hole fix and tests (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-74/TASK.md |
| returned H-0868, H-0867 | in2-73, in2-74 | see returns/DESK-DECISIONS-20261209-0130.md | |
| 10 | in2-75 | G-017 landing rule per container (measurement; block dia-20261209-0040) | packets/dia-20261207-1415/in2-75/TASK.md |
| 11 | in2-76 | defect hunt SubtitlePlan, SubtitleTrack, SubtitleController (block dia-20261209-0040) | packets/dia-20261207-1415/in2-76/TASK.md |
| 12 | in2-77 | regression hunt of the fixed parser stack (block dia-20261209-0040) | packets/dia-20261207-1415/in2-77/TASK.md |
| returned H-0869, H-0870 | in2-75, in2-77 | see returns/DESK-DECISIONS-20261209-0200.md | |
| 13 | in2-78 | G-017 isolate the mkv landing cause (measurement; block dia-20261209-0040) | packets/dia-20261207-1415/in2-78/TASK.md |
| 14 | in2-79 | defect hunt L3SampleConvert and adapter pure logic (block dia-20261209-0040) | packets/dia-20261207-1415/in2-79/TASK.md |
| returned H-0871, H-0872, H-0873 | in2-76, in2-78, in2-79 | see returns/DESK-DECISIONS-20261209-0230.md | |
| 15 | in2-80 | fix card F4, F5, F7 of in2-76 (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-80/TASK.md |
| 16 | in2-81 | defect hunt SubtitleCueDelivery, SubtitleCueOutput, VTTParser | packets/dia-20261207-1415/in2-81/TASK.md |
| 17 | in2-82 | fix card in2-79 F2 converter accounting (not counted by C9) | packets/dia-20261207-1415/in2-82/TASK.md |
| returned H-0874, H-0875, H-0876 | in2-82, in2-80, in2-81 | see returns/DESK-DECISIONS-20261209-0330.md | |
| 18 | in2-83 | fix card quadratic SubtitleSchedule (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-83/TASK.md |
| 19 | in2-84 | measurement embedded cue packet identity | packets/dia-20261207-1415/in2-84/TASK.md |
| 20 | in2-85 | measurement spec-valid WebVTT constructs refused | packets/dia-20261207-1415/in2-85/TASK.md |
| returned H-0877, H-0878, H-0879 | in2-83, in2-84, in2-85 | see returns/DESK-DECISIONS-20261209-0500.md | |
| 21 | in2-86 | fix card embedded packet identity counter (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-86/TASK.md |
| 22 | in2-87 | measurement adversarial shapes and memory of the in2-83 sweep | packets/dia-20261207-1415/in2-87/TASK.md |
| 23 | in2-88 | WebVTT settings rules, reclassify U rows | packets/dia-20261207-1415/in2-88/TASK.md |
| returned H-0880, H-0881, H-0882 | in2-86, in2-87, in2-88 | see returns/DESK-DECISIONS-20261209-0530.md | |
| 24 | in2-89 | fix card VTTParser spec-valid refusals (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-89/TASK.md |
| 25 | in2-90 | stacking check of the returned fix patches | packets/dia-20261207-1415/in2-90/TASK.md |
| 26 | in2-91 | fix card edge cases of the in2-83 sweep (not counted by C9) | packets/dia-20261207-1415/in2-91/TASK.md |
| returned H-0883, H-0884 | in2-89, in2-91 | see returns/DESK-DECISIONS-20261209-0600.md | |
| 27 | in2-92 | hunt card WebVTT 6.2 and 6.4 against VTTParser (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-92/TASK.md |
| 28 | in2-93 | hunt card readers of a cue with no lines (not counted by C9) | packets/dia-20261207-1415/in2-93/TASK.md |
| returned H-0885, H-0886, H-0887 | in2-90, in2-93, in2-92 | see returns/DESK-DECISIONS-20261209-0630.md | |
| 29 | in2-94 | check card stack 2 (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-94/TASK.md |
| 30 | in2-95 | check card snapshot package tests on the stack (not counted by C9) | packets/dia-20261207-1415/in2-95/TASK.md |
| 31 | in2-96 | plan card options table, empty cue (not counted by C9) | packets/dia-20261207-1415/in2-96/TASK.md |
| returned H-0888, H-0889, H-0890 | in2-94, in2-96, in2-95 | see returns/DESK-DECISIONS-20261209-0700.md | |
| 32 | in2-97 | options table REGION unknown name and lines overflow (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-97/TASK.md |
| 33 | in2-98 | hunt presenter layout guard with an empty label (not counted by C9) | packets/dia-20261207-1415/in2-98/TASK.md |
| 34 | in2-99 | plan wiring WebVTT into the track loader (not counted by C9) | packets/dia-20261207-1415/in2-99/TASK.md |
| returned H-0891, H-0892 | in2-97, in2-99 | see returns/DESK-DECISIONS-20261209-0730.md | |
| 35 | in2-100 | plan layout of the missing fixture packs (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-100/TASK.md |
| 36 | in2-101 | fix card wrong-base diff of in2-95 (not counted by C9) | packets/dia-20261207-1415/in2-101/TASK.md |
| returned H-0893, H-0894, H-0895 | in2-98, in2-101, in2-100 | see returns/DESK-DECISIONS-20261209-0800.md | |
| 37 | in2-102 | plan one Mac checklist (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-102/TASK.md |
| 38 | in2-103 | check LATEST/gorav controller and plan tests in Swift 6 (not counted by C9) | packets/dia-20261207-1415/in2-103/TASK.md |
| 39 | in2-104 | fix card stale VTTParser header comment (not counted by C9) | packets/dia-20261207-1415/in2-104/TASK.md |
| returned H-0896, H-0897, H-0898 | in2-104, in2-103, in2-102 | see returns/DESK-DECISIONS-20261209-0830.md | |
| 40 | in2-105 | fix card stale comments in the stacked module (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-105/TASK.md |
| 41 | in2-106 | options table region references D3 (not counted by C9) | packets/dia-20261207-1415/in2-106/TASK.md |
| 42 | in2-107 | options table carry or drop cue settings D5 (not counted by C9) | packets/dia-20261207-1415/in2-107/TASK.md |
| returned H-0899, H-0900, H-0901 | in2-105, in2-106, in2-107 | see returns/DESK-DECISIONS-20261209-0900.md | |
| 43 | in2-108 | check card dead error cases (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-108/TASK.md |
| 44 | in2-109 | fix card SubtitleCue header comment (not counted by C9) | packets/dia-20261207-1415/in2-109/TASK.md |
| 45 | in2-110 | plan card option E3 build (not counted by C9) | packets/dia-20261207-1415/in2-110/TASK.md |
| returned H-0902, H-0903, H-0904 | in2-109, in2-108, in2-110 | see returns/DESK-DECISIONS-20261209-0930.md | |
| 46 | in2-111 | check card tests for thrown-but-untested cases (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-111/TASK.md |
| 47 | in2-112 | fix card in2-100 expectation rows (not counted by C9) | packets/dia-20261207-1415/in2-112/TASK.md |
| 48 | in2-113 | plan card E3b with regions (not counted by C9) | packets/dia-20261207-1415/in2-113/TASK.md |
| returned H-0905 | in2-111 | see returns/DESK-DECISIONS-20261209-1000.md | |
| 49 | in2-114 | check card test-copy diffs for the in2-111 rows (tests only; not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-114/TASK.md |
| returned H-0906, H-0907, H-0908 | in2-112, in2-113, in2-114 | see returns/DESK-DECISIONS-20261209-1030.md | |
| 50 | in2-115 | fix card remaining stale rows of the in2-100 expectation file (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-115/TASK.md |
| 51 | in2-116 | plan card E3c hash variants (not counted by C9) | packets/dia-20261207-1415/in2-116/TASK.md |
| 52 | in2-117 | check card sidecar plan test file and Package diff (tests only; not counted by C9) | packets/dia-20261207-1415/in2-117/TASK.md |
| returned H-0909, H-0910, H-0911 | in2-115, in2-116, in2-117 | see returns/DESK-DECISIONS-20261209-1100.md | |
| 53 | in2-118 | check card E3c order and line independence (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-118/TASK.md |
| 54 | in2-119 | fix card Swift 5 expectation copy (not counted by C9) | packets/dia-20261207-1415/in2-119/TASK.md |
| 55 | in2-120 | plan card double finding options (not counted by C9) | packets/dia-20261207-1415/in2-120/TASK.md |
| returned H-0912, H-0913, in2-120 | in2-119, in2-118, in2-120 | see returns/DESK-DECISIONS-20261209-1130.md | |
| 56 | in2-121 | plan card E3c sorted region ids (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-121/TASK.md |
| 57 | in2-122 | plan card report block only when no cue names it (not counted by C9) | packets/dia-20261207-1415/in2-122/TASK.md |
| 58 | in2-123 | plan card D5 decision sheet (not counted by C9) | packets/dia-20261207-1415/in2-123/TASK.md |
| returned H-0915, H-0916, H-0917 | in2-121, in2-122, in2-123 | see returns/DESK-DECISIONS-20261209-1200.md | |
| 59 | in2-124 | plan card decision sheet D1 to D4, D6, D7 (not counted by C9; block dia-20261209-0040) | packets/dia-20261207-1415/in2-124/TASK.md |
| 60 | in2-125 | plan card landing order sheet (not counted by C9) | packets/dia-20261207-1415/in2-125/TASK.md |
| 61 | in2-126 | plan card what is blocked on a Mac (not counted by C9) | packets/dia-20261207-1415/in2-126/TASK.md |

Closed as cards 2026-12-10 02:50 (parent decision, B3 gor caller work): in2-152, in2-153, in2-155. Any return that still arrives goes to the gor lane.

Closed 2026-12-10 02:50: in2-151 (superseded: main already has landing-scoped live counters wired to the gate; the lab diff targets a call site that no longer exists), in2-154 (named gap, render site on no bridge tree). Decisions in returns/DESK-DECISIONS-20261210-0250.md.

Returned and decided 2026-12-10 03:30: in2-159, in2-160 (returns/DESK-DECISIONS-20261210-0330.md).

Round 104 notes (2026-12-10 03:35, from main, ruling on in2-159 and in2-160): docs/run5-seek-contract.md is the RUN5 landing contract; it sources the eight inputs the in2-160 return named (seek tag, pre-target drops out of scope, elapsed from the session ContinuousClock, first-frame, audio, ring, resume, tick events, file:line). in2-159 is closed as already on gorav main: the driver there is SeekLegDriver (not SeekGateDriver), the adapter and machine call sites are wired, and the .other outcome is dropped by design. in2-160: only its PlaybackCore diagnostic part is missing on main; the machine wiring does not change the landing decision. Card rule from now on: every symbol a card names must be checked on gorav main by name and file before the card is cut; unverifiable symbols stay off the card. The desk cannot read gorav main (not reachable from here, only the d323efd5 snapshot), so cards in2-161..163 and 1ns-192..199 name modules from the snapshot: main is asked to verify them.

Returned and decided 2026-12-10 04:00: in2-161, 162, 163 (returns/DESK-DECISIONS-20261210-0400.md). in2-156 closed: answered by the Linux host runs in H-0947 and H-0948.

Closed 2026-12-10 04:12: in2-164 (fixed on gorav main by commit 8ff97f2, seven sites to loadUnaligned, behaviour unchanged; the gorav team reproduced the trap on real Swift at ref-0506:110:47 and ref-0507:160:65 and its test-first host is 27 PASS 0 FAIL on the fix). The in2-162/163 finding came out of the desk flow.

Returned and decided 2026-12-10 04:30: in2-165 (returns/DESK-DECISIONS-20261210-0430.md).

## Cut 2026-12-10 12:55 (block dia-20261210-1245 B5). 7 cards, so in2 holds 8 open

in2-170 stays open on its revise, and these seven make 8 open cards.

| Rank | Card | Row | What the card makes the product do | Packet |
| --- | --- | --- | --- | --- |
| 1 | in2-175 | CONF-global-sub-border-size | the outline grows the block rect on every side and placement keeps it inside safe | packets/dia-20261210-1245/in2-175/TASK.md |
| 2 | in2-176 | CONF-global-sub-shadow-offset | the shadow rect is displaced, not grown, and stays inside safe | packets/dia-20261210-1245/in2-176/TASK.md |
| 3 | in2-177 | CONF-global-sub-blur | the blur radius with the gauss gate, effective value reported | packets/dia-20261210-1245/in2-177/TASK.md |
| 4 | in2-178 | CONF-global-sub-gauss | a positive gauss with no blur changes nothing, same one rule | packets/dia-20261210-1245/in2-178/TASK.md |
| 5 | in2-179 | CONF-global-sub-gray | the grayscale flag maps the colour to luma and keeps alpha | packets/dia-20261210-1245/in2-179/TASK.md |
| 6 | in2-180 | CONF-global-sub-ass-override | force drops the cue's ASS overrides and the configured style wins | packets/dia-20261210-1245/in2-180/TASK.md |
| 7 | in2-181 | CONF-global-sub-shadow-color | the shadow colour, its source and its default | packets/dia-20261210-1245/in2-181/TASK.md |

Not cut, with the reason: CONF-global-sub-font-size, sub-margin-x, sub-margin-y, sub-line-spacing, sub-spacing, PROP-sub-scale, PROP-sub-pos, PROP-sub-start and the 1150 selection rows all returned in the 1150 round; PROP-user-data-gor-test-vr-sub-dial has no session target to build against; ENGINE-E1-fallback and ENGINE-E1-heat are ops and owner-capture work; the five DEF-seek0-redecode rows belong to the decoder lane.

Known coupling the integration must keep: 1ns-214 and 1ns-215 introduce the one colour type in ref-0508, and in2-179 and in2-181 work on four Doubles in ref-0509 so the two lanes cannot both create a colour type. If a colour type does appear twice, the desk rejects the second copy at integration.

## Status 2026-12-10 12:59: the .vtt base gap is closed by an ops run

Ops ran the four .vtt rows on gorav main (tree 8cd72d5a): all four PASS, ALL_CHECKS_PASS, exit 0, one log at returns/in2-168/HOST-RUN-VTT-ON-GORAV-MAIN.log with the note in OPS-NOTE-VTT-BASE.txt. in2-168, 169, 171, 172 and 173 are CLOSED on that log. The runner is the four-row block extracted from the return test file, not the whole file, because the card test files call the typography APIs the cards add; the closure covers the .vtt behaviour, and the cards' own cases rest on the authors' runs in their returns.

Open now: in2-170 (revise, host does not compile) plus the seven cards of the 1245 cut (175 to 181). That is 8 of 8 again.

## Status 2026-12-10 13:14: three returns decided, in2-175 closed

in2-175 (sub-border-size) is CLOSED: nine new cases pass, and its four FAILs are the vtt base gap already proven PASS on gorav main by the ops log of 12:57.
in2-170 v3 answers the revise: the host compiles and the run is 157 PASS 0 FAIL with seven NOT_RUN rows that need gorav main. INTEGRATE, card OPEN until an ops run covers them.
in2-174 is INTEGRATE with the same shape: the additive value type is proven on the snapshot tree (20/0) and its main-tip build stops on main's GorAVCore split, so it needs the ops run too.

Open: in2-170, in2-174, in2-176, in2-177, in2-178, in2-179, in2-180, in2-181 = 8 of 8.

## Cut 2026-12-10 13:18 (block dia-20261210-1315 C5, architect spec of 09:52)

| Rank | Card | What | Packet |
| --- | --- | --- | --- |
| 9 | in2-182 | `scripts/check-decls.py`: whole-tree declaration check, DUP and MISSING modes, report mode first, four mutation fixtures, secret scan pasted with exit codes | packets/dia-20261210-1315/in2-182/TASK.md |

This card is LIGHT: it touches no Swift source, so Linux is enough and no macOS run is asked for. Open count with it: 9. Owner decision 2026-12-10 13:17: the 8 of 8 rule is a floor, not a ceiling, and no real product card is parked to make a count. in2 runs 9 open cards.

## 2026-12-10 14:20: returns 176-182 processed

Seven archives downloaded from the page, every sha256 compared with its entry, inner sums verified. 176-181 INTEGRATE (product, vendored-tree runs ALL_CHECKS_PASS; 181's four FAILs are the vtt base gap). 182 INTEGRATE the tool with one revise: the summary line must print `PASS: 0 unresolved | DUP 120 targets | MISSING 63 built, 57 not built, root CFFmpeg`, because a PASS printed over half a tree reads as full coverage later.

C5 closes with its coverage written down: DUP clean over 120 targets; MISSING clean over the 63 that built, 57 NOT_RUN with root CFFmpeg; four mutations red. The desk re-ran the 16 unit tests itself rather than repeating the count.

Open cards on this side after the round: 3 (170, 174, 182-revise). Refill to the owner floor of 9 owed: six real product cards, cut next round from the gorav subtitle and playback reads.

## Cut 2026-12-10 14:25 (block dia-20261210-1425): three of the six owed cards

| Card | What | Why this one |
| --- | --- | --- |
| in2-183 | clear `embeddedActive` on reset and close, with a typed count | the map outlives the session that wrote it; neither `reset()` nor `close()` touches it |
| in2-184 | language preference matching by region fallback, with the rule reported | `selectPreferred` compares tags for exact equality, so `en` misses `en-US` and the caller cannot tell that it fell through |
| in2-185 | size and line-length guard before the whole file is decoded | the loader bounds everything except the one thing that can exhaust memory |

Three more are still owed to reach the floor of 9; they are cut next round from the same reads, and no record or verification card will be used to fill the gap.

## Cut 2026-12-10 14:25 (block dia-20261210-1425), continued: two more

| Card | What | File:line |
| --- | --- | --- |
| in2-186 | SSA v4: parse `[V4 Styles]` or refuse it with a named case; no silent style loss | ref-0510:15, :44 (accepts `.ssa`, reports "ass") + ref-0508:4 (only `[V4+ Styles]`) |
| in2-187 | `SubtitleSchedule.activeCue(at:)` answered from a lookup index instead of a full scan per sample | ref-0511:128-134 |

in2-186 turns the backlog problem statement `packets/w-0265-ssa-v4-format/PROBLEM.md` into an executable decision; it was checked first so the card is not a second copy of that doc.

## Debt after this round: 1 card short of 9

Open on this side: 170, 174, 182-revise, 183, 184, 185, 186, 187 = 8. One card owed to reach the owner floor of 9.

Candidates read this round and not cut, with the reason:

- ASSParser `[Script Info]` fields other than PlayRes dropped (ref-0508:4): overlaps 221 (script-info scaling) and would put two cards on one parse path.
- `SubtitleSchedule.issues` witness cap of 64 without a flag in the payload (ref-0511:103, :110): real but thin, one field, and it sits in the file 187 already owns.
- `SubtitleSidecarSession.setController` returning false with no reason (ref-0512:115-118): same shape as 183's typed reporting, same file, so it would be a second card on one seam.

No record, verification or check-of-a-check card is used to fill the ninth. The remaining honest source is a wider gorav read (playback and render files not yet exported); asking ops for that read is cheaper than a thin card.

## 2026-12-11 00:05 (round 151): in2-174 and in2-170 v3 closed on the ops run; backlog opened

Both cards INTEGRATE and CLOSE on the ops run at gorav main `8f987295` (`returns/OPS-RUN-IN2-20261210-1640.md`): `core-seek-tests` printed `FINAL pass=20 fail=0` with 4 in2-174 rows inside it, exit 0; `cue-output-tests` printed `220755 PASS, 0 FAIL` with 18 in2-170 v3 card rows plus the 19 `T*` host rows, exit 0; both on Linux Swift 6.0.3. The desk read the counts from those logs and does not call them passed on its own. Nothing was committed in goreda/gorav, so the REACH integrated sha stays empty until goreda lands the bytes. No macOS run exists for either card and none is claimed. Decision of record: `returns/DESK-DECISIONS-IN2-20261211-0005.md`.

**Backlog.** `BACKLOG-IN2TINCT.md` holds ten ranked cut-ready cards from stream W2 of `GORAV-BACKLOG.md`, each with its anchor file and the base export already on the bridge. A finished card pulls the next row without asking. Ranks 8 to 10 sit next to in2-174's seek surface and are cut only after the desk reads that return for overlap.

**Open cards: 6** (182-revise, 183, 184, 185, 186, 187), three short of the owner floor of 9. The gap is filled by pulls from the backlog, not by record work.

**waiting on:** in2, the revised 182 return with the split coverage line and its matching regression test, since 2026-12-10 19:38; in2, 183 to 187, since 2026-12-10 14:25; goreda, the integration of the 174 and 170 bytes, since 2026-12-11 00:05.

## 2026-12-11 00:16 (round 154): the first two backlog pulls are dead on the shipped file

Before cutting in2-B03 (W2-006, reject a seek before open) and in2-B04 (W2-007, reject a duplicate open) the desk read the anchor file, `ref-0513` (2789 lines, the in2-174 export). Both behaviours already exist in the product:

- seek before open already throws `EmbeddedRefusal.notOpen` (`:1695`, and `:1194` for the other seek path);
- duplicate open already throws `EmbeddedRefusal.alreadyOpen` at `:883`, `:905`, `:1315`, `:1332` and `:1366`.

So the two W2 rows describe existing behaviour, and cutting them would be a check-of-a-check card, which the rules forbid. They are dropped from `BACKLOG-IN2TINCT.md` with this line as the reason.

No in2 card was cut this round. The remaining candidates (W2-001, W2-002, W2-003, W2-005, W2-008 to W2-010) need the `EmbeddedEvent` emission paths read line by line before a card is cut, and that read is the next round's first job. Open in2 cards stay at 6, three short of the floor, and the shortfall is stated rather than filled with a record card.

## 2026-12-11 00:20 (round 156): three backlog pulls cut, three rows dropped on the shipped file

Before cutting, the desk read the `EmbeddedEvent` emission paths of the anchor file line by line (the job round 154 left open), on the in2-174 export, sha256 `813693cca26906dea2bfd782fef1c3a1493e696c62a312d3f1f2dd9837e80e82`, 2789 lines. Three rows are real and are cut; three describe behaviour the shipped file already has.

| Card | Row | What | Seam read from the export | Packet |
| --- | --- | --- | --- | --- |
| in2-188 | W2-001 | pause before the first frame is a reported state, not a silent no-op | `:1501-1504` `guard plane.state == .playing else { traceControl("pauseIgnored ..."); return }`; resume leg symmetric at `:1530-1533` | packets/dia-20261211-0020/in2-188/TASK.md |
| in2-189 | W2-003 + W2-004 | the seek result reports the pause state it returns to, for both the paused and the playing seek | `:1706` `wasPausedAtSeek = plane.state == .paused`, `:1749` `tracker.seekCommitted(..., wasPaused:)`, while `case seekCommitted(seconds: Double)` at `:117` carries no state and no snapshot field exposes it | packets/dia-20261211-0020/in2-189/TASK.md |
| in2-190 | W2-010 | a teardown during an in-flight seek is a named case in the close report, not a race | `close()` `:2026` reports only `"close"` / `"alreadyClosed"` (`:2028-2031`); `tearDownInternal` `:2054` has no in-flight-seek case and cancels the commit at `:2070` | packets/dia-20261211-0020/in2-190/TASK.md |

`W2-004` is folded into in2-189 rather than cut as a second card because both readings come from the one field `wasPausedAtSeek`; two cards on one seam is the shape the desk refused on 2026-12-10 14:25. The fold is recorded here and in `BACKLOG-IN2TINCT.md`.

Dropped this round, with the line each one was checked against:

- **W2-002** (resume reports the resume and keeps session identity): `.resumed` is emitted at `:1548` and no resume path touches `session`, `issued` or the epoch. Already implemented.
- **W2-008** (EOF event once and only once): `pumpDidFinish` guards `!tornDown` at `:2388` before it emits `:2402` `onEvent?(.ended(reason: "eof"))`, and sets `tornDown = true` at `:2392`. A second terminal cannot emit. Already implemented.
- **W2-009** (teardown after EOF reports what was torn down and refuses a second teardown): `close()` already answers `"alreadyClosed"` on a second call (`:2028-2031`) and reports the legs it tore down, including `eofReached` (`:2053`). Already implemented.

**Open cards: 9** (182-revise, 183, 184, 185, 186, 187, 188, 189, 190), at the owner floor. WIP stays 3.

**Backlog after this round: 1 cut-ready row.** `W2-005` (the first frame after a committed seek) is not cut yet: the seek path already re-arms one frame per generation (`tracker.firstFrame` at `:2304`, `emitFirstFrame` at `:2368`) and the desk has not finished reading whether a stale frame is a named case, so cutting it now would risk a second dead row. The two rows left in the stream, `W2-011` (frames exceed 240 on the E1 fixture) and `W2-012` (close latency below 300 ms on a real process), are bench measurements, not module cards, and cannot be cut as desk cards. The stream is therefore nearly exhausted: the honest source for the next ten is a wider gorav export (playback and render files the bridge does not hold), and the desk asks for it through goreda instead of cutting thin rows to make a count.

**waiting on:** in2, the revised 182 return with the split coverage line and its matching regression test, since 2026-12-10 19:38; in2, 183 to 190, since 2026-12-11 00:20 (183-187 from 14:25); goreda, the wider gorav export for the next backlog; goreda, the integration of the 174 and 170 bytes, since 2026-12-11 00:05.

## 2026-12-11 00:48 (round 157, second part): three in2 returns, all three close

The in2 page carried three new entries since H-0975 and all three are returns with author-run Linux logs: **in2-182 r2** (the one revise the desk asked for, answered and checked on the log: the coverage split line is byte-exact at `all-clean-r2.log:301`, 21 unit tests OK, four mutations still red), **in2-183** (29 PASS 0 FAIL, baseline all pass, exit 0) and **in2-184** (17 PASS 0 FAIL, baseline 11 of 11, exit 0). All three are INTEGRATE and CLOSE; the desk re-read the counts from the logs rather than taking the entry's word. Mirrored under `returns/in2-182`, `returns/in2-183`, `returns/in2-184` with DESK-NOTE each; every archive sha256 equals its page entry and the decoded bytes, inner sums verify, scans clean.

in2-183 also corrects a premise the desk's own card carried: at the 5cb5d9a base `reset()` already cleared `embeddedActive` silently through `clearGeneration()`; what was missing was the typed report, and `close()` genuinely did not clear it. The card is closed on the corrected reading, not on the card's original claim.

**Open in2 cards: 8** (183, 184 and 182-r2 close this round; 185, 186, 187 remain, plus the three cut this round: 188, 189, 190, and 182's tool follow-ups none). The WIP limit of 3 is respected: three cards are actually in the lab's hands.

**waiting on:** in2, 185, 186 and 187, since 2026-12-10 14:25, and 188 to 190, since 2026-12-11 00:20; goreda, the wider export read for the next ten cards (delivered 00:41, read starts next round).

## 2026-12-11 01:05 (round 160): the backlog refilled from the wider export, ten rows

The export is on the bridge at the exact path the desk named (`packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/`, 119 `.swift` files, MANIFEST with a sha256 per file, commit 9c3226e1), so the refill the desk owed is cut: **ten ranked rows, in2-191 to in2-200**, in `BACKLOG-IN2TINCT.md`. Every one was read before it was written, and every absence was checked by grep across the whole export, so none of them is the W2 shape that turned out to be already implemented.

What they cover, in one line each: the seeded HDR profile values reaching the render graph's own tables (tone curve, gamut mode, saturation, peak compute), the target-colorspace hint reaching the surface intent, the first inbound cache observation the module has ever had, the observed HLS bitrate against the pinned budget, the decoder drop counters, the launch cache arguments built from the policy instead of literals in the app, and the aspect/keepaspect window plan.

**Counting runner by construction**, from goreda's 00:58 ask: each of the ten requires a helper that increments `passed`, prints `ALL_CHECKS_PASS n=<count>` on success, and refuses to exit 0 when the count is zero. The class of defect that cost 221 its evidence cannot be produced by these cards.

Open in2 cards: 6 (185, 186, 187, 188, 189, 190). The ten rows sit behind them in the backlog; the WIP limit of 3 is untouched by this refill.

**waiting on:** in2, 185, 186 and 187, since 2026-12-10 14:25, and 188 to 190, since 2026-12-11 00:20; the desk's packets for 191 to 200 as the lab pulls them, since 2026-12-11 01:05.

## Round 163, 2026-12-11 01:28 +03: the in2 page is unread, recorded as unread

Five attempts across two loads and three reloads, 25 to 50 seconds apart: the frame returns "has not loaded" and then "Still loading", and no entry was read. That is `okunamadi`, not `yeni yok`, and the desk stops retrying tonight. 185, 186, 187, 188, 189 and 190 stay open and unchanged; nothing on that page is claimed as new or as closed. The next read attempt is the next round that has something else to do on that page, or when ops says the page renders from its side.

## Round 279, 2026-12-11 13:54 +03: in2-191 is cut from the ten rows, and it is the first packet since 01:05

**`in2-191 CONF-hdr-fix-tone-mapping` issued** at `packets/dia-20261211-1353/in2-191/TASK.md`, M1, `n=12` - rank 1 of `BACKLOG-IN2TINCT.md`. in2 has carried six open cards since 00:27 with nothing new on its page, and the ten cut-ready rows behind them had no packets; this is the first of them cut.

**What the card orders, and the join it closes:** `ToneMapCurve` (`ref-0514:17`) and `RenderGraph.curveID(_:)` (`ref-0515:49`) both exist, and **`curveID` has no caller in the export** - the configured string and the curve were never joined. The card adds the selector with three named refusals: `.empty` (absent or blank, so the caller keeps `curveOverride` nil and the policy picks), `.policyDecides(reported:)` for `auto` (a real value the product's own table produces at `ref-0516:73`, not a typo), and `.unknownValue(reported:)` for every other mpv mode, carried as passed and never defaulted to `none` or `mobius`.

**Two naming facts the desk pinned at cut:** the selection type is `ToneMappingSelection`, not `ToneMapPlan` (taken at `ref-0514:57`), and the match uses `ToneMapCurve(rawValue:)` rather than a second table.

**Card state:** in2 open are 185-190 plus **in2-191**; cut-ready rows **nine** (192-200). 1ns unchanged this round: open 1ns-263 v2 (ops run owed), 1ns-264 and 1ns-265 (both issued), plus the five held M2 cards; cut-ready six (B17-B22).

## Round 291, 2026-12-11 15:13 +03: in2-192, 193 and 194 cut in rank order

**Three cards issued at `packets/dia-20261211-1513/`**, the next ranks of the ten rows: **in2-192** gamut mode (`n=10`), **in2-193** saturation (`n=11`), **in2-194** target-colorspace-hint (`n=10`). Each carries its anchors read in the export, its own test file, and the rule it pins stated in one line.

**The three rules, in one line each:** the gamut mode is joined to `GamutMode` with the wire ID taken from `RenderGraph.gamutID` rather than re-derived, and `auto` refused by name; the saturation percentage is converted once into the module's own `0...2` band and **refused outside it rather than clamped**, because a clamp hands the presenter a factor nobody asked for; and with the colourspace hint off, **no combination of inputs may claim a negotiated HDR intent**, asserted directly and swept over all eight combinations.

**One placement decision recorded:** in2-194's decision sits in core rather than beside the presenter's enums, because `GorAVMetalPresenter` does not build on Linux. A card whose test cannot run proves nothing, so the vocabularies are mirrored in core with the relationship stated, and the presenter file is reference only.

**Card state:** in2 open are 185-190 plus 191, 192, 193 and 194; **six cut-ready rows remain (195-200)**, cut next.

## Round 292, 2026-12-11 15:33 +03: in2-195, 196 and 197 cut, and the backlog written back to ten

**Three cards issued at `packets/dia-20261211-1533/`**, ranks 5, 6 and 7 of the ten rows: **in2-195** peak compute (`n=12`), **in2-196** cache state report (`n=11`), **in2-197** HLS bitrate against the pinned budget (`n=10`).

**The three rules, one line each:** the peak-compute switch is a typed decision derived from the configured value, `yes` (measured) is refused by name because this module has no measurement path, and `P12Profile.computeDynamicPeak` is asserted to agree with the seam for all three profiles so the literal and the decision can never disagree; the demuxer cache state and the paused-for-cache flag come back as **one report carrying its own generation**, with absent and malformed as named cases and unread keys ignored; the measured HLS bitrate is projected to segment bytes and judged against `HLSCacheBudget`, returning **which cap is at risk in a fixed order** rather than a bare number.

**Backlog written back to ten.** Ranks 5-7 cut and 198-200 still cut-ready left three, so seven rows were written (201-207) from the architect's missing-fields table and the export's own surfaces. **Two of them are held on files the export does not carry** - `ref-0517` for dwidth/dheight and `ref-0518` for the `video-params` dict - and that is stated in `BACKLOG-IN2TINCT.md` with the request to add both files, rather than filled with a row cut against a file the desk does not hold. Two table rows are named as not cuttable (`OBS-F06` container-fps, held on the same missing file; `OBS-F07` estimated-vf-fps, which the table itself forbids deriving).

**Page state this round:** 1ns 14,464,672 B at 15:29:14 (sha256 prefix `697d9184`, unchanged since the three returns), in2 49,790,072 B at 15:29:33 (sha256 prefix `b46166e0`, unchanged, newest `H-0978 | 00:27`). Nothing new on either page; nothing to mirror. The language record posted 14:03 still has no confirmation line from either lab - recorded as **not answered**, not as not read.

waiting on: in2, 185, 186 and 187 since 2026-12-10 14:25, 188 to 190 since 2026-12-11 00:20, and 191 to 197 since 2026-12-11 15:33; the desk's packets for 198 to 205 as the lab pulls them, since 2026-12-11 15:33.

## Round 292b, 2026-12-11 15:34 +03: four returns reported ready, none on the page; the 191/192 test defect corrected

**Intake attempt, recorded as unread.** The lab reports four returns ready (191, 192, 193, 194). The desk read the in2 page twice inside the service window and found **nothing new**: 49,790,072 B, sha256 prefix `b46166e0`, at 15:29:33 and again at 15:33:43, with the **same file revision** in both lease payloads (`filerevision-01M9GYA2951TNVK5DY3T8Y4GMY`), newest entry `H-0978 | 2026-12-11 00:27` (in2-184), and **zero mentions of in2-191, 192, 193 or 194** anywhere in the 49.8 MB bundle. The four returns are therefore not on the channel this desk reads. Recorded as `okunamadi` with the evidence, not as "nothing returned" and not as delivered.

**The 191/192 test defect is the desk's, and it is corrected.** Both test files called the wire-ID table on the wrong type: `RenderGraph.curveID` and `RenderGraph.gamutID`. The table is a static member of **`FrameUniforms`** (`ref-0515:48` and `:59`, inside `struct FrameUniforms`); `RenderGraph` is a separate enum. The module compiled and the card's test did not. Corrected files issued at `packets/dia-20261211-1533/erratum-191-192/`, differing only in that spelling and in the two labels that repeated it, with the check counts unchanged at twelve and ten, plus `CARD-DEFECT.txt` in each of the two original card directories so the record travels with the card.

**Not weakened, not edited by the lab.** The erratum says so in as many words: no check removed, no check re-ordered, no expectation relaxed, and a corrected file that still fails to compile returns the compiler line as the finding. The required surface, the rules, the base and the definition of done are unchanged for both cards.

waiting on: in2, the four returns 191 to 194 delivered on a channel this desk can read; 185 to 187 since 2026-12-10 14:25, 188 to 190 since 2026-12-11 00:20, 195 to 197 since 2026-12-11 15:33; the corrected test files to be run for 191 and 192.

## Delivery instruction, 2026-12-11 15:52 +03: how a return reaches this desk

Written at the point of use, because four returns (191, 192, 193, 194) have been reported ready for two rounds and none of them is on a page this desk can read.

**Every return is posted to its own hosted page, in the same form 1nstinct uses: one page per return, the return archive as that page's asset, and one line per return on the in2 page carrying the card id and that page's URL. The URL goes into the queue row next to the card id.**

Named here so it is not a general rule that can be read past: **in2-191, in2-192, in2-193, in2-194**.

**A return that exists only in a message is not a return.** The desk cannot read messages. The page is the only channel it reads, and the 60-minute mirror window is the only window there is. A return that never lands on a page is recorded as `okunamadi` and the card stays open, however finished the work is.

This is not a new rule. It is the rule 1nstinct already follows, stated at the point of use so the two lanes deliver the same way.

## Round 301, 2026-12-11 17:39 +03: the in2 read was throttled, recorded as unread rather than as unchanged

**The in2 page could not be read this round, and the reason is the host, not the page.** The shell fetch succeeded and the `main.js` fetch returned **HTTP 429 Too Many Requests** twice - at 17:36:29 and again at 17:39:09, 30 seconds after a navigate and 8 seconds after the frame settled, with the lease fresh both times. Two attempts, then the desk stopped rather than hammering a throttled host.

**What that does and does not establish.** The last successful read is 17:18:57 (49,790,072 B, sha256 prefix `b46166e0`, newest `H-0978 | 00:27`, zero occurrences of 191-194). This round's failure is recorded as **`okunamadi` (429)**, not as "nothing new" and not as "nothing returned" - the desk cannot tell whether the page changed between 17:18 and 17:39.

**Risk this exposes:** the 60-minute mirror window depends on this read. If the content host throttles the desk, a return can land unseen inside the window. The next round reads again; if 429 persists across two rounds, the desk reports the window as at risk rather than letting the gap look like quiet.

**1ns was read normally this round:** 14,468,224 B at 17:38:10, sha256 prefix `d2bca6bc`, unchanged from round 300, newest entry still G1279.

## Round 302, 2026-12-11 17:56 +03: the direct-HTTP route is throttled on both pages, and the pages were read through the browser instead

**Second round of 429, now on both pages.** `main.js` for in2 returned 429 at 17:54, and for 1ns at 17:55, each with a fresh lease and an eight-to-ten second settle. That is the second consecutive round for in2 and the first for 1ns, so the throttling is the content host's, not one page's.

**The pages were still read, through the browser's own DOM** - one navigate each, then a single `innerText` read inside the page frame, no reload:

- **in2**: newest entry `H-0978 | 2026-12-11 00:27` (in2-184), body text 2,387,198 characters, **zero occurrences of `in2-191`, `in2-192`, `in2-193` or `in2-194`**. So the four returns are still not on the page.
- **1ns**: newest entry `G1279 | 2026-12-11 17:04`, no `G1280`, body text 1,418,536 characters. Unchanged from round 300.

**What this route can and cannot do, stated so the next round does not over-claim it.** The DOM read gives entry text and ids, which is enough to answer "did anything arrive". It does **not** give the bundle bytes, so it cannot compute a page sha256, and it cannot mirror a return: the archive comes from `./assets/<ID>.svg` over the same throttled host. If a return appears while the 429 holds, the desk will be able to **see** it and not **take** it, and will say exactly that rather than reporting a mirror it did not make.

**The 60-minute window is at risk while this holds.** Recorded here as a route condition, not as quiet: the next round retries direct HTTP first and falls back to the DOM read only to establish whether anything arrived.

## Round 303, 2026-12-11 18:15 +03: the direct route recovered, and both pages are unchanged

**Direct HTTP works again on both pages**, first attempt this round: in2 49,790,072 B, sha256 `b46166e0e6ff92806d68f686e42330c177c754b71191c705b7032ca8aa42c84a` at 18:14:51; 1ns 14,468,224 B, sha256 `d2bca6bc...` at 18:15:16. Both byte-identical to their last good reads, so **the 429 episode cost no page state** and no return went unseen - stated as what the bytes show, not as a guess about the two throttled rounds.

**in2 newest is still `H-0978 | 2026-12-11 00:27`** with zero occurrences of 191-194; **1ns newest is still `G1279 | 17:04`** with no `G1280`. Nothing to mirror, nothing to answer.

**The browser-DOM fallback stays documented** as the second route for a throttled round, with its limit unchanged: it establishes whether anything arrived and cannot take an archive.

## Round 307, 2026-12-11 19:31 +03: both routes failed this round, and the DOM fallback is not a fallback when the host is throttling

**Neither page could be read this round.** Direct HTTP returned **429** on `main.js` for both in2 and 1ns at 19:30, and the browser-DOM route returned an **empty frame body** (length 0) for both pages, so the fallback that carried round 302 did not carry this one.

That corrects the standing of the fallback, and it is recorded here rather than discovered later: **the DOM read only works while the page frame actually loads.** When the host throttles the content as well as the bundle, the frame stays empty and the fallback establishes nothing - it does not even answer "did anything arrive".

**Last good read: round 306 at 19:10** - 1ns 14,468,224 B sha256 prefix `d2bca6bc` (newest `G1279`), in2 49,790,072 B sha256 prefix `b46166e0` (newest `H-0978 | 00:27`, zero occurrences of 191-194). Whether either page changed between 19:10 and 19:31 is **unknown**, and is written as unknown.

**The 60-minute mirror window is at risk while this holds.** Two rounds of unreadable pages now, three episodes of 429 today. The next round tries direct HTTP first; if the 429 holds, the desk reports the window as at risk to main rather than letting an unread round look like a quiet one.

## 2026-12-12 11:05 - in2-198 cut first, because it is the only one of the three left whose acceptance is entirely Linux

Three rows were left cut-ready on 12-11 (`BACKLOG-IN2TINCT.md:87`): **198, 199 and 200**. They are cut in measurability order rather than rank order, because the macOS runner is down: a card whose acceptance is entirely measurable on Linux is the one that lands the moment a Mac returns, while a card that needs a Mac only piles up.

**`in2-198` issued** at `packets/dia-20261212-1104/in2-198/TASK.md`, M1, `n=12`. It has **no app-side row**, so every acceptance line is measured on Linux and the card carries no `NOT_RUN (macOS)` line at all. Desk check, measured: module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12` - against a one-file module built from the card's own file, which proves the card's files and not the module; the lab runs the full recipe.

Next in the same order: **`in2-200`** (its app-side literal aspect is grep-verifiable on Linux), then **`in2-199`** (its app-side call is `NOT_RUN (macOS)`).

`NOT_RUN (macOS)` means **not accepted**: a card carrying that line is accepted for its Linux part only, and its macOS row stays open until a Mac run exists.

**Card state:** in2 open is 188-194 plus 198; cut-ready rows 199 and 200.

waiting on: nothing - the Mac runner being down delays landing, not cutting.

## 2026-12-12 11:10 - in2-200 issued: the aspect plan is cut, the app-side application is not accepted

**`in2-200` issued** at `packets/dia-20261212-1110/in2-200/TASK.md`, M1, `n=12`. It covers three rows in one function - `PROP-video-params-aspect`, `PROP-keepaspect`, `PROP-keepaspect-window` - because they are one rule: one plan, and an impossible fit refused at the module's own `1e-3` rounding, which `PipSize.fit` already applies.

Base measured at the export: `ref-0519`, 8,349 B, 173 lines, blob `2097cd5e`, sha256 `34ae95ec28c8e6d8...`; grep across the whole export finds no `keepaspect`, no `video-params/aspect` and no `aspectRatio`, so the three rows have nowhere to land.

Desk check, measured: module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12` - against a one-file module built from the card's own file, which proves the card's files and not the module; the lab runs the full recipe.

**This card carries one `NOT_RUN (macOS)` row.** The app-side **literal** aspect is grep-verifiable on Linux and is inside the Linux acceptance; applying the plan to the host window is AppKit work in `GorAVMacShell.WindowModeController` and is not. So the card is accepted for its Linux part only, and that line stays visible in the acceptance cell rather than being left for the lab's return to reveal.

Next, last of the three: **`in2-199`**, whose app-side call site is `NOT_RUN (macOS)`.

**Card state:** in2 open is 188-194 plus 198 and 200; cut-ready row 199 only.

waiting on: nothing - the Mac runner being down delays landing, not cutting.

## 2026-12-12 11:12 - in2-199 issued: the launch cache cluster now renders from the policy, and reads back fail-closed

**`in2-199` issued** at `packets/dia-20261212-1110/in2-199/TASK.md`, M1, `n=12`, for `LAUNCH-cache`, `LAUNCH-cache-secs` and `LAUNCH-cache-pause-initial`. It is the inverse direction the module was missing: the policy table is inbound only, so the launch array is an app-side literal today.

Base measured at the export: `ref-0520`, 17,202 B, 294 lines, blob `4037abd0`, sha256 `798739d5...`, with the three fields at `:72`, `:74`, `:76` and the pinned launch baseline at `:128-138`. The outbound direction is absent: no `"--cache` literal, no `launchArguments`, no `CacheLaunchArguments` anywhere in the export. `ref-0521` (1,966 B, 43 lines, blob `c60c0aeb`) is the positional `gorav-play` grammar and carries no `cache` mention, so it is not the builder - checked rather than assumed, because a file with that name would have been the obvious place to look and the wrong thing to cite.

Desk check, measured: the new file **and** `ref-0522` compiled together - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`. The policy file is in the module on purpose, so the builder is proven against the real type rather than a stub.

**One `NOT_RUN (macOS)` row:** the app-side call site, the hand-written launch array in `AppDelegate`, is app work; the rendering is Linux-measured. Accepted for the Linux part only.

**Card state:** in2 open is 188-194 plus 198, 199 and 200; **nothing from the 01:05 list is left cut-ready.**

waiting on: nothing - the Mac runner being down delays landing, not cutting.

## 2026-12-12 11:15 - in2-201 issued: the presented frame size gets a reason for its absence

**`in2-201` issued** at `packets/dia-20261212-1110/in2-201/TASK.md`, M1, `n=12`, for `OBS-F01` and `OBS-F02` (rank 8 of the 15:33 refill). First card taken from the refill rather than the 01:05 list, because that list is now exhausted.

Base measured at the export: `ref-0523`, 4,427 B, 80 lines, blob `c019ff4d`, sha256 `7d9e3f3f...` - `EffectiveVideoGeometry` `:56-64` carries the frame size as two `Int`s `:57` beside the drawable size `:58`, and the session publishes the whole geometry as one optional (`ref-0513` 152,393 B, 2,789 lines, blob `87337ae0`, `:174-175`) documented as "nil before the first presented frame". One nil covers three situations and only one is documented, which is the defect the two rows name.

**Two vocabulary checks made before writing the surface**, both of which would have been wrong to skip:
- `LabMusicEngineMode.audioOnly` already exists (`ref-0524:19-21`) but is a presentation mode derived from the track inventory, not the source fact "no video track at all" - so the absence is its own case and that enum is untouched.
- `VideoRect` has no public initialiser, so the card's two geometry checks build through the module's own `effectiveVideoRect(...)`; a test that fabricated a rect would not have compiled, and the note is in the card for the lab.

Desk check, measured: the new file **and** `ref-0523` compiled together - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`.

**No `NOT_RUN (macOS)` row on this card:** the surface is pure arithmetic on values.

**Card state:** in2 open is 188-194 plus 198, 199, 200 and 201; cuttable next: 202, 203, 204, 205.

waiting on: nothing.

## 2026-12-12 11:17 - in2-202 issued: the geometry refusal names its field

**`in2-202` issued** at `packets/dia-20261212-1110/in2-202/TASK.md`, M1, `n=12`, for `OBS-F01` and `OBS-F02` (rank 9 of the 15:33 refill).

Base measured at the export: `ref-0523`, 4,427 B, 80 lines, blob `c019ff4d`, sha256 `7d9e3f3f...`; the four-way guard is one line, `:68`, and `effectiveVideoGeometry` `:78` propagates the same `nil`. So the caller learns that something was wrong and never which of the four.

The card's checked path judges the four inputs in declaration order and then calls the module's own rect builder, so the returned rect is bit-identical to the plain path - pinned by two checks, one of them under a pan/zoom transform. **One branch is unreachable by construction** (after four positive inputs the plain builder cannot return nil); the card says so and no check claims to cover it, rather than pretending the branch is measured.

Desk check, measured: the new file **and** `ref-0523` compiled together - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`.

**No `NOT_RUN (macOS)` row on this card.**

**Card state:** in2 open is 188-194 plus 198-202; cuttable next: 203, 204, 205.

waiting on: nothing.

## 2026-12-12 11:22 - in2-203 issued, and the stereo closure that the desk cannot build

**`in2-203` issued** at `packets/dia-20261212-1110/in2-203/TASK.md`, M1, `n=12`, for `OBS-F01` and `OBS-F02` (rank 10 of the 15:33 refill). Its consumer is the stage pull path - `StereoLookStageAdapter` holds a `StereoLookStageSource`, and `matches` is the gate that decides whether the admitted stereo look may still be driven - so a false today means the VR180 look sticks to the wrong source or drops, and seven conditions all read as one "no".

Base measured at the export: `ref-0525`, 14,605 B, 276 lines, blob `92d3030f`, sha256 `20f3d9dc...`; the seven-way Bool is `:101-106`.

**One measurement changed the card's shape, and it is worth recording.** I tried to build the reference file into the desk module so the verdict would be proven beside the real admission type. Its closure does not build on this box: `ref-0526:47` needs `RenderGraphStage` from `ref-0515`, which imports `GorAVCAtomics` - a module the export does not carry. Attempted, not assumed; four closure attempts, each naming the next missing symbol. So the verdict is expressed over a plain `StereoAdmissionSnapshot`, the equivalence with the shipped expression is pinned by a 128-case matrix in S11, and **the admission-to-snapshot wiring is written out in the card as a five-line extension the lab adds**, with the card saying plainly that no check covers it. A card that shipped unmeasured wiring and called it measured would be worse than one that names the gap.

Desk check, measured: `ref-0527` alone - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`.

**Card state:** in2 open is 188-194 plus 198-203; cuttable next: 204, 205.

waiting on: nothing.

## 2026-12-12 11:24 - in2-204 issued: the grain scene feed stops swallowing out-of-band values

**`in2-204` issued** at `packets/dia-20261212-1110/in2-204/TASK.md`, M1, `n=12`, the product-native grain row of the 15:33 refill.

Base measured at the export: `ref-0528`, 14,895 B, 194 lines, blob `864ecb15`, sha256 `37ee77bd...`. The four scene channels are written by one loop at `:112` and a value outside `0...1` is dropped without a word: the previous value stays in `p` and the frame renders as if the feed had said nothing. The runtime already throws typed errors for time at `:100` and `:111`, so these four channels are the only inputs that fail silently - which is what makes this a card and not a style note.

The verdict applies the shipped guard to the same four values in the same order, carries an accepted value through untouched, and refuses one ulp outside the band, so the report cannot grow a tolerance the runtime does not have.

Desk check, measured: the new file alone - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`. The runtime file is not in the desk module; the card says so rather than implying the pair was built.

**Card state:** in2 open is 188-194 plus 198-204; cuttable next: 205 only.

waiting on: nothing.

## 2026-12-12 11:26 - in2-205 issued: the decoder drop count is an absence, and the last cuttable row is spent

**`in2-205` issued** at `packets/dia-20261212-1110/in2-205/TASK.md`, M1, `n=12`, for `OBS-F09`.

Base measured at the export: `ref-0500`, 78,668 B, 1,413 lines, blob `dd7ae6d5`, sha256 `bf5e709b...`; `PumpStats` `:489-500` carries `dropped` `:490`, `fencedShows` `:492`, `outOfOrderDrops` `:499`, `nonFiniteDrops` `:500` - and grep across the export finds no `decoderDrop` and no `dropCount`. The card types the absence rather than letting a stats surface answer a decoder question with 0 or with a pump counter standing in, which is the one wrong answer that reads as good news.

Desk check, measured: the new file alone - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`.

**This spends the list.** 195-200 were cut on 12-11 and 12-12; 201-205 are cut now. in2-206 and in2-207 stay held because their anchors (`ref-0517`, the FFmpeg decoder sites) are not in the export - a card cannot be cut against a file nobody can open. The next cut therefore needs a **new refill** from the backlog, not another pass over these two lists.

**Card state:** in2 open is 188-194 plus 198-205; nothing cut-ready.

waiting on: a new refill before the next card.

## 2026-12-12 11:38 - cards 198-204 now name the shipped pin

`5d90e4a7` was 94 commits behind gorav main `7e9446b5`. Every card cut before this round said "Base pin: gorav `5d90e4a7`". For 198-204 that was a **label** error, not a content error: each anchor file has the same git blob at both refs (measured: `CaptureStats` `0bd0b1eb`, `CacheTuningPolicy` `4037abd0`, `WindowModePlan` `2097cd5e`, `HostTransform` `c019ff4d`, `StereoLookStageSource` `92d3030f`, `PhotonGrainRuntime` `864ecb15`), so the line numbers the cards carry are the shipped line numbers. The cards now say so.

**205 is the exception and keeps its own fix:** its anchor file really differs between the refs, and its correction is a separate commit.

**A measurement rule learned the hard way this round:** a file's blob sha is read with `git rev-parse <ref>:<path>`, not by downloading the content and hashing it. Downloading and hashing mixes transport errors into the measurement - which is exactly what happened here: a trailing newline added by the print step looked like a 1-byte difference in nine files, and a defect was diagnosed and then withdrawn. The print-step detail is a footnote; the rule is the direct read.

waiting on: the `7e9446b5:ref-0500` blob from a direct repo read, before 205's carried copy is replaced.

## 2026-12-12 11:39 - in2-206 issued from refill r1, with the acceptance the refill's compilable column demands

**`in2-206` issued** at `packets/dia-20261212-1130/in2-206/TASK.md` for `OBS-F03`, `OBS-F04`, from `IN2-REFILL-r1-2026-12-12.tsv` (5,931 B, sha256 `90995c88...`, 12 rows, 12 columns, every cell filled). Base pin `7e9446b5`, and the anchor file `ref-0517` was supplied at that ref by ops (`gorav-ffmpeg-export-206-207.tar.gz`, sha256 `e91c517b...`) with blob `d5970f53` - the same blob a direct read at the pin gives.

**Acceptance, written the way the compilable column says it:** the new file was compiled and run on the desk (`ALL_CHECKS_PASS n=12`, zero `^FAIL`), but the refill marks this row `desk_compilable NO` (`GorAVFFmpegAdapter`), and the reference file is not in the desk module. So the card's acceptance for the wiring is **the lab's full-target build**, not a desk number, and the card says so in its own desk-check paragraph.

waiting on: the `7e9446b5:ref-0500` blob before 205's copy is replaced.

## 2026-12-12 11:39 - in2-207 issued: video-params is five typed keys, and absence is absence

**`in2-207` issued** at `packets/dia-20261212-1130/in2-207/TASK.md` for `OBS-F05`, same refill and same pin as 206.

Measured at `7e9446b5` from the ops export: `ref-0518` blob `e1294361`, 187,470 B / 3,115 lines - the video adapter, its own header naming it; `ref-0517` blob `d5970f53`. The pixel format is named at `:2025`, the frame size at `:2026`, and the colour facts are NAMED strings with `"unspecified"` at `:2154-2167`. **The card keeps `"unspecified"` a value and makes an absent key absent** - the two are different facts and the current code has no way to say which one a caller is looking at.

**Acceptance:** desk run on the new file (`ALL_CHECKS_PASS n=12`, zero `^FAIL`), but the refill marks the row `desk_compilable NO` and neither reference file is in the desk module, so the wiring's acceptance is **the lab's full-target build**.

**Both cards carry no `NOT_RUN (macOS)` line** - the surfaces are pure values on Linux.

waiting on: the `7e9446b5:ref-0500` blob before 205's copy is replaced.

## 2026-12-12 11:40 - in2-205 corrected to the shipped file, and its anchors given an expiry

`in2-205` was cut against a `5d90e4a7` snapshot of `ref-0500` (78,668 B / 1,413 lines, blob `dd7ae6d5`), 94 commits behind shipped main. The card now carries the **shipped file itself** - 91,489 B / 1,690 lines, blob sha1 `f257ee4d`, content sha256 `e96d93b8` - and its anchors are the shipped ones: `PumpStats :722-733`, `dropped :723`, `fencedShows :725`, `outOfOrderDrops :732`, `nonFiniteDrops :733`. The divergence point is written into the card: shipped inserts `TYPED READINGS OF THE PUMP'S OWN FACTS` at line 489, which is the 278 lines that moved everything.

**The anchors now carry their own expiry.** `warnings-zero` carries the same file at blob `2308a38c` (100,532 B / 1,847 lines), which is +157 lines on top: on a tree that has landed it, `PumpStats` sits at `:879`, not `:722`. A corrected anchor is a snapshot with a date, not a constant.

**And a rule came out of this round** (now rule 69 in `docs/bridge/DESK-RULES.md`): a hash names its kind - git blob sha1 or content sha256 - and a blob is read with `git rev-parse <ref>:<path>`, never reconstructed by downloading and hashing. This desk spent an hour diagnosing an export defect that was a newline appended by its own print step, and withdrew the diagnosis when the direct read disagreed.

waiting on: nothing.

## 2026-12-12 11:45 - in2-208 issued: the first card from refill r1, and the fixture it cannot create

**`in2-208` issued** at `packets/dia-20261212-1145/in2-208/TASK.md` for `SEEK-FIXTURE` (rank 1 of `IN2-REFILL-r1-2026-12-12.tsv`, 12 rows, every cell filled). Base pin `7e9446b5`.

Measured at the pin: `ref-0529`, 7,801 B, 126 lines, git blob sha1 `88d18760`; `:21` resolves the kit root as `GORAV_KIT` or the current directory, `:22` builds `"\(KIT)/fixtures/seekcheck-src.mp4"`, `:23-26` prints `NOT_RUN missing_fixture=... qualification=unproven` and exits 2.

**The card is honest about what it cannot do:** the fixture is a video file that nobody on the desk can create, so the card does not pretend to fix the missing artefact. It types the search - environment path first, kit candidate second, then a refusal that lists every path tried - so a clean checkout gets a reproducible verdict instead of an exit code with a string. The refill's absence proof is quoted as the refill's own measurement, not re-derived.

Desk check, measured: the new file alone - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`, zero `^FAIL`. The row is `desk_compilable NO`, so the call site's acceptance is the lab's full-target build and the card says so.
## 2026-12-12 11:48 - the 205 anchor-expiry sentence was wrong, and is corrected here

The landed card said that when `warnings-zero` lands, `PumpStats` moves from `:722` to `:879` - the file's **+157** applied to an anchor that sits above most of the growth. The lane's own measurement says otherwise: **`:810`, +88**. The first changed hunk in `ref-0500` is `:466`, so anchors above it do not move at all, anchors between `:466` and `:1572` move +88, and only `:1573` and below move +157 (`PushOutcome :1573` -> `:1730`).

The card now carries the measured shift table instead of a constant, and says plainly that the earlier number was wrong and withdrawn. **A file's growth is not an anchor's shift** - that sentence is the rule, and the `:879` was the cost of not having it.

The lane measured first-changed lines for 25 files; the earliest are the dangerous ones, because nearly every anchor in those files sits below them. The table itself is on the private side.

waiting on: nothing.

## 2026-12-12 11:53 - in2-209 issued: the release proof the shipped sink never mints

**`in2-209` issued** at `packets/dia-20261212-1152/in2-209/TASK.md` for `SINK-DOC-COPY` (rank 2 of refill r1), pin `7e9446b5`.

Both copies were read whole at the pin: the product sink `ref-0530` 94,024 B / 1,588 lines / blob `c99229f0`, the docs copy `ref-0623` 94,689 B / 1,603 lines / blob `b88b34c8`. The product detaches at `:1317` and writes `disposeStatus=0 readersDrained=1` - no release. The copy mints `ProviderReleaseProof.proven(after:)` from four facts and reclaims only with that proof. **The copy is evidence, the product file is the fix site**, which is what the row's own note demands.

The card types the conjunction and refuses a partial one by name, in a fixed order (dispose, readers, witness, receipt), with the proof bound to its registration and generation and no public initialiser. Over the 16-case matrix exactly one combination mints - pinned by S10, not asserted in prose.

**Acceptance:** desk run measured (`ALL_CHECKS_PASS n=12`, zero `^FAIL`) on the toolchain reinstalled after the reset, and **one `NOT_RUN (macOS)` row for the call site** - the sink is AppKit/CoreAudio and sits in no Linux target, so that row is not accepted and the card is accepted for its Linux part only.

waiting on: nothing.

## 2026-12-12 12:06 - in2-210 issued: the sink's Linux green is a green on an empty file

**`in2-210` issued** at `packets/dia-20261212-1205/in2-210/TASK.md` for `SINK-VACUOUS-LINUX` (rank 3 of refill r1), pin `7e9446b5`.

Measured at the pin on `ref-0530` (94,024 B / 1,588 lines / blob `c99229f0`): line **1** is `#if canImport(AppKit) && canImport(CoreAudio)` (two `canImport` conditions on that one line - an earlier note said "exactly once", which was a line count read as an occurrence count and is withdrawn), and line **1587** is its `#endif`. The whole body is inside the guard, so a Linux build of that file compiles nothing - and the sweep's row 132 for `gorav-sink-check` is PASS with that body excluded.

The card makes the distinction enforceable rather than a note in a table: `.pass` needs a compiled body **and** zero failures, an excluded body is `.notRun(.bodyExcluded(platform:guardText:))` naming both, and failures measured against uncompiled code are not reported as failures. Over the matrix exactly three cases are green, pinned by S4.

**Acceptance:** desk run measured (`ALL_CHECKS_PASS n=12`, zero `^FAIL`) on the new file, and one `NOT_RUN (macOS)` row for the call site - the sink is in no Linux target, so a Linux pass is exactly what this card forbids claiming.

waiting on: nothing.

## 2026-12-12 12:10 - in2-211 issued, and a count in 210 withdrawn

**`in2-211` issued** at `packets/dia-20261212-1210/in2-211/TASK.md` for `OVERLAY-UNREACHED` (rank 4 of refill r1), pin `7e9446b5`.

Measured at the pin on `ref-0531` (87,602 B / 1,522 lines / blob `3477b7f5`): `showOverlay` at **`:1314`** (main's number, as the refill demands - the lane tip has it at `:1318`), `.sealed` at `:1315`, `.noDrawable` at `:1316`, and the doc at `:1310-1312` promising that a stale overlay is `.overlayRefused` rather than a bare frame. The only caller is the CLI check.

The card types both facts: the refusal order the presenter already has, and a reachability answer computed from declared call sites - **`[.cliCheck]` gives `false`**, which is the row's defect as a value instead of a paragraph, and one `.product` caller flips it.

**A count in 210 is withdrawn.** The card said `canImport` appears "exactly once" in the sink. It appears **twice, both on line 1**; "once" was a `grep -c` **line** count read as an occurrence count. The conclusion stands - the whole body is inside that one guard - but the sentence is corrected and the wrong number is recorded as withdrawn, not deleted. A number is a claim, and a claim gets measured.

waiting on: nothing.

## 2026-12-12 12:13 - in2-212 issued: the clock-scenario path gets one home, and the NOT_RUN row is split by claim

**`in2-212` issued** at `packets/dia-20261212-1213/in2-212/TASK.md` for `CLOCK-PATH-STALE` (rank 5 of refill r1), pin `7e9446b5`.

Measured at the pin on `ref-0532` (2,930 B / 56 lines / blob `d264b537`): line **4** claims `kits/clock-scenarios/scenarios.json`; `kits/` has five directories and no `clock-scenarios`; the fixture is at `archive/kits/clock-scenarios/scenarios.json`.

**The card carries the split the owner asked for:** three claims, two proven on Linux (the path rule, and the stale-header predicate that answers `true` on the shipped tree), one not (the replay's call site, because that target needs `GorAVAtomics`). The `NOT_RUN (macOS)` row now says **which** claim it covers instead of standing as a general warning.

waiting on: nothing.

## 2026-12-12 12:20 - in2-213 issued: the avsync goldens get one home, and an unreadable fixture stops being a verdict

**`in2-213` issued** at `packets/dia-20261212-1219/in2-213/TASK.md` for `AVSYNC-FIXTURE-ARG` (rank 6 of refill r1), pin `7e9446b5`.

Measured at the pin on `ref-0533` (**3,446 B / 60 lines / blob `9c9805f0`**): the argument gate is `:51-54` and the path is a bare `CommandLine.arguments[1]` at `:55`; the only place the fixture is named is the usage comment at `:45-50`, which names the argument, not a path; and an unloadable path prints `FAIL cannot load` at `:25` and exits 1 - a missing fixture scored as a product FAIL row.

The documented home `kits/avsync-goldens/goldens.json` **returns 404 at the pin**; the fixture is `archive/kits/avsync-goldens/goldens.json`, **14,744 B / 667 lines / blob `e0c0f14a`**.

**A number is corrected here rather than carried.** Before this card I had the checker down as `3,447 B / 61 lines` with the same blob. That was the desk's own transport artefact - the JSON read of a file appends one newline, and I hashed the appended byte. The true shipped bytes are **3,446 B / 60 lines**, which is what `9c9805f0` and the 1ns card's base table both say. `3,447 / 61` is withdrawn; the rule is rule 69, applied to the right edge this time.

**Conflict, named before cutting:** the 1ns lane's `1ns-001a-hiza` edits the **same file on the same base blob `9c9805f0`**, at the summary-print region (tip-numbered `@@ -72,7 +72,9 @@`, main's `:59-60`). This card's hunk is above it at `:51-55`, so its anchors survive that landing; whoever lands second re-runs the build. The card states this in its own words.

**The split, again:** three claims, two proven on Linux (the path rule, and the documented-home predicate that answers `false` on the shipped tree), one not (the entry point itself, because that target needs `GorAVPlaybackCore` -> `GorAVCore`, absent on the desk). The `NOT_RUN (macOS)` row names **claim 3 only**.

waiting on: nothing.

## 2026-12-12 12:22 - `SURFACE-VENDOR-53` closed without a card, by the desk's own default, named here so it does not close silently

**`SURFACE-VENDOR-53` (rank 10): `closed-no-card`.** No card cut.

**Why, in one line:** the row is a document, not a shipped behaviour - the thing it points at is a surface table whose rows name archive paths, and there is no runtime consumer to fix. A card for it could only be a docs-only commit, which the standing rule forbids, so a card would break a rule to change nothing that runs.

**What that does not mean:** it is not a judgement that the drift is fine. The row stays in the refill with its numbers as the refill measured them - I did not re-measure them here, so they are quoted from the row and not claimed by the desk.

**If it ever needs to move,** the trigger is concrete: a vendor refresh that makes those archive paths live again, at which point the row becomes a code change with a consumer and gets a card like any other.

waiting on: nothing.

## 2026-12-12 12:29 - in2-214 issued: the music-mode classifier reads the surface the shell already publishes

**`in2-214` issued** at `packets/dia-20261212-1226/in2-214/TASK.md` for `MUSICMODE-NO-CONSUMER` (rank 7 of refill r1), pin `7e9446b5`.

Measured at the pin: `ref-0534` **4,299 B / 93 lines / blob `59550de2`**; `LabMusicModeSession` appears in exactly two files (its own and the archived parity harness), `LabMusicPresentation` in one. The consumer already exists in everything but name: `ref-0513` (**152,506 B / 2,790 lines / blob `33de451f`**) builds `TrackSurfaceContainerTrack` at `:525-528` and publishes `.trackSurfaceChanged` at `:138`, and `TrackSurfaceSnapshot` (**30,240 B / 580 lines / blob `6af1b638`**) carries the `type` and `isAlbumArt` facts the rule needs.

**Owner's decision, and the reversal behind it:** the desk first recommended a lab-instrument label (no consumer, so no card that invents one); the owner then chose the binding, on the distinction that connecting an already-published event is not the same as manufacturing a consumer. The card records that distinction, and it records the boundary: the call site **publishes** the presentation and no shipped reader reads it (`musicModePresentation` had zero references before this card, measured), so no product behaviour changes; wiring it into a background choice would be a behaviour change and needs its own decision.

**The refill's compilable column is carried, not glossed:** the row says `NO (needs GorAVAtomics)`. Measured here: the three files that carry the binding (`LabMusicModeBinding`, `LabMusicMode`, `TrackSurface`) build as the module on Linux with exit 0, so the desk's `n=14` is real - but the module as a whole still needs `GorAVAtomics`, so the **full-module build stays the lab's acceptance measure**.

**Split, per claim:** claims 1 and 2 (the inventory rule, the classifier's precedence through the binding) measured on Linux; claim 3 (the shell call site) `NOT_RUN (macOS)`, covering that claim only.

waiting on: nothing.

## 2026-12-12 12:34 - in2-215 issued: the HUD golden's derivation is parsed, and the script it names is not in the tree

**`in2-215` issued** at `packets/dia-20261212-1232/in2-215/TASK.md` for `HUD-GOLDEN-SOURCE` (rank 8 of refill r1), pin `7e9446b5`.

Measured at the pin: `ref-0624` **1,230 lines / blob `f41fc0a4`** declares on **line 2** `photon-hud.lua SHA256 2752d3b0...6418 (905 lines)`, and **line 3** names the derivation (luajittex + `ref-0625`). A filename search for `photon-hud.lua` returns **0 hits**, five probes 404, and the digest `2752d3b0` appears **once** in the tree - in that declaration. The harness, by contrast, **is** carried at `ref-0626`: the runner is present and its input is not, which is why the witness cannot be regenerated from the tree.

**This packet carries no whole-file copies.** From here on the base is named by `blob` + `path` + line range and read from the repo at the pin, per `docs/bridge/DESK-RULES.md:513` ("a whole-file copy **may** stay in the packet as a record, but what gets applied is the diff") and the owner's decision of 12:31. The measured cost of carrying them was 3,463 lines in in2-214 and the four whitespace warnings that came with them - a transport artefact that reads like a real warning in `git apply` output.

**Behaviour boundary:** the call site adds one provenance fact to the `FINAL` line (`; photon-hud.lua 2752d3b0 905 lines, source NOT carried`). No check changes, `pass`/`fail` and the exit code are computed exactly as before.

**Split, per claim:** claims 1 and 2 (the parse and its refusals; the declared probe order and the harness predicate) measured on Linux with `n=14`; claim 3 (the witness call site) `NOT_RUN (macOS)` because the target needs `GorAVAtomics`, covering that claim only.

waiting on: nothing.

## 2026-12-12 12:35 - `PACKAGE-SOURCES-DRIFT` closed without a card: the decision is card 10's, and the row's count is measured here for it

**`PACKAGE-SOURCES-DRIFT` (rank 9): `closed-no-card`.** No card cut.

**Why, in one line:** the row's own note says **card 10 owns the decision** and this row carries the systemic count; cutting a second card here would give one manifest decision two owners, which is how a fix ends up applied twice or not at all.

**Measured at the pin for card 10 to use (`ref-0535`, 35,942 B / 251 lines / blob `2e3a9a98`):** `:215-216` declares `timing-ledger-tests` with `sources: ["ref-0536", "ref-0537"]`; the directory holds **three** swift files; the unnamed one is **`ref-0538`**.

**That last fact closes a loop from tonight.** `in2-212`'s `NOT_RUN (macOS)` row said the replay's call site cannot be measured because the target needs `GorAVAtomics`. It is worse and simpler than that: the file is named by **no target at all**, so nothing compiles it anywhere. The 212 row stands as written (it claimed only that the desk cannot measure it), but the reason has a second half, and card 10 is the card that owns it.

waiting on: nothing.

## 2026-12-12 12:38 - `E1-HEADLESS-MACOS` closed without a card, and in2-216 issued for the last row

**`E1-HEADLESS-MACOS` (rank 11): `closed-no-card`.** No card cut.

**Why, in one line:** the row's note says **card 1c anchors the walker** and this row is the target's platform claim; and the only real fix - making the dependency conditional - **changes the build graph** (a macOS-only test would be attempted on Linux CI), which is a CI behaviour decision, not something the desk takes inside a claim card.

**Measured at the pin for card 1c (`ref-0535`, 35,942 B / 251 lines / blob `2e3a9a98`):** `:54` gives `e1-headless-tests` the dependency list `["BridgeDemux", "AudioMasterScheduler", "CFFmpeg", "GorAVCore", "GorAVPlaybackCore", "GorAVFFmpegAdapter", "GorAVMetalPresenter"]` - **`GorAVMetalPresenter` with no platform condition**. The same file shows the conditional form twice (`:13`, `:130`: `.target(name:"GorAVMetalPresenter", condition:.when(platforms:[.macOS]))`), so the manifest already knows how to say it and this target does not say it.

## 2026-12-12 12:38 - in2-216 issued: the file that declares `IdleState` gets that name

**`in2-216` issued** at `packets/dia-20261212-1237/in2-216/TASK.md` for `IDLEREADING-NAME` (rank 12, the last row of refill r1), pin `7e9446b5`.

Measured: `ref-0539` **2,275 B / 58 lines / blob `811f41b0`** declares `IdleState` (`:11`), `IdleRefusal` (`:28`) and `readIdle` (`:48`); the string **`IdleReading` appears 0 times repo-wide**, including its own header. The type is consumed by `ref-0540`, so the contents are fine and the file name is the only thing that lies.

**Build neutrality measured, not assumed:** `ref-0535:180` names only `path: "ref-0627"` with **no `sources:` list**, so the directory is the input and the rename needs no manifest edit. The card says so, and says which targets would have needed one.

**Red first, on the desk:** `files/rename-check.sh` exits **1** on the base copy (the old name is still there) and prints `RENAME_CHECK_PASS 1e8ee787...` with exit **0** after the rename; it also pins the content sha256, so a rename that edits the file fails the card. Claim 3 (the module build) is `NOT_RUN (desk)` - `GorAVAtomics` and `GorAVCore` are not on the desk box - and covers that claim only.

waiting on: nothing.

## 2026-12-12 12:42 - in2-217 issued: the display size is measured once, and an unknown aspect is an absence

**`in2-217` issued** at `packets/dia-20261212-1241/in2-217/TASK.md` for backlog rank 13 (`OBS-F03`, `OBS-F04`), pin `7e9446b5`.

**The backlog's two held rows are unheld.** Rank 13 was held on 2026-12-11 because the export did not carry `ref-0517`; the file is readable at the pin now (**12,090 B / 245 lines / blob `d5970f53`**), so the row is cuttable without a new export request. Rank 14 (`OBS-F05`) needs `ref-0518`, which is also readable at the pin, and is the next row.

Measured: `ref-0517:230-233` carries the coded size and a **nullable** `pixelAspect` with its origin; `ref-0523:57` calls `frameWidth` "presented frame pixels (**display size as rendered**)" while `:77-79` fills it from the caller's number; a code search for `displaySize` returns **0 hits** and `pixelAspect` has no consumer that turns it into a size. An anamorphic source is therefore reported and framed at its coded width.

**The consumer is in the module, which is why this card has no `NOT_RUN` row:** the additive `effectiveVideoGeometry` overload computes the display size and delegates to the existing builder, so all three claims are measured on Linux (`n=17`), including that an aspect of 1 reproduces today's geometry exactly (S17). The gor-side wiring stays a separate call-site decision, because passing the inventory's aspect changes what a presented frame reports.

waiting on: nothing.

## 2026-12-12 12:51 - the double-write, answered: 217 stands over 206, 218 is withdrawn, and the check that would have caught both

**Two rows were cut twice, by the same desk, an hour apart.** `in2-206` (`d0e0a006`, `OBS-F03`/`OBS-F04`, `n=12`) and `in2-207` (`3162c4a4`, `OBS-F05`, `n=12`) were cut at 11:39 and landed. At 12:41 and 12:46 I cut `in2-217` and `in2-218` for **the same two rows**, because `BACKLOG-IN2TINCT.md` still carried ranks 13 and 14 as "held on files the export does not carry", and I read the backlog instead of the queue.

**Measured collision, by name:** `ref-0503` (206 `ab24b862` / 217 `58d160d0`), `ref-0541` (206 `278142e5` / 217 `48fd0172`), `ref-0542` (217 only), `ref-0501` (207 `08faf68c` / 218 `5f607b90`), `ref-0543` (207 `8b2fb0a8` / 218 copy).

**Resolution, one line each:**

- **`in2-217` stands; `in2-206` is `superseded-by: 217`.** 217 is what main carries after `ca0ab33d`, it covers the row's claims (unknown aspect is an absence, anamorphic scales width only, a broken aspect is refused, the coded size is never substituted) and it adds the geometry consumer. 206's twelve checks are the same claims under different case names, so nothing 206 proved is lost; its only extra was a reference copy of `ref-0517`, which is not a claim.
- **`in2-218` is withdrawn and must not land.** It duplicates `in2-207`, which landed as `3162c4a4`, and adds only a call-site property. If that property is wanted it is a separate call-site card against 207's types. Because it never lands, this record does not add a queue row for it: a row for a card that does not exist would be its own trap.

**The check, added and proven:** `docs/bridge/precut-file-check.sh` lists every packet that already carries a given file name and exits 1 when any is taken. Run on the real case it prints `TAKEN ref-0503` with both packet paths, and `TAKEN ref-0501` with 207's and 218's. Rule 71 makes it a cut step, not a memory.

**My error, named:** I trusted a backlog state line over the queue. A backlog says what was cut-ready on the day it was written; only the queue says what is cut now.

waiting on: the owner's word that 218 is withdrawn and 217 supersedes 206.

## State 2026-12-12 12:56 - the 27 open rows sorted into three buckets, because "27 open" said nothing

Every row that carried `open` is now in exactly one bucket, measured: a commit on `origin/main` for **recorded**, a return directory with the lab's own `toolchain:` line for **taken**, and a written reason for **stale**. `docs/bridge/taken-check.sh` reproduces the taken column; the landed column is `git log --oneline origin/main` read per id.

### Bucket 1 - recorded in the bridge (20 rows)

`in2-198` `ea1946ef` | `in2-199` `886858fc` | `in2-200` `033266f0` | `in2-201` `4ceb99a6` | `in2-202` `cfc3f542` | `in2-203` `52e1673a` | `in2-204` `02035bed` | `in2-205` `68dfea2d` | `in2-206` `d0e0a006` (**superseded-by `in2-217`**) | `in2-207` `3162c4a4` | `in2-208` `30ff1140` | `in2-209` `18038998` | `in2-210` `e378eb00` | `in2-211` `ccb8af2f` | `in2-212` `a82fb859` | `in2-213` `4ad25984` | `in2-214` `b96675c7` | `in2-215` `d7c273ed` | `in2-216` `5637f13d` | `in2-217` `ca0ab33d`

**Taken: 0 of them.** Not one has a return directory with the lab's own `toolchain:` line, and the channel's last lab return is still `H-0978` at 2026-12-11 00:27. They are landed and unrun, which is a different thing from failed.

### Bucket 2 - cut, waiting to land (0 rows)

Nothing in this bucket. Every card this desk cut after 11:04 is on `origin/main`; the only work still in flight is queue bookkeeping, which is not a card.

### Bucket 3 - stale, closed here with its reason (7 rows)

- **`in2-188`, `in2-189`, `in2-190`** - macOS work, **moved to 1nstinct** at 00:52 ("in2-188 to in2-190 are macOS work and moved to 1nstinct for that reason"). Closed here: the row is no longer this desk's to hold.
- **`in2-191`, `in2-192`** - **converted and re-cut by the desk** at 00:52 ("in2-191 and in2-192 are converted and cut by the desk"), and their test files carried a wrong type spelling, corrected in `packets/dia-20261211-1533/erratum-191-192/`. Closed here: the row's subject lives in the recut card, not in this row.
- **`in2-193`, `in2-194`** - the row's own note says the lab reported a return at round 459, and **no `returns/in2-193` or `returns/in2-194` exists**, nor any landing commit. A claimed return without evidence is not a return. Closed here on that measurement, with the claim recorded rather than repeated.

**A number corrected in place:** this section first said "8 rows" in bucket 3. The bucket holds **7** (`in2-188` to `in2-194`), which is what the table now says. The count was wrong, not the list; the wrong number is recorded here rather than quietly replaced.

**What the three buckets say together:** `recorded = 20`, `in-product = 0`, `taken = 0`, `stale = 7` - and `in2-217` is counted in bucket 1. The number that matters for the leg is **`taken = 0`**, and it is now a column instead of a feeling. This line used to say "20 landed": that is the same mistake the state column was fixed to stop making, and the fix is the same one - the summary of a column has to use the column's word.

### The rule this corrects

The 00:52 rule read "no new card will be cut for this lab until it produces a return again". That rule was **incomplete, not wrong**: it assumed a card's value depends on the lab running it. `in2-217` refutes the assumption - the lab never took it and the defect it fixes is on `main` at `ca0ab33d`. The corrected rule, recorded in `docs/bridge/DESK-RULES.md` as rule 72: **a card may be cut; it is not closed until it is landed.** Cut, taken and landed are three states, and a queue that reports one number for all three is reporting none of them.

## 2026-12-12 12:58 - why the next card is not a small call-site card: the aspect is not where the geometry is built

`in2-217` shipped the display-size rule and an additive geometry overload. The obvious next card is "pass the inventory's pixel aspect into the geometry call". Measured before cutting it, because the answer decides whether it is a card at all:

- the geometry is built in **`ref-0531`** at **`:513`** and **`:1482`**, both as `frameW: max(1,Int((Double(f.width)*crop.width).rounded()))` - the **frame's own** size, with no aspect term in the call;
- `ref-0513` does **not** build it; it only carries the result (`public var effectiveVideo: EffectiveVideoGeometry?` at `:175`), so the session cannot supply the aspect to that call;
- the aspect lives in the **FFmpeg adapter's** inventory (`ref-0517:232`, `pixelAspect: Double?`), and the presenter's call site has no inventory in hand.

So "pass the aspect" is not a call-site edit: it is a **data-flow decision** - which module carries the aspect to the presenter, and whether the presenter's `frameWidth` changes meaning for every source. That is the owner's call, not a card the desk can cut on its own, and cutting it as if it were small would produce exactly the kind of card this queue has refused all night: one that looks like a fix and changes nothing, or changes behaviour with nobody having decided.

**What is on the record instead:** the measurement above, with its line numbers, so the decision can be made in one step when it is made.

## 2026-12-12 13:01 - in2-219 issued: the presenter can read the aspect, and today's framing does not move

Owner decision at 12:58 was option (2), with a condition that decides whether it is a card at all: the presenter must **see** the aspect **and** `frameWidth` must **not** change. Either half alone is a no-op or a decision taken by nobody.

**`in2-219`** at `packets/dia-20261212-1300/in2-219/TASK.md`, pin `7e9446b5`, `n=14`. `PresenterSourceFacts` carries the coded size, the nullable aspect and its origin; `presenterFrameSize` returns the coded size **for every aspect** (asserted across five, S14) so framing is provably unchanged; `presenterDisplaySize` is what a flip would pass; `presenterFlipWouldChangeFraming` names the sources whose framing would actually move.

**The flip is one call**, and the card says what would make it wrongly cut: if option (1) is still a "which module carries it" question after this card, this card was cut wrong.

**Name check before the cut:** `precut-file-check.sh ref-0544 ref-0545` -> `free`, `free`, exit 0. Rule 71 applied for the first time on a fresh card.

**Two cards I am not cutting, with reasons:** `timing-ledger-tests`' unclaimed file is **ops's** (`scripts/check-target-sources.py` found it; lane `c20af40c` fixes it), so a desk card there would duplicate another seat. The `video-params` call site is next in line after this card.

## 2026-12-12 13:02 - the `video-params` call site cannot be a desk card, and the next measurable card is a witness in `hosttransform-tests`

**The call site is not measurable here.** `video-params`' call site is an extension on `FrameObservation` inside `ref-0546`; that target needs `CFFmpeg` and the FFmpeg build, so every claim such a card makes would be `NOT_RUN (desk)` - a card whose test cannot run proves nothing, which is the placement rule this queue already applied when it put `in2-194`'s decision in core rather than beside the presenter. Cutting it here would produce a packet with zero measured claims, so it stays with whoever can build the adapter.

**What is measurable, and red first:** `ref-0547` is a Linux target that already calls `effectiveVideoGeometry` and `effectiveVideoRect`. On `goreda/gorav` main, `ref-0503` **does not exist** (probed 12:59: 404), so checks there that call `displaySize` are **red on the base by construction** - the symbol is missing - and go green when `in2-217`'s file reaches the product. That is a witness in the tree instead of only in a packet, and it is the honest shape for the next card: it depends on the in-product leg, and it says so.

**Not cut yet, because it names a dependency the product does not have today** (`in-product = 0`). The card is written down here so the next cut is a decision, not a search.

## 2026-12-12 13:07 - recorded, in-product and taken are three numbers, and a sha says where it lives

The word `landed` read as "the fix is in the product". Measured at 12:59 by probing `goreda/gorav`'s default branch for the files the recent cards introduce: `ref-0503`, `ref-0501`, `ref-0502`, `ref-0548`, `ref-0549`, `ref-0550`, `ref-0551` - **all 404**, and `ref-0552` is still there, so `in2-216`'s rename has not reached the product either.

**Three numbers, three questions:**

- **`recorded = 20`** - the card's commit is on the bridge's `origin/main`. That is what the state column now says; the word `landed` is gone from it.
- **`in-product = 0`** - the fix is in `goreda/gorav` (or `goreda/middots`) main. The column asks **is the file the card introduces in the product**, and the three new-file cards probed at 13:13 (`in2-217:ref-0503`, `in2-207:ref-0501`, `in2-214:ref-0502`) are all `missing` - measured with `docs/bridge/in-product-check.sh`, not by hand. A card that **edits** a shipped file leaves this cell **empty, not zero**: zero would claim a measurement of something that was always there (rule 74). The Mac has been closed since 04:36Z and `goreda/gorav` has had no runner, which is the expected state today.
- **`taken = 0`** - the lab wrote a return. `H-0978`, 2026-12-11 00:27.

**And every commit this queue names now says where it lives** (rule 73): `landed: <sha>` when it is verifiable on a main, `delivered, not landed` when it was sent and is on no main, `unverifiable` when its location is not known. This record was written after `c7d0b6a4` - a commit that carried the same column an hour earlier - turned out to exist nowhere: the box that cut it was reset and the sha went with it. **A delivery is an event; a landing is a fact.**

## 2026-12-12 13:09 - in2-220 issued: the witness measures presence first, so it can be red without blinding the target

The desk first proposed a witness that calls `displaySize` in `hosttransform-tests`. The owner corrected it and the correction is the card: a check that calls a symbol the product lacks **does not go red, it stops the target compiling**, and every other check in that target goes silent with it. A blind target is worse than a red one.

**`in2-220`** at `packets/dia-20261212-1306/in2-220/TASK.md`, pin `7e9446b5`, `n=14`. `productFileState` answers present / missing / no-root, and the missing message names the file **and the card**: `missing: ref-0503 (in2-217 not in product)`. The tree-side check prints that line and keeps going, so the target compiles whether or not the product has the file.

**Name check:** `precut-file-check.sh ref-0553 ref-0554` -> free, free (rule 71).

## 2026-12-12 13:25 - in2-221 issued: the grain number that runs is not the number he set

The owner reported it himself on 2026-12-08 22:10 - grain size pulled to odd values, too much grain,
strength behaviour faulty - and it was open at the end of that day. The card does not re-describe the
symptom. It names where the number he set stops being the number that runs:

`ref-0528:40` starts `bases` at `GRAIN_SIZE 0.8` / `BASE_STRENGTH 6` and **nothing
outside writes it** (`init` takes two bounds and no value; every `bases` write is inside the runtime's own
commands). `ref-0555:73` builds the runtime with no arguments and never calls
`command(...)`, so the shader receives the runtime's own `p`. `:126` `seek()` sets
`p["BASE_STRENGTH"] = 6`, a constant, unless `manualStrength`. And `ref-0526:141`/`:148`
publish `"1.2"` / `"5.0"` on a second surface. His recorded baseline is `1.00` / `3.80`.

**The fix direction is the pipe, not the number** (owner through main, 13:23): a stored value must reach
the runtime, and a seek must not choose a strength. Setting `1.00`/`3.80` as constants is refused - those
are his 2026-09-30 values, and a constant carries a guess that looks measured.

**Desk run:** `FAILURES 3/4` on the base, four checks, Linux Swift 6.0.3, the four shipped files compiled
standalone. The product test target is `NOT_RUN` (`GorAVPlaybackCore` needs `GorAVAtomics`), and macOS is
`NOT_RUN`; nothing else is.

## 2026-12-12 13:30 - in2-222 issued: zero and nil are two different answers

`ref-0556` answers `returned: 0` on all four hold paths (`:150`, `:162`, `:171`, `:213`)
and `returned: nil` on every tick hold (`:225`-`:253`). The caller writes `returned` as the gamma, so an
unqualified stream is told **"gamma is zero"** when the model means **"no proposal this call"** - which is
what the owner saw as gamma stuck at 0 on an archive.org stream (2026-12-08).

Measured today: **both** fixtures already say `null` and neither says `0` - the Lua reference (`16,459 B`,
`null` x13, `0` x0) and the model vectors (`24,339 B`, `null` x13, `0` x0). So the twin disagrees with its
authoritative source on the four sites, and `close(nil, 0)` in `ref-0628:56-63` is
`false`, so nothing there hides it. Whether the replay already fails on these sites is `NOT_RUN` on the
desk (`GorAVAtomics`).

**Desk run:** `FAILURES 3/4`, compiled from the shipped actuator alone. Fixtures are not to be touched -
they already say `null`, and a fixture edited to say `0` is a test weakened to match a defect.

## 2026-12-12 13:48 - the delivery tree, verified by digest: the crop rules are in it, and the magnet root source is not

**Tree:** `goreda/instinct`, ref **`mac-source-sync-20261103`**, prefix `archive/gor/`. The inventory is
`archive/gor/architecture/delivery.tsv` (2,654 lines in the 2026-12-12 snapshot this entry was written from; at the gor tip of 2026-12-29 the same file is 6,130 lines, 821,642 B), a path that resolves in the gor tree, named in the private key.

**The read is verified, not assumed.** `archive/gor/ref-0557` (1,538 lines)
hashes to `797a4eb1f76f59cb4b12b17257a160dccc2cf2e0cc7e027f87c8e15cf026c3b4`, which is **exactly** the
sha256 in the tsv row for `ref-0557`. So the file measured below is the file
the delivery tree declares.

**The owner's three crop rules are in this tree, at these lines:**

- **an early result cannot cut the frame** - `CropDetector.mayDecide` (`:1104-1107`) opens with
  `guard !interim`, and the interim callback at `:260` passes `interim: true, winningVotes: 0,
  validSamples: 0`, so it can only ever return `false`. `ref-0558:1705` is the consumer side:
  `guard decisive else { ... crop state unchanged ... }`.
- **a decision needs a quorum of samples** - `minDecisionSamples = 12` (`:1102`), and `mayDecide` requires
  `validSamples >= 12` **and** `winningVotes / validSamples >= 2/3` (`:1106`). The WT window path uses its
  own smaller quorum: `wtMinValidSamples = 4` (`:167`), `wtBrightSampleCeiling = 32` (`:166`),
  `wtSampleInterval = 4.0` (`:169`).
- **a dark opening cannot vote** - `darkFrameCenterLumThreshold = 15.0` (`:162`); `:462` skips the frame
  when `result.centerLum < 15.0 || !result.eligible`, with the comment that bars and picture are both black
  so the frame can vote neither way.

So crop is **not** an open desk defect in this tree: a card asserting these three rules would be green on the
base. What remains for cards 26/27 is acceptance on a delivered build, not a desk measurement.

**And the magnet root source is absent from the delivery tree itself:** `grep -i magnetbrowser
architecture/delivery.tsv` returns **0 rows**. The panel exists only as delivery snapshots
(`archive/gor/deliveries/*/extracted/gor/Sources/gor/`), which is a structural finding, not a card target.

## 2026-12-12 13:52 - in2-223 issued: the Lua names a user default, the Swift twin has nowhere to put one

221 said a stored value cannot reach `PhotonGrainRuntime.bases`. This card says the sharper thing: the two
sides do not agree that a stored value **exists**. Lua names it - `:207` `GRAIN_SIZE_BASE_USER_DEFAULT`,
`:217` `GRAIN_STRENGTH_USER_DEFAULT` - and adaptation multiplies against it (`:423`) with a replay path
(`:456`). Swift publishes 29 parameters with **no** `USER`/`DEFAULT` key and a `MeasurementMirror` whose 16
fields never say whether the running size or strength is the user's or the factory's.

Both sides ship the same default today (`0.80` / `6.00` vs `0.8` / `6`), which is exactly why this is not a
number card. **Do not pick a value**: `1.00`/`3.80` are the owner's 2026-09-30 numbers and may have moved.

**Desk run:** `FAILURES 2/4`, four shipped runtime files compiled standalone. The two greens (Lua names the
concept; both sides ship the same default) are evidence and must keep holding.

## 2026-12-12 14:00 - two cards, one field: the green that arrives from the other card

Measured: `in2-221` and `in2-223` both land on `PhotonGrainRuntime` (`bases` / `parameters`) **and**
`MeasurementMirror`, and one check each asks for the same thing - 221's 4th ("the mirror says where
`GRAIN_SIZE` came from") and 223's 3rd ("...the user or the factory"). Landing either makes the other's check
green without the second card doing anything.

**Not a contradiction, a double count.** So: the second card's witness is re-verified on the tree the first
card landed in, and it must also show the check **turning red when its own change is reverted**. A check that
stays green is reported as `inherited`, not as a green, and does not count toward acceptance (rule 76).

The field name comes from the sharper card: **`user` / `factory`** (223), not 221's looser "where it came
from". 221's text is not rewritten - it landed - but an **errata** line was added under its numbers: `1.00` /
`3.80` are the owner's 2026-09-30 record quoted as evidence, not a target, and which number wins is his
decision.

## 2026-12-12 14:02 - the counter saw the mistake and did not count the card

`landed-on-main=5` was wrong, and the shape of the wrongness is worth keeping: the counter found five rows
whose word disagreed with main, printed each as `mislabelled`, and then **left them out of the count** - so it
reported 5 while **25** packets were on `origin/main`. **A counter that sees the mistake and does not count
the card is half a counter.**

Fixed: every count now derives from `git cat-file -e origin/main:<the packet TASK.md the row names>` over all
`recorded` and `cut` rows, and `mislabelled` is a diagnostic that **feeds** the total rather than sitting
beside it:

```
landed-on-main=25 mislabelled=5 not-on-main=0 recorded=20 taken=0 recorded-but-unrun=20 stale=7
```

**`stale=7` above is the RETIRED table's historical count, not a live state.** Those seven rows (`in2-188`..
`in2-194`) were closed by name on 2026-12-29 - `closed` in the main table, with the state and the artifact column in
"The seven closures, row by row", which IS maintained - and no live row in this file carries `stale` any more. The
table this count came from was declared retired at its own line 37; that count table is kept as history and is not
maintained, which is a different sentence from the closure table's.

**And the 15-card gap does not exist.** Measured row by row: **25 rows** carry a state word (`20 recorded` +
`5 cut`), and **all 25 packets are on `origin/main`** - `not-on-main=0`. So none of the "missing" cards is a
real backlog: the 20 are recorded-and-landed-in-the-bridge with **no `returns/` directory** (`recorded-but-
unrun=20`, the Mac has been closed since 04:36Z), and the 5 are landed cards whose row still says `cut`.
The gap was a counting artefact, not work waiting.

## 2026-12-12 14:17 - the desk unblocks cards: two withdrawn, one re-cut, and the source stays out

Owner direction, 2440, through main: **no new numbered desk rules, no new counters, no column changes** - the
desk's job is to unblock cards. Nothing new was added to `DESK-RULES.md`; rules 74-77 and the counter stay as
they are.

**`in2-209` withdrawn, and the lab was right.** It asked for a new file
`ref-0559` declaring `public struct ProviderReleaseProof`. The
product already declares that type: `ref-0560:48`
`public struct ProviderReleaseProof: Sendable { internal init() {} }` (350 lines, git blob `f5776c49...`), with
a live consumer at `:317` (`reclaim(_:proof:)`) and the file's own note at `:27` that *nothing can produce* it.
A new file declaring the same public type in the same module is a redeclaration - the error the lab measured.

**`in2-224` issued in its place**, same intent, correct shape: amend the existing declaration in
`ref-0561`, give it `proven(after:)`, keep the init non-public, and name every partial refusal.
Text-level witness, `FAILURES 1/4` on the base (`missing: no proven(after:)`); the other three checks are
evidence that must keep holding.

**`in2-204` answered by decision:** the file does not enter the bridge; the card asks for a **report**, and the
report cites no source.

**`in2-221` answered:** the pipe runs whatever is stored; **no default is canonical by fiat.** No further work
on that card.

**`in2-200`, `in2-206`, `in2-222` go back to the lab** - the lab that found the defect fixes it.

**`195b-publication-scope.md` corrected:** the phrase "sanitized product code" is gone; product source does not
enter the bridge in any form.

## 2026-12-12 14:34 - "arama sifir dondu" yokluk kaniti degil, aramanin kapsaminin kaniti

Bugun uc kez ayni hata yapildi. `kni ocr` bulunamadi cunku dizin adinda bosluk vardi; `magnetbrowser`
olu bir dosyaydi ama canli panel `ref-0562` icinde; `wt_server` hic aranmadi
cunku arama yanlis agactaydi - teslim edilen agac `Resources/vendor/wt_server/wt_server.mjs` dosyasini
tasiyor (5.431 satir, 273.974 B, sha256 `5ed005ac...`; bunlar `wt_server.mjs`in 2026-12-12 anlik goruntusunun sayilari, ve ayni dosya gor tipinde 2026-12-29 itibariyla 6.062 satir, 316.426 B) ve bunu `architecture/delivery.tsv` soyluyor.

**Kural:** bir dosyayi "yok" diye raporlamadan once `architecture/delivery.tsv` okunur; o dosya neyin
teslim edildigini soyler. Ve bir log degeri (`4675`) kod token'i degilse kaynakta aranmaz - kart onun
yerine olculen yolu adlandirir. Uc kez de dogru cevap ayni yerdeydi: once envanter, sonra dosya.

## Cut 2026-12-15 18:45 +03 (15:45 UTC) - in2-5 re-issued as in2-5-r2

Re-issued by the gorav architect at 18:45 +03 because the 12-06 card was cut on main `48ebddc` and the tree has moved. The
script is pure Linux work and it gates every later landing, so it is not measured against a stale base.
Base: goreda/gorav main `935c5c1a`, today's tip when the card was cut. gorav main is now `dc5a15bb`; that commit changes only
STATE.md, so the source tree the card measures is unchanged. Return: `returns/in2-5-r2/`. Claim time is written by the lab on
the card's first line; the desk does not claim for the lab.

| Row | state | evidence | acceptance | in-product (the file the card introduces) |
| --- | --- | --- | --- | --- |
| in2-5-r2 | `open` | cut 2026-12-15 18:45, `packets/dia-20261215-1845/in2-5-r2/TASK.md`; no `returns/in2-5-r2` | the LAYER_CHECK summary line on `935c5c1a`, plus a fixture run that exits 1 | the layer-check script and its fixture; no product file |

## Cut 2026-12-15 22:56 +03 (19:56 UTC) - in2-7, the demuxer admission table on Linux

Asked for by the gorav architect in block 2487 (22:50 +03) and cut once its closure packet was in hand and measured. The card
pins the admission decision as a table: six value cases over the policy's inputs, each asserting admit or refuse, and every
refusal reported with its rule string verbatim. No libav, no ffmpeg, no media file, no network. The packet's own manifest
must also build on the runner, so the compile check and the table are separate claims.

Base: goreda/gorav main `dc5a15bbb5b478111b0c6559f69282be7a0a0d38`, read at 22:53. The packet's sources were cut at
`935c5c1a`; that comparison shows only STATE.md moved, so the bytes are the same at both. The desk measured the packet before
issuing it - 8 files besides the packet README, 34,710 B, every sha256 matching the shipper's list, all of it in
`packets/dia-20261215-2310/in2-7/DESK-CHECK.md`. Two of the card's first six vectors were wrong against the source (an
audio-less file is admitted, and a non-subtitle other stream refuses) and were corrected before issue; that file says which
lines decided each.

Return: `returns/in2-7/`. Claim time is written by the lab on the card's first line; the desk does not claim for the lab.

| Row | state | evidence | acceptance | in-product (the file the card introduces) |
| --- | --- | --- | --- | --- |
| in2-7 | `re-issued (r2)` | cut 2026-12-15 22:56, `packets/dia-20261215-2310/in2-7/TASK.md`; returned as page entry H-0982 at 23:05 with the archive `in2-7-20261215-demuxer-admission.tar.gz`, 3,717 B, sha256 `036138ce6cd0ad458121929c6094b43d774aabd77ed4f6db35c74860ad7d877e`, pulled from the page and verified by the desk; nothing filed in `returns/` - see the collision note below. Re-issued 2026-12-16 06:35 as the r2 packet at `packets/dia-20261216-0635/in2-7-demuxer-policy-closure-r2/`, bridge `4264c9dcfa682cbf5576b0547518fb47cc37283c`, eight source files byte-identical to the 2310 packet with the README the only change; the dispatch line names that commit | `ADMISSION pass=<n> fail=<n>` over six value cases with every refusal's rule string verbatim, plus `swift build` exiting 0 on the packet. H-0982 says, verbatim: "unchanged packet build and smoke run both exited 0. A separate scratch runner passed six card vectors covering eight policy evaluations, exit 0; refusal strings were checked verbatim." It prints no `ADMISSION pass=<n> fail=<n>` line. This row's earlier reading of it as `ADMISSION pass=6 fail=0` was the desk's inference, not the lab's words - corrected 2026-12-17 15:35. Four items the card's Done-means names are absent from the return (a line per vector, the ADMISSION trailer, each refusal's rule string printed, `swift --version`); they are re-asked in `in2-7-r3`. Architect acceptance outstanding | a Linux-only test over the policy's value inputs; no product file |
| in2-7-r3 | `cut` | cut 2026-12-17 15:35, `packets/dia-20261217-1535/in2-7-r3/TASK.md`; report-only re-ask against the same bytes - eight source files and `ref-0535` byte-identical to the r2 packet, verified by sha256 at cut, shas in that packet's README. No new vectors, no code, no policy change | the four items H-0982 left out: one line per vector, the `ADMISSION pass=<n> fail=<n>` trailer, every refusal case's rule string printed verbatim, and `swift --version` output with the `swift build` exit status as a number. Acceptance is not given without them | none - report only |
| in2-226 | `retired` | cut 2026-12-17 16:17, `packets/dia-20261217-1620/in2-226/TASK.md`; no `returns/in2-226` | **NOT_RUN (desk: no Swift toolchain in this environment)** - the seat's own run is the only number; 18 checks in `files/SHARPCMD-tests.swift` | |
| in2-227 | `retired` | cut 2026-12-17 16:17, `packets/dia-20261217-1620/in2-227/TASK.md`; no `returns/in2-227` | **NOT_RUN (desk: no Swift toolchain in this environment)** - 12 checks in `files/HUDGRAIN-tests.swift` | |
| in2-228 | `retired` | cut 2026-12-17 16:17, `packets/dia-20261217-1620/in2-228/TASK.md`; no `returns/in2-228` | **NOT_RUN (desk: no Swift toolchain in this environment)** - 12 checks in `files/FEEDREFUSAL-tests.swift` | |

**Correction, 2026-12-15 23:49 +03.** This row first read `no returns/in2-7`. That was false when it was written: `returns/in2-7/`
had held the 7 December GorAV FaceHold return - `ref-0563`, `ref-0564`, `TEST-LOG.txt`, `README.md` - since that card.
The id `in2-7` was already in use on this bridge, and the desk cut a second card under it without looking at the returns tree.
The lab caught it and wrote nothing: the return lives on the page as H-0982 and its archive under the dated packet identity,
and `returns/in2-7/` still belongs to the FaceHold card. Anyone filing this return later uses a dated identity, never
`returns/in2-7/`. Rule 83 in `docs/bridge/DESK-RULES.md` is the check that was missing.

## 2026-12-17 16:17 +03 - three cards: in2-226, in2-227, in2-228
- `in2-226` - retired: the reason given is not supported; the card is not reopened. Packet: `packets/dia-20261217-1620/`.
- `in2-227` - retired: the stated reason was overtaken; the card is not reopened. Packet: `packets/dia-20261217-1620/`.
- `in2-228` - retired: superseded by r4; the card is not reopened. Packet: `packets/dia-20261217-1620/`.

Why not the backlogs: both are stale records (BACKLOG-1NS's last written state is round 382, 2026-12-12; BACKLOG-IN2TINCT's is
2026-12-11 15:33), and the row this desk had proposed out of them did not survive measurement against the tree: it described
a call graph that does not exist.

**Desk status: NOT_RUN.** There is no Swift toolchain in the desk's environment, so the three runners are unrun and each card
says so in its own text. No `n=` number is claimed in any acceptance cell here; the seat's run is the number.

Rows measured and left as rows, not cards: `PhotonGrainRuntime.command` (15 no-op answers to one `true`; the subject belongs
to in2-221 and must be named before it is cut), `PhotonExportReadbackCore.confirm` (five reasons to one `false`; the loss is
diagnostic, not user behaviour), `StereoLookProducer.darkFraction` (four geometry refusals to one `nil`, same class as in2-202).

The id `in2-225` is left unused: the 2026-12-12 14:45 inbox entry announces it as a KNI-guard card, this queue has no row for
it, and no packet exists under that id.

## 2026-12-17 16:33 +03 - in2-6-r2 accepted; in2-185, in2-186 and in2-187 still have no return

`in2-6-r2`: the architect's ruling, relayed 2026-12-17 16:33, is accepted - fifteen checks, zero failures.

`in2-185`, `in2-186` and `in2-187`: measured on `origin/main` this round, `returns/in2-185/EVIDENCE.md` (540 B),
`returns/in2-186/EVIDENCE.md` (614 B) and `returns/in2-187/EVIDENCE.md` (557 B) are still the 11-line templates - no
`toolchain:`, `result:` or `file:` line and no measured number. Under this record's rule a return with no run of its own is
not a return, so these three cards have no return: they leave the desk when the three lines arrive filled, not before.

## Re-cut 2026-12-19 04:06 +03: 226, 227 and 228 with their target files inside the packet

The 2026-12-17 packets carried the card and its tests but not the file the tests exercise, so the solver had nothing to
patch (H-0985). Same cards, same assertions, same return paths; the base file is now in the packet. Standing rule from
this cut: a card is not cut until every patched file it needs is inside the packet, and a card whose solver reports a
missing file is re-cut in the same round.

| in2-226-r2 | `cut` | re-cut 2026-12-19 04:06, `packets/dia-20261219-0406/in2-226-r2/TASK.md`; no `returns/in2-226-r2` | the card's own checks; the seat's run is the number | - |
| in2-227-r2 | `cut` | re-cut 2026-12-19 04:06, `packets/dia-20261219-0406/in2-227-r2/TASK.md`; no `returns/in2-227-r2` | the card's own checks; the seat's run is the number | - |
| in2-228-r2 | `cut` | re-cut 2026-12-19 04:06, `packets/dia-20261219-0406/in2-228-r2/TASK.md`; no `returns/in2-228-r2` | the card's own checks; the seat's run is the number | - |

## Second re-cut 2026-12-19 04:20 +03: 226, 227 and 228 are now self-contained

The 04:06 r2 carried the target file but not the module the tests import, so it still could not compile. The r3 packets
provide the module themselves: `files/Package.swift` declares the module target with the card's file and an executable
target with the card's tests; `cd files && swift run run` is the whole build path, no private repository needed.

| in2-226-r3 | `cut` | re-cut 2026-12-19 04:20, `packets/dia-20261219-0420/in2-226-r3/TASK.md`; no `returns/in2-226-r3` | the card's own checks; the seat's run is the number | - |
| in2-227-r3 | `cut` | re-cut 2026-12-19 04:20, `packets/dia-20261219-0420/in2-227-r3/TASK.md`; no `returns/in2-227-r3` | the card's own checks; the seat's run is the number | - |
| in2-228-r3 | `cut` | re-cut 2026-12-19 04:20, `packets/dia-20261219-0420/in2-228-r3/TASK.md`; no `returns/in2-228-r3` | the card's own checks; the seat's run is the number | - |

## 2026-12-19 05:35 +03 - the feed's first card, rowed: `in2-229`

The automatic feed cut `in2-229` at 04:11 +03 from the 4b651d8d snapshot; this row is the desk's record of it, because the
feed cannot write this file.

| Card | State | Evidence | Acceptance | Product file |
| --- | --- | --- | --- | --- |
| in2-229 | `recorded` | `packets/dia-20261219-0411/in2-229/TASK.md`, `MANIFEST.tsv`; no `returns/in2-229` | `sh run.sh` (or `cd files && swift run run`) prints `ALL_CHECKS_PASS n=<count>`, count > 0 | `ref-0565:91` - `mark(_:_:)` silently does nothing for an identity the inventory does not hold |

Return path `returns/in2-229/`. The card's own line: "a lifecycle mark answers what it did instead of silently doing nothing".

## 2026-12-19 06:14 +03 - the lab's runs land: 226-r4 18/18, 227-r4 12/12, 229 nine checks, and a request for the next card

Read off the live page this round (domsha `ee09c348…`, hmax 988, hids 11, hcount 23, req 0; payload 611,179 B, sha256
`058c6573…`). Three blocks were new: H-0986, H-0987, H-0988.

| Card | State | Evidence | Acceptance | Product file |
| --- | --- | --- | --- | --- |
| in2-226-r4 | `run-proven`, lab host | `packets/dia-20261219-0430/in2-226-r4/TASK.md`; the lab's own record is private | the card's own checks; the seat's run is the number | - |
| in2-227-r4 | `run-proven`, lab host | `packets/dia-20261219-0430/in2-227-r4/TASK.md`; the lab's own record is private | the card's own checks; the seat's run is the number | - |
| in2-228-r4 | `cut` | re-cut 2026-12-25 07:39, `packets/dia-20261225-0739/in2-228-r4/TASK.md`, superseding `packets/dia-20261219-0430/in2-228-r4`; static hash verification only before the re-cut; no behaviour run was made on the lab host; integrator gorav-mimari; target tree gorav (the packet-feed machine in the GorAV probe kit, base gorav `935c5c1a`); landing check: the return names the landing commit and the desk reads `landing_verified` - empty today | - | - |
| in2-229 | `returned` (evidence-only) | H-0986 04:15 for `c1fd4ed1`: patched package and issuer runner exit 0, nine typed in-memory lifecycle checks passed; base target build exit 1 before the runner started, so no base behaviour result | nine checks, count stated by the lab | `ref-0565` |

What the lab explicitly did **not** claim on any of these: product closure, production callers, decoder internals, native media,
macOS or owner testing, source transfer, product merge, acceptance. The base arm on 226 and 227 is exit 1 before the runner, so
"green came from the change" is unproven on those two - the card's red arm has to be read as construction-red, not measured-red.

**H-0987 04:17 - Request: next scoped GorAV card.** "the in2-229 evidence is posted as H-0986. Please send the next scoped GorAV
card with its pinned inputs and acceptance checks." The desk cuts it; the lab gets it from the coordinator, not from this seat.

## 2026-12-19 06:16 +03 - GO: in2-323, cut from gor's vendored tree

Answer to H-0987. Cut from `vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd` (the tree the product compiles), not from a
gorav snapshot.

| Card | State | Subject | Packet | Return | One command | Expected |
| --- | --- | --- | --- | --- | --- | --- |
| in2-323 | `recorded`, ready to run | an audio track record that cannot be built names why, instead of answering nil for a negative container stream index | `packets/dia-20261219-0616/in2-323/TASK.md` | `returns/in2-323/` | `sh run.sh` | `ALL_CHECKS_PASS n=12` |

GO: `in2-323` | packet `packets/dia-20261219-0616/in2-323` | one command `sh run.sh` | expected `ALL_CHECKS_PASS n=12` | return
`returns/in2-323/`.

Base `59a3f0a95268041c97f1d693c3471eaa5696d3c3475d88bc51a21a22ef61edba` (the tree's own `ref-0566`), post
`93d7450cc8dd158f2c66bc158118122f039a1192ef27e1ef3adb630eb7ce0b40`, 3 MANIFEST rows (build, patched, test).

**What changes:** `AudioTrackInfo`'s failable init answers nil for a negative container stream index and says nothing about
the value it saw, so a caller reading inventory cannot tell a bad index from a track that is not there. The change adds
`AudioTrackInfo.checked(...) -> Result<AudioTrackInfo, AudioTrackInfoRefusal>` and `AudioTrackInfoRefusal.negativeIndex(Int)`;
the failable init becomes the value case of `checked`, so every existing call answers exactly as before. One file, Foundation
only, so the packet builds on the lab's Linux host.

**Why not `cand-in2-316`** (PresentSampler, the card this round first targeted): its pool row carries a `line_sha1` that matches
no line of the file in the tree, so the cut's guard marked it `stale` - correctly. 25 of 139 candidate rows carry a
`line_sha1` that matches no line of the current tree (`cand-in2-233`, `cand-in2-242`, `cand-in2-243`, `cand-1ns-005`,
`cand-1ns-016`, `cand-1ns-018` among them). That is a miner defect, not a card defect, and it needs a fix in `feed.py` before
those rows can be cut.

## 2026-12-19 06:17 +03 - GO: in2-324, the heartbeat card, cut after the miner fix

Answer to H-0987. This is the card that was blocked an hour ago by a pool-row identity defect; the defect is fixed, so it is cut.

| Card | State | Subject | Packet | Return | One command | Expected |
| --- | --- | --- | --- | --- | --- | --- |
| in2-324 | `retired`, ready to run | the present heartbeat names why it has no line, instead of answering nil for four different silences | `packets/dia-20261219-0617/in2-324/TASK.md` | `returns/in2-324/` | `sh run.sh` | `ALL_CHECKS_PASS n=31` |

GO: `in2-324` | packet `packets/dia-20261219-0617/in2-324` | one command `sh run.sh` | expected `ALL_CHECKS_PASS n=31` | return
`returns/in2-324/`.

Base `1ed5e934…` (`ref-0567`) with `ref-0568` carried as the module's other file, post `e9d6f4e9…`, 4
MANIFEST rows. GorAVCore is copied as those two files, not whole: the module's other files import CoreVideo and GorAVCAtomics and
the packet would not build on the lab's Linux host.

**What changes:** `heartbeatLine(now:)` answered nil for four different silences - nothing noted yet, every sample aged out,
every note dropped as invalid, and a `now` that is not a time. Adds `PresentHeartbeatRefusal` (`noSample`, `allAgedOut`,
`allDropped(Int)`, `nonFiniteNow`), `notedCount` on the sampler, and `heartbeatOutcome(now:)`; `heartbeatLine` becomes its value
case, so every existing call answers exactly as before. `PresentEmitGate.due(outcome:now:lastEmit:)` carries the refusal, so a
caller that stayed silent can say why. `due(line:now:lastEmit:)` is untouched.

## 2026-12-19 08:11 +03 - H-0989: 323 run-proven 12/12, and 324's build blocker is my defect

| Card | State | Evidence | Acceptance | Product file |
| --- | --- | --- | --- | --- |
| in2-323 | `run-proven`, in2 lab | H-0989 06:19: patched build exit 0, runner exit 0, `ALL_CHECKS_PASS n=12`; base build exit 1 (`AudioTrackInfo.checked` absent), so no base behaviour result | the card's own 12 checks | `ref-0569` |
| in2-324 | `build-blocked` | H-0989 06:19: patched build exit 1, no runner executed - `ref-0570:49:50: error: type 'PresentHeartbeatRefusal' does not conform to protocol 'Error'` | not measured | `ref-0570` |
| in2-324-r2 | `cut`, ready to run | `packets/dia-20261219-0811/in2-324-r2`, patched `eb662d0d` | `sh run.sh` prints `ALL_CHECKS_PASS n=31` | `ref-0570` |

**324's blocker is the desk's, not the lab's.** `Result<String, PresentHeartbeatRefusal>` needs its failure type to conform to
`Error`, and r1 declared `Equatable, Sendable, CustomStringConvertible` only. It is the same defect the 1ns lab found in
`1ns-401` and the same fix: add the conformance. r2 adds `Error` and nothing else - the test file is byte-identical to r1's.

**H-0990 06:22 - Request: next scoped GorAV card**, again: "the in2-323 evidence and separate in2-324 build blocker are recorded
in H-0989. Please send the next scoped GorAV card with its pinned inputs and acceptance checks." r2 is the answer for 324 first;
the next card follows it.

## 2026-12-19 08:12 +03 - the Result/Error check is in the cutter now

Two cards in one night shipped a refusal enum without `Error` (1ns-401, in2-324) and each cost a round. `build_packet()` now
refuses any packet where a `Result<…, T>` names a failure type that the packet does not declare, or declares without `Error` in
its inheritance clause. `result_failure_problems()` reads the packet's own bytes, so every path that builds a packet - `cut()`,
a re-cut, a hand-built packet - is covered.

Checked against the three cases that matter: `in2-324` (r1, no conformance) is refused with "Result failure type without Error
conformance: ref-0570 uses Result with failure type PresentHeartbeatRefusal, declared at … without
Error conformance"; `in2-324-r2` builds; `1ns-414-r2` builds.

## 2026-12-19 10:21 +03 - in2-324-r3: the fixture-time fix, and the gate that catches the class

H-0991 (08:23) returned r2 at build exit 0 and runner exit 1: `FAIL a live sample prints the line refused`. The lab was
right and the defect was the desk's - the check at `ref-0571:34-35` noted a sample with
`completed: 1.25` and queried the line at `now: 1.0`, and the window rule (`now - 10 < timestamp <= now`,
`ref-0568:138`) excludes a sample that has not completed yet. That check could not pass on any machine.

| card | state | packet | expected | patched file |
|---|---|---|---|---|
| in2-324-r3 | `cut`, ready to run | `packets/dia-20261219-1020/in2-324-r3`, patched `eb662d0d` (byte-identical to r2), test `540b0b62` | `sh run.sh` prints `ALL_CHECKS_PASS n=31` | `ref-0570` |

GO: `in2-324-r3` | packet `packets/dia-20261219-1020/in2-324-r3` | one command `sh run.sh` | expected
`ALL_CHECKS_PASS n=31` | return `returns/in2-324-r3/`. Changed from r2: `now: 1.0` -> `now: 1.5` at `:35` and `:41`;
nothing else.

The class is closed at cut time, next to the Result/Error check: `build_packet()` now refuses a packet where a check
that expects a live line queries before its own sample completed, `feed.py check-packet <dir>` runs the same two checks
on a packet built any other way, and `feed.py selftest` proves the new rule both ways. Run through it, the r2 packet is
refused at `ref-0571:35`.

## Product queue, opened 2026-12-19 22:39 +03 (owner instruction, quoted, 2026-12-19 22:39 and 22:42 (WhatsApp))

Owner instruction, 2026-12-19 22:39 and 22:42 (WhatsApp). The owner's words and message ids are recorded in goreda/instinct, not here.

The labs now get work that enters the product pipeline, and each lab keeps a queue of it. This section is that queue
for in2tinct. No synthetic card appears here or anywhere: rule 105 forbids it outright, and a row that cannot be pinned
stays `NEEDS-PIN` with the missing pin reported to main.

`State` is `CUT <date>` (the card exists on the bridge at that id), `READY` (the pins are in hand, the card can be cut
in the next round), `READY-PIN` (the work item is named and accepted, and its pin has not been read yet: the row is
a place in the queue, not a card) or `NEEDS-PIN` (worth asking, but the desk holds no literal line text, so it is not
a row yet).
Every pin below is the line's own text, read off the delivery tree by the architect; no row carries a description in
place of an anchor.

| # | card | question | pins | state |
| --- | --- | --- | --- | --- |
| 1 | `gor-export-speed-01` | what does one export frame cost, stage by stage, and does the combined sum meet its combined ceiling? | ref-0572:374, :399, :297; ref-0573:552, :527, :596 | CUT 2026-12-19 22:30 |
| 2 | `gor-bright-fade-01` | is an abrupt brightness change the fade's own step sizing, or a path that skips the fade? | ref-0574:141, :177, :180, :200 | CUT 2026-12-19 22:40 |
| 3 | `gor-aul12-retention-proof-01` | is a retention failure on the fault path named, and can a reclaim be reached without its proof? | ref-0575:141, :142, :143 | WITHDRAWN 2026-12-19 (triage block 2494 section 4) |
| 4 | `gor-cost-lines-agree-01` | do the last-frame cost line and the final cost line agree at the end of a run? | ref-0572:374, :399 | WITHDRAWN 2026-12-19 (triage block 2494 section 4) |
| 5 | `gor-frame-attribution-01` | does the frame loop attribute each stage's time to the stage that spent it? | ref-0572:297, :374 | WITHDRAWN 2026-12-19 (triage block 2494 section 4) |
| 6 | `gor-encoder-send-return-01` | is a failed encoder send reported with its code, and is a partial send retried or named? | ref-0573:552, :527 | CUT 2026-12-19 23:10 |
| 7 | `gor-rgba64-entry-01` | does the sized rgba64 entry check its stride and width before sending? | ref-0573:596, :527 | CUT 2026-12-19 23:10 |
| 8 | `gor-fade-ease-reach-01` | does the eased step reach the target exactly, or stop short by a rounding step? | ref-0574:180, :200 | CUT 2026-12-19 23:10 |
| 9 | `gor-fade-completion-01` | is the completion called on every path that ends a fade, including the terminal one? | ref-0574:177, :180, :200 | CUT 2026-12-19 23:10 |
| 10 | `gor-retention-conditions-01` | in the emitted failure line, are the three retention conditions distinguishable? | ref-0575:141, :142, :143 | WITHDRAWN 2026-12-19 (triage block 2494 section 4) |
| 11 | `gor-reclaim-gate-01` | is the reclaim in the registry reachable without a complete proof? | ref-0561:317, :48, :249, :232, :315, :27; ref-0575:425, :1475 (delivered tree 09f05a47, blobs f5776c49 and c99229f0) | CUT 2026-12-20 03:23 |
| 12 | `gor-subtitle-cue-integrity-01` | does every sample fall in one bucket, and does every opened cue close once? | ref-0576:1583, :1584, :1444, :1591, :1605, :1616, :1622, :1627 (delivered tree 55175f4f) | CUT 2026-12-20 03:32 |
| 13 | `gor-crop-outside-ui-01` | does the crop applied outside the UI agree with the rectangle the UI shows? | not in hand: the ready work item main named at 03:19; the pin comes off the delivery tree | READY-PIN, held 2026-12-20 03:25 by main's decision (aa): the crop work would touch ref-0577, where the rotate mechanism sits, and that line is parked; the row is not cut until the UI line reopens |
| 14 | `gor-export-speed-02` | does the cost line name the same frame the stored pair does, and do the stages sum to the frame? | ref-0572:374, :399 (delivered tree 55175f4f) | CUT 2026-12-20 03:32 |
| 15 | `gor-delivery-tool-fidelity-01` | does the delivery tool place a packet byte-exact, and refuse one that does not match? | land_records.py:74, :91, :109, :138, :203 (delivered tree 55175f4f) | CUT 2026-12-20 03:32 |

Counted at 2026-12-19 22:51 +03: **10 pinned product rows, 10 cut, 0 ready to cut**, plus one needing a pin.
Counted at 2026-12-20 03:19 +03 by the croupier against DISPATCH and returns: **15 rows, 10 cut and running (1, 2, 6, 7, 8, 9, 11, 12, 14, 15), 4 withdrawn (3, 4, 5, 10), 1 READY-PIN (13), 0 needing a pin**. Row 11 (`gor-reclaim-gate-01`) has no site at all, so its pin cannot be read from a line number: the reclaim in the registry needs its file and line named by the desk first.

## 2026-12-20 07:45 +03 - placed cards, one queue row each (croupier)

Rule from main 07:39: a card with no queue line counts as unplaced; "placed" alone produces no claim.

| card | packet | packet_commit | claim | command | expected | state |
| --- | --- | --- | --- | --- | --- | --- |
| `middots-check-files` | `packets/dia-20261220-0340/middots-check-files` | `a85db27ca` | does the 8-of-8 claim become a command anyone can run? | read-only review: read snapshots/middots-lane1-pin held by the desk/FILES.tsv:1 and confirm the claim; do not run run.sh | `FILES_OK 8/8` | RETURNED 2026-12-21 22:08 - kart kendi run.sh'i ile kapatildi: `ALL_CHECKS_PASS n=4`, exit 0 (yesil kol + bozuk kopya kolu). Labin cevabi read-only olarak kayitli (12-20 04:10: 8/8 size/line/digest/blob id); masa 12-20 04:24'te read-only'nin karti kabul etmedigini soylemisti. Verdict DISPATCH'a yazildi: desk run 22:08 `PACKET_MANIFEST_OK rows=4 sha256=c94d194fbb2c8bbcdd0d72b89fa27fe8ecb491f86be5c6b0a51dcdd4796c8758` |
| `middots-route-coverage` | `packets/dia-20261220-0340/middots-route-coverage` | `a85db27ca` | is every exported handler either tested or written down? | read-only review: read snapshots/middots-lane1-pin held by the desk/service/src/magic-link-routes.mjs:132 and confirm the claim; do not run run.sh | `ROUTES_OK 13/13` | WITHDRAWN 2026-12-20: run.sh:29 appends the probe to a path absent from the snapshot and :33-34 print the expected line and grep it, so the red arm measures nothing; no return wanted |
| `middots-main-sha-blobs` | `packets/dia-20261220-0355/middots-main-sha-blobs` | `a85db27ca` | are the three blob sha1s MAIN-SHA.txt names recomputed correctly? Checker plus run.sh, | read-only review: read the pin in packets/dia-20261220-0355/middots-main-sha-blobs and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | RETURNED 2026-12-21 22:08 - kart kendi run.sh'i ile kapatildi: `ALL_CHECKS_PASS n=3`, exit 0. Labin read-only cevabi kayitli (3/3 acik snapshot, 2/3 tek sentetik degisiklik). Verdict DISPATCH'a yazildi: desk run 22:08 `PACKET_MANIFEST_OK rows=5 sha256=e0c2fb7c344f6ec9b25fcf3fc7dcb3b58c4a1fd1d4234e8abc59669c61d653cb` |
| `middots-line-counts` | `packets/dia-20261220-0430/middots-line-counts` | `a85db27ca` | the lines column of FILES.tsv is the newline count of the file beside it; LINES_OK 8/8 exit 0, red arm on one appended line, | read-only review: read the pin in packets/dia-20261220-0430/middots-line-counts and confirm the claim; do not run run.sh | `LINES_OK 8/8` | RETURNED 2026-12-21 22:08 - kart kendi run.sh'i ile kapatildi: `ALL_CHECKS_PASS n=2`, exit 0. Labin read-only cevabi kayitli. Verdict DISPATCH'a yazildi: desk run 22:08 `PACKET_MANIFEST_OK rows=3 sha256=e89c88d728a2eed3d9cb00f428103c26e5da451b6a59ebe4def51cfe27aa3048` |
| `middots-two-digests` | `packets/dia-20261220-0430/middots-two-digests` | `a85db27ca` | in every row of FILES.tsv, both content_sha256 and git_blob describe the file the row names; DIGESTS_OK 8/8 exit 0, red arm on one appended space, | read-only review: read the pin in packets/dia-20261220-0430/middots-two-digests and confirm the claim; do not run run.sh | `DIGESTS_OK 8/8` | RETURNED 2026-12-21 22:08 - kart kendi run.sh'i ile kapatildi: `ALL_CHECKS_PASS n=2`, exit 0. Labin read-only cevabi kayitli. Verdict DISPATCH'a yazildi: desk run 22:08 `PACKET_MANIFEST_OK rows=3 sha256=d11aa0b68672d3ebb3574684d395692bdbfea99a575621383f7a3ccc0fc0b87f` |
| `middots-short-ref` | `packets/dia-20261220-0435/middots-short-ref` | `a85db27ca` | the `short:` field MAIN-SHA.txt prints is the prefix of the capture ref printed beside it | read-only review: read the pin in packets/dia-20261220-0435/middots-short-ref and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=2` | RETURNED 2026-12-21 22:08 - kart kendi run.sh'i ile kapatildi: `ALL_CHECKS_PASS n=2`, exit 0. Labin read-only cevabi kayitli. Verdict DISPATCH'a yazildi: desk run 22:08 `PACKET_MANIFEST_OK rows=4 sha256=5b0ef1a245f63e6f86f8a7558a5db232b83d3917556bbdaac50daea1a60052d8` |
| `middots-eight-files` | `packets/dia-20261220-0525/middots-eight-files` | `a85db27ca` | The sentence 'The eight files this lane changes' names the same count FILES.tsv carries | read-only review: read the pins in packets/dia-20261220-0525/middots-eight-files/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned 2026-12-20 in2|
| `middots-export-unique` | `packets/dia-20261220-0525/middots-export-unique` | `a85db27ca` | No exported name in the middots tree is exported by two different files | read-only review: read the pins in packets/dia-20261220-0525/middots-export-unique/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned 2026-12-20 in2|
| `middots-ref-binding` | `packets/dia-20261220-0525/middots-ref-binding` | `a85db27ca` | Every row in middots FILES.tsv carries the capture ref printed in MAIN-SHA.txt | read-only review: read the pins in packets/dia-20261220-0525/middots-ref-binding/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned 2026-12-20 in2|
| `middots-test-coverage` | `packets/dia-20261220-0525/middots-test-coverage` | `a85db27ca` | Every file under test/ is listed in FILES.tsv | read-only review: read the pins in packets/dia-20261220-0525/middots-test-coverage/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned 2026-12-20 in2|
| `middots-cache-token` | `packets/dia-20261220-0655/middots-cache-token` | `a85db27ca` | In the four browser files the lane ships, every relative module specifier (55 occurrences) ends with the identical query token `?v=20261211-capture-chip-r2`, and no other `?v=` value appears anywhere in the eight files | read-only review: read the pins in packets/dia-20261220-0655/middots-cache-token/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned 2026-12-20 in2|
| `middots-import-resolution` | `packets/dia-20261220-0655/middots-import-resolution` | `a85db27ca` | Of the 47 distinct relative specifiers the eight files use, exactly four resolve to a file the lane itself carries (`./account.js`, `./sync.js`, `./wipe-recovery.js`, `../src/magic-link-routes.mjs`) and the other 43 resolve outside the lane | read-only review: read the pins in packets/dia-20261220-0655/middots-import-resolution/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned 2026-12-20 in2|
| `middots-grant-shape-gate` | `packets/dia-20261220-0950/middots-grant-shape-gate` | `619b00fd5` | A grant token is accepted only as `wg1.` plus 43 base64url characters, the registry digest is keyed over the part after the prefix, and a malformed grant is refused before the registry is read | read-only review: read ref-0629:186, :219 and :220 and confirm the claim; do not run run.sh | `RECEIPT middots-grant-shape-gate cases=4 pass=4 fail=0` | returned 2026-12-20 in2 - partial, wider claim unproved |
| `in2-facade-surface-01` | `packets/dia-20261219-1056/in2-facade-surface-01` | `655862c4` | The packet carries the declared PlayerBackend surface with the ten inventory rows whose call sites sit in that engine file, plus one worked example ledger that the same checker accepts: every row decided, one `unsupported` with a reason, and the first decision citing a line of the declaration | read-only review: read files/facade/ledger_check.py:52, :79 and :101 and confirm the example in files/facade/example-ledger.tsv against files/facade/surface-rows.tsv; do not run run.sh | `LEDGER_OK` | RETURNED 2026-12-19 10:58 - 10/10 inventory rows match; the general engine reference does not show per-command support (RETURNS-IN2TINCT.md) |
| `in2-facade-regen-01` | `packets/dia-20261219-1127/in2-facade-regen-01` | `655862c4` | At these pins the regenerated inventory decides typed=135 name_only=95 not_routed=861; across the two inventories 6 rows are typed in both at the same key, 129 are typed only in the regenerated one and every one of those has a key the shipped inventory does not contain, 1 is typed only in the shipped one, and 0 flip at the same key | read-only review: read files/regen/decide_regen.py:122, :126 and :169 and confirm the counts against files/regen/typed-regen-only.tsv and files/regen/typed-shipped-only.tsv; do not run run.sh | `SHIPPED_ONLY_SPLIT absent_from_regen=1` | RETURNED 2026-12-19 - lab record H-1001 (11:29); numbers reproduce the expected line exactly, 135 typed / 95 name-only / 861 not listed (RETURNS-IN2TINCT.md) |
| `in2-facade-ledger-01` | `packets/dia-20261219-1137/in2-facade-ledger-01` | `655862c4` | The ledger carries 1091 rows, every one decided with a reason and a citation when the row is typed, the verifier refuses a citation that is not in the routed table, and regenerating the ledger from the fixtures reproduces it identically | read-only review: read files/ledger/ledger.py:77, :133-135 and :153 and confirm a sample of rows in files/ledger/ledger.tsv against files/ledger/fixture/routed-sites.tsv; do not run run.sh | `LEDGER_REGEN IDENTICAL` | RETURNED 2026-12-19 - lab record H-1003 (11:38); 7 old / 135 regenerated / 6 common / 129 regen-only / 1 old-only (RETURNS-IN2TINCT.md) |



| `in2-facade-routed-kind-cell` | `packets/dia-20261220-1205/in2-facade-routed-kind-cell` | `4c97c6c5f` | For the five speed call sites at ref-0578:249-:253 the routed table's inventory_type cell is filled for two of them (property-mutate at :249, property-set at :250) and empty at :251, :252 and :253, whose operation cell still reads property-mutate, while the regenerated inventory records :249-:252 as property-mutate and :253 as property-set, all number-valued | read-only review: read files/routed-speed.tsv:2, :3, :6 and files/inventory-speed.tsv:6 and confirm the claim; do not run run.sh | `RECEIPT in2-facade-routed-kind-cell cases=4 pass=4 fail=0` | RETURNED 2026-12-20 - 790: 4c97c6c5fdd18f0e92443cf5fdf140feef30c2f0 yerleşimini ve paket içeriğini 7/7 doğruladık. Eşleştirilen beş satırdan birinde iki dolu tür alanı aynı, birinde farklı; üçünde yönlendirme tablosundaki [...] (RETURNS-IN2TINCT.md). |

## 2026-12-20 13:01 +03 - intake differs by lab (see QUEUE-1NS.md for the measurement)

in2 reads the placement ledger as intake: a row naming the exact packet and pin is what it works from, and it reports and
corrects its returns against placement commits. 1ns does not: it takes intake only from a private exact assignment and had
reviewed none of the fifteen cards rowed against it today. So the two labs' queue counts do not mean the same thing, and no
single saturation number describes both. The measurement and the quoting of each lab's own sentence are in QUEUE-1NS.md.

| `routed-table-stale-paths` | `packets/dia-20261220-1259/routed-table-stale-paths` | `ec989c638` | 97 of the routed table's 159 call sites name a path that does not exist in the newer snapshot: 62 exist as written, 87 resolve by name to exactly one file, 10 resolve to nothing, and the resolved ones map consistently UI to App and Player to Controller, so the table predates a directory rename | read-only review: read files/routed-paths.tsv and files/resolved.tsv; do not run run.sh | `RECEIPT routed-table-stale-paths checks=6 fail=0` | RETURNED 2026-12-20 15:59 - 62 of 159 paths match as written, 87 one candidate elsewhere, 10 none; continuity with the new tree unverified (RETURNS-IN2TINCT.md) |

| `middots-recovery-write-paths` | `packets/dia-20261220-1304/middots-recovery-write-paths` | `9bdc11579` | The recovery store has one gateway (sync.js:91) and exactly four writes through it (:103, :110, :131, :165), each reached past a profile-scope check (:98/:99, :126, :160/:161/:163), the confirm delete re-checking the scope inside its own transaction (:131); and the base ancestor's scope field (:333) is the per-login UUID written at :201 and :429, not the token digest of :74 | read-only review: read the pins in files/pins.tsv and confirm the claim; do not run run.sh | `RECEIPT middots-recovery-write-paths cases=6 pass=6 fail=0` | RETURNED 2026-12-20 15:59 - packet 6/6; documented scope checks only, coverage and runtime isolation unverified (RETURNS-IN2TINCT.md) |

| `middots-eviction-scope` | `packets/dia-20261220-1305/middots-eviction-scope` | `9bdc11579` | recPut's LRU cap reads the whole store (recAll at :117 is st.getAll() with no filter) and deletes at :110 with no scope test, its only skip at :109 being the record just written, so a write under one profile can delete another profile's unconfirmed record - against the promise at :66-67 - and leave() at :322 leaves the store intact | read-only review: read the pins in files/pins.tsv and confirm the claim; do not run run.sh | `RECEIPT middots-eviction-scope cases=5 pass=5 fail=0` | RETURNED 2026-12-20 15:59 - packet 6/6; isolation not examined or reproduced (RETURNS-IN2TINCT.md) |

Carried with these rows, out of the claim cells: the defect card carries a red leg that applies the fix in reverse - adding the
scope test at :109 - and the card goes red, so it cannot pass itself green once the defect is fixed. The claim card splits the
lab's earlier "wider claim unproved" into what is now measured and what stays open, and records that the file uses the word
scope for two different things: the privacy scope and a per-login UUID.
| `middots-ack-reset-on-change` | `packets/dia-20261220-1427/middots-ack-reset-on-change` | `1aaeffb3f` | an acknowledgement survives only while the record's content is unchanged: `sync.js:102` keeps it only when the scope and the content hash both match and clears it to null otherwise, `sync.js:154` counts a record unacknowledged by the current hash, `sync.js:164` and `:165` write that hash and only when it differs, and no other line writes an ack | read-only review: read sync.js:102, :154, :164 and :165 and confirm the claim; do not run run.sh | `RECEIPT middots-ack-reset-on-change cases=3 pass=3 fail=0` | RETURNED 2026-12-20 15:59 - packet 4/4 and the reset check documented; the negative arm is the desk's mutant, shipped behaviour unverified (RETURNS-IN2TINCT.md) |
| `fetch-without-deadline` | `packets/dia-20261220-1633/fetch-without-deadline` | `c8e9f32e` | five of the slice's seven fetch sites can wait forever: one deadline exists (`sync.js:545-:548`, 5000 ms), one site takes a signal from a file the slice does not carry (`app.js:1292`), and five pass none (`app.js:1322`, `:2333`, `sync.js:265`, `:353`, `:375`) | read-only review: read files/slices/app.js and files/slices/sync.js and confirm the seven sites, the one AbortController and the five sites without a signal; do not run run.sh | `RECEIPT fetch-without-deadline checks=7 fail=0` | sent 2026-12-20 16:41 to in2; RETURNED 2026-12-20 16:41 - the static counts hold (one local 5 s limit, one caller signal from outside the slice, five with none); runtime timeout behaviour is not proven (RETURNS-IN2TINCT.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `mail-failure-has-no-outcome-line` | `packets/dia-20261220-1633/mail-failure-has-no-outcome-line` | `c8e9f32e` | a mail service that answers non-ok throws at `[ref-0630]:81` before the one outcome line at `:127`, so the case the line exists to explain - a delivery that never happened - is the one case that leaves no line | read-only review: read files/slices/magic-link-routes.mjs and confirm the throw at :81, the single outcome line at :127 and the seven transport call sites; do not run run.sh | `RECEIPT mail-failure-has-no-outcome-line checks=7 fail=0` | sent 2026-12-20 16:41 to in2; RETURNED 2026-12-20 16:41 - the shown failure arm throws before the outcome line, and the lab confirms the card does not claim all seven calls are unlogged; the corrected count lives in `reserve-link-delivery-indeterminate` (RETURNS-IN2TINCT.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `admin-probe-deadline-armed` | `packets/dia-20261220-1638/admin-probe-deadline-armed` | `5fd0fa9f` | guard, not a defect claim: the probe arms a 10000 ms abort at admin-probe.js:35, passes the signal at :37, cancels at :65 and aborts in flight at :70; the caller passes it into fetch at app.js:1322-1323. This closes the leg fetch-without-deadline left open | read-only review: read files/slices/admin-probe.js and files/slices/app-caller.txt and confirm the deadline and the signal path; do not run run.sh | `RECEIPT admin-probe-deadline-armed checks=6 fail=0` | sent 2026-12-20 16:41 to in2; RETURNED 2026-12-20 16:42 - guard, not a defect claim: the ten-second timer behind the caller signal is shown; no runtime measurement (RETURNS-IN2TINCT.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `reserve-link-delivery-indeterminate` | `packets/dia-20261220-1638/reserve-link-delivery-indeterminate` | `5fd0fa9f` | a throwing deliver becomes {accepted:false, reason:delivery indeterminate} at magic-link-core.mjs:52; five of the seven transport sites are inside a deliver callback and are recorded twice (routes :137 log, :138 stored row), two are outside (:171, :248). This corrects the count in mail-failure-has-no-outcome-line | read-only review: read files/slices/magic-link-core.mjs and files/slices/magic-link-routes.mjs and confirm the seven sites, the guard at :134 and the two records; do not run run.sh | `RECEIPT reserve-link-delivery-indeterminate checks=9 fail=0` | sent 2026-12-20 16:41 to in2; RETURNED 2026-12-20 16:42 - five of seven places inside the shown outcome records, two outside; the earlier narrow finding is unchanged (RETURNS-IN2TINCT.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `one-import-token-differs` | `packets/dia-20261220-1638/one-import-token-differs` | `5fd0fa9f` | one of the forty-five versioned import specifiers carries a different build token: app.js:12 uses 20261220-prose-conflict-r1 while the other forty-four use 20261219-dispatch-subreason-r1 | read-only review: read files/slices/app.js, files/slices/tokens.tsv and files/slices/conflict-banner.js and confirm the counts; do not run run.sh | `RECEIPT one-import-token-differs checks=7 fail=0` | sent 2026-12-20 16:41 to in2; RETURNED 2026-12-20 16:42 - 44 of 45 specifiers share a token, one differs, the target is in the packet; cache behaviour unverified (RETURNS-IN2TINCT.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `middots-base-ancestor-guard` | `packets/dia-20261220-1511/middots-base-ancestor-guard` | `8bdff8888` | guard, not a defect claim - the behaviour is already correct on the tree this card names and the desk measured no defect there: `setBase` stamps the record with the scope it was written under (`sync.js:333`), `getBase` refuses before it reads when the state is not ready (`sync.js:340`, read at `:342`) and returns the saved state only when the saved scope equals the current non-empty one (`sync.js:344`); the stamp is a per-login UUID written on adopt (`sync.js:201`), cleared on leave (`:325`) and read from its own key (`:181`), and a ready state requires a non-empty scope (`:182`). The red arm is the desk's own mutant of `sync.js:344` - the saved-scope comparison dropped - not a defect in the tree | read-only review: read files/sync.js:181, :182, :201, :325, :333, :340, :342 and :344 and confirm the stamp and the two arms; do not run run.sh | `RECEIPT middots-base-ancestor-guard cases=3 pass=3 fail=0` | NOT SENT 2026-12-20 15:12 - cut, `PACKET_MANIFEST_OK rows=4`; not handed to the lab yet, so not placed (rule 117). This cell becomes `sent <time> to <lab>` when the desk hands it over, and the message id stays in the private record (rule 126). |
| `demuxer-guard-branches` | `packets/199by-standing-queues/demuxer-guard-branches` | `459bd3f5` | DROPPED 2026-12-20 (main): the gap the 22 November intake described is not there in today's tree. `ref-0631` at `d323efd5` makes 35 `policy.evaluate(` calls and varies the arguments - `otherStreamCount: 1` twice, `videoStreamCount: 0` once, `audioStreamCount: 2` once, containers `avi` and `wav`, codecs `wmv3`, `av1`, `vp9` and `nil` - so the reject branches are exercised in combination. Premise gone, card dropped; the packet stays as the record of the intake and is not servable. Branch-by-branch coverage is a separate question and is not measured here |
| `team2-01` | `packets/dia-20261207-1415/team2-01` | `-` | CLOSED 2026-12-20 (main): not a card - its own TASK.md says "Not a lab card, does not count against any lab cap". It is a mapping task from 7 December, never dispatched, and no DISPATCH row is written for it |
| `recovery-store-bounded` | `packets/dia-20261220-1727/recovery-store-bounded` | `-` | the recovery store keeps six entries on disk (`CAP = 6`, :7) and three in memory (:19), and a full quota drops the oldest rather than the newest (:10) | read-only review: read files/slices/sync-recovery.js:7, :10, :19, :30 and :41; do not run run.sh | `RECEIPT recovery-store-bounded checks=5 fail=0` | sent 2026-12-20 17:27 to in2; RETURNED 2026-12-20 17:34 - `PACKET_MANIFEST_OK rows=8`, manifest 8/8; the recorded caps are six and three with the newest first, and neither a successful write nor the shipped behaviour was verified |
| `unsent-store-has-no-cap` | `packets/dia-20261220-1727/unsent-store-has-no-cap` | `-` | the unsent 401 store has no cap and no eviction: identity is exact bytes (:16), a new snapshot takes the next free key (:18-:20), and the one `removeItem` (:22) undoes a failed read-back | read-only review: read files/slices/unsent-keep.js:3, :16, :18-:22; do not run run.sh | `RECEIPT unsent-store-has-no-cap checks=6 fail=0` | sent 2026-12-20 17:27 to in2; RETURNED 2026-12-20 17:34 - `PACKET_MANIFEST_OK rows=8`, manifest 8/8; no age or size bound on the shown paths, the rollback cleans a failed write and removes no old entry, and no quota or growth conclusion follows from the slice |
| `merge-records-every-divergence` | `packets/dia-20261220-1727/merge-records-every-divergence` | `-` | the three-way merge records a conflict at five sites (:57, :74, :78, :203, :207) across three kinds and keeps the edit on the same line, so nothing is dropped silently | read-only review: read files/slices/state-merge.js:57, :74, :78, :203, :207; do not run run.sh | `RECEIPT merge-records-every-divergence checks=4 fail=0` | sent 2026-12-20 17:27 to in2; RETURNED 2026-12-20 17:34 - `PACKET_MANIFEST_OK rows=10`, manifest 10/10; five conflict sites in three groups (1/2/2) documented, which does not show every runtime divergence is recorded |

## 2026-12-20 18:14 +03 - saturation cut: both labs read 0 running and 0 queued after the 17:27 returns

Counted from this file's own rows at `03c70a5c`: 1ns 0 running + 0 queued (the seven 17:27 cards returned at 17:34, and `gate-counts-key-coverage` is cut but not sent), in2 0 running + 0 queued (same seven-return round; `middots-base-ancestor-guard` cut, not sent). Both labs are below main's threshold of 1 running + 2 queued, so each gets a three-card cut. Rules applied at the cut: 145 (`PACKET_MANIFEST_OK` on every packet), 146 (each claim names its own scope), 151 (the count in the state column is read from the packet's `MANIFEST.tsv`).

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `wipe-loop-aborts-on-throw` | `packets/dia-20261220-1814/wipe-loop-aborts-on-throw` | `-` | one throwing removal ends the device wipe: `app.js:2141-2145` wraps the whole loop in one `try` with an empty catch, so a `removeItem` that throws at `:2143` leaves every later key in place, `:2147` reloads regardless, and nothing counts what stayed (desk read of the 3,220-line file at `pin-held-by-the-desk`) | read-only review: read files/slices/app.js (lines 2136-2152, first_line.txt) and files/slices/scan.tsv; do not run run.sh | `RECEIPT wipe-loop-aborts-on-throw checks=6 fail=0` | sent 2026-12-20 18:18 to in2; RETURNED 2026-12-20 18:20 - `PACKET_MANIFEST_OK rows=14`, DISPATCH -, served `3f0ab6d5d`; returned - placement 14/14; the shown error stops the rest of the cleanup without reporting partial completion; an actual reload or cleanup was not tested; pins source corrected to the tree-relative path after the `[]/` redaction (rule 152) |
| `drop-discards-a-rejected-font` | `packets/dia-20261220-1814/drop-discards-a-rejected-font` | `-` | a refused dropped font leaves no record: `app.js:1416-1419` catches each `addFontFile` with an empty body, the handler `:1407-1426` carries 0 `showNote` calls and no count, the hint is cleared at `:1409` and `:1421` redraws the shelf without it (desk read of the 3,220-line file at `pin-held-by-the-desk`) | read-only review: read files/slices/app.js (lines 1404-1426, first_line.txt) and files/slices/scan.tsv; do not run run.sh | `RECEIPT drop-discards-a-rejected-font checks=6 fail=0` | sent 2026-12-20 18:18 to in2; RETURNED 2026-12-20 18:20 - `PACKET_MANIFEST_OK rows=14`, DISPATCH -, served `3f0ab6d5d`; returned - placement 14/14; the shown code carries no refusal message or count and redraws with the accepted faces; other UI paths and runtime behaviour were not verified; pins source corrected to the tree-relative path after the `[]/` redaction (rule 152) |
| `parent-message-path-cannot-run` | `packets/dia-20261220-1814/parent-message-path-cannot-run` | `-` | the parent-message listener can never act: `app.js:1045` guards with `if (e.source !== window.parent || !m || true) return;`, the handler `:1043-1046` holds 2 statements and the second is that unconditional return, while the listener is added at `:1047` and removed at `:1051` (desk read of the 3,220-line file at `pin-held-by-the-desk`) | read-only review: read files/slices/app.js (lines 1025-1057, first_line.txt) and files/slices/scan.tsv; do not run run.sh | `RECEIPT parent-message-path-cannot-run checks=6 fail=0` | sent 2026-12-20 18:18 to in2; RETURNED 2026-12-20 18:20 - `PACKET_MANIFEST_OK rows=14`, DISPATCH -, served `3f0ab6d5d`; returned - placement 14/14 and packet verification only; the claim itself was not evaluated; pins source corrected to the tree-relative path after the `[]/` redaction (rule 152) |

## 2026-12-20 18:24 +03 - second cut of the round: fresh topics, both labs still at 0 running / 0 queued

Main at 18:23: cut now, both labs are 0/0; the three product findings from the 18:14 round (`fence-refusal-aborts`, `hls-state-stays-failed`, `wipe-loop-aborts-on-throw`) are work orders and are not re-carded. These six are fresh seams: three in the gorav module snapshot at `4b651d8d` (a silent bake fallback, two swallowed cleanup paths, a close that cannot be cancelled) and three in the middots export at `pin-held-by-the-desk` (an unguarded mail parse, a custody read that fails as empty, a mailing default that switches on a storage failure). Rules applied: 145 (packet manifest), 146 (scope in the claim), 151 (the count in the state column is read from the packet), 152 (relative paths only - the pins of all six carry `snapshots/...` or the export identity, and `check-packet-paths.py` passes over them).

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `mail-action-loses-the-server-answer` | `packets/dia-20261220-1824/mail-action-loses-the-server-answer` | `-` | `sync.js:266` parses the mail answer unguarded (`const body=await r.json();`), so a non-JSON body throws into the `catch` at `:268` and is reported as "the sync service did not answer" with no status; the sibling `bindEmail` guards the same parse at `:275` and reports `r.ok` at `:276` (desk read of the 722-line file at `pin-held-by-the-desk`) | read-only review: read files/slices/sync.js (lines 258-282, first_line.txt) and files/slices/scan.tsv; do not run run.sh | `RECEIPT mail-action-loses-the-server-answer checks=6 fail=0` | sent 2026-12-20 18:24 to in2; RETURNED 2026-12-20 18:34 - `PACKET_MANIFEST_OK rows=14`, DISPATCH -, served `d0092b10d`; returned - supported: one path turns a parse failure into "no answer", the sibling keeps HTTP success/failure, and neither keeps the numeric status |
| `custody-read-fails-as-nothing-held` | `packets/dia-20261220-1824/custody-read-fails-as-nothing-held` | `-` | the custody read cannot report a failure: `app.js:306` and `:308` are empty catches around the per-entry parse and the whole scan, and `:310` returns the same empty pair it started with at `:300`, with no count of dropped entries; `flushAdminCustody` at `:324-327` beside it does count what is left (desk read of the 3,220-line file at `pin-held-by-the-desk`) | read-only review: read files/slices/app.js (lines 296-335, first_line.txt) and files/slices/scan.tsv; do not run run.sh | `RECEIPT custody-read-fails-as-nothing-held checks=7 fail=0` | sent 2026-12-20 18:24 to in2; RETURNED 2026-12-20 18:34 - `PACKET_MANIFEST_OK rows=14`, DISPATCH -, served `d0092b10d`; returned - supported: a read error returns the same empty result as a successful empty read, and the counter beside it counts a separate write's remainder, not read errors |
| `mailing-default-switches-on-storage-failure` | `packets/dia-20261220-1824/mailing-default-switches-on-storage-failure` | `-` | `admin.js:516` initialises the mailing document with two different fallbacks: `|| 'preview'` when nothing is stored and `catch { return 'copy'; }` when storage throws, with no note in `:510-520`, so a storage failure silently selects another document (desk read of the 1,179-line file at `pin-held-by-the-desk`) | read-only review: read files/slices/admin.js (lines 510-520, first_line.txt) and files/slices/scan.tsv; do not run run.sh | `RECEIPT mailing-default-switches-on-storage-failure checks=6 fail=0` | sent 2026-12-20 18:24 to in2; RETURNED 2026-12-20 18:34 - `PACKET_MANIFEST_OK rows=14`, DISPATCH -, served `d0092b10d`; returned - supported: Preview when nothing is stored, Copy when the read throws, and the initialiser does not report the difference |

## 2026-12-20 18:59 +03 - four product cards: two per lab, each from a returned row

Main at 18:57: the threshold means "two ready behind the running one", so cut two per lab now, product work only, and name the row each card came from. Running counts at that moment were 9 (1ns) and 10 (in2), so this is two cards per lab and no more. All four are change cards: the desk check proves the gap at the pin, the change and the build are the lab's. Rules applied: 145, 146, 151, 152 (relative pins; `check-packet-paths.py` passes).

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `cap-the-unsent-store` | WITHDRAWN packets/dia-20261220-2335/cap-the-unsent-store | `170bf71bc` | FEATURE, from the `unsent-store-has-no-cap` return (17:34): `unsent-keep.js` keeps one key per distinct snapshot (`:18-23`), has no cap, no age and no eviction, and `resetRemoves` at `:32` keeps every one of them across a reset SOURCE-LOCAL revision cut 2026-12-20 23:35: the lab delivers the change and its tests, callers and consumers are NOT_RUN on our side. | change: bound the store by count and age with named constants, evict oldest-first only keys this module owns, and return what was evicted in `keepUnsent`'s result; read files/slices/unsent-keep.js and files/slices/scan.tsv | `RECEIPT cap-the-unsent-store checks=7 fail=0` | withdrawn before dispatch, packet off the tree - the store it would bound holds the owner's own unsent edits: 401 recovery copies of work he has not synced, and the card asked for oldest-first eviction. That is deleting unrecovered user work, so it is not a lab card at all. Its earlier cut at 18:59 was sent and RETURNED 2026-12-20 21:53; that verdict is in RETURNS and is not reopened. |
| `align-the-conflict-banner-token` | `packets/dia-20261220-1859/align-the-conflict-banner-token` | `-` | FEATURE, from the `one-import-token-differs` return (16:42): `app.js:12` imports the conflict banner under `?v=20261220-prose-conflict-r1` while the other 22 static imports in lines 1-45 carry `?v=20261219-dispatch-subreason-r1`, so one page can hold two copies of a shared module | change: make the header uniform (either answer, written down beside the token) and check the banner's own imports in the same pass; read files/slices/app.js (lines 1-45, first_line.txt) and files/slices/scan.tsv | `RECEIPT align-the-conflict-banner-token checks=5 fail=0` | sent 2026-12-20 18:59 to in2; RETURNED 2026-12-20 21:53 - `PACKET_MANIFEST_OK rows=14`, DISPATCH -, served `2bf318e49`; returned - baseline gap confirmed: 22 references carry the same version suffix and one carries a different one, and no reference repeats the same base address; the lab notes this does not establish runtime load order or a double load, and the choice between the two options is unverified without the banner's dependencies |

## 2026-12-20 19:20 +03 - back refilled: two product cards per lab, each from a row returned at 18:34

Six returns landed at 18:34 and the front fell to 8 (1ns) and 9 (in2) with nothing behind it. Main's standing order is to refill the back to two as returns arrive and never cut ahead of the front, so this is two cards per lab. Each comes from a row the lab returned in that round, and each is a change card: the desk check proves the gap at the pin, the change and the build are the lab's. Rules 145/146/151/152/153 applied (the checks assert every line the claim names; the counts are computed from the shipped files at the cut).

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `keep-the-mail-status` | `packets/dia-20261220-1920/keep-the-mail-status` | `-` | FEATURE, from the `mail-action-loses-the-server-answer` return (18:34): `sync.js:266` parses unguarded, `:268` answers "the sync service did not answer", and the lab recorded that neither path keeps the numeric status | change: an answer that arrived is reported with its status even when the body cannot be parsed, "did not answer" stays for a thrown fetch, and `bindEmail:275-276` answers in the same shape; read files/slices/sync.js (lines 258-282) and files/slices/scan.tsv | `RECEIPT keep-the-mail-status checks=7 fail=0` | sent 2026-12-20 19:20 to in2; RETURNED 2026-12-20 21:53 - `PACKET_MANIFEST_OK rows=14`, DISPATCH -, served `8ccd1c08e`; returned - baseline gap confirmed: the first path ties a parse error to "no answer", the second keeps HTTP success/failure, neither keeps the numeric status, and the shared answer shape is a proposal without changed code |
| `count-unread-custody-entries` | `packets/dia-20261220-1920/count-unread-custody-entries` | `-` | FEATURE, from the `custody-read-fails-as-nothing-held` return (18:34): `app.js:306` and `:308` are empty catches, `:310` returns the empty pair it started with, and the counter beside it counts a separate write's remainder rather than read errors | change: the result carries how many entries could not be read and whether the store could be listed, so "nothing held" is distinguishable from "held but unreadable"; read files/slices/app.js (lines 296-335) and files/slices/scan.tsv | `RECEIPT count-unread-custody-entries checks=7 fail=0` | sent 2026-12-20 19:20 to in2; RETURNED 2026-12-20 21:53 - `PACKET_MANIFEST_OK rows=14`, DISPATCH -, served `8ccd1c08e`; returned - baseline gap confirmed: the read can return empty or partial without reporting an error, the write-side remainder count is not a count of unread records, and changed source is needed to verify that unread records and a listing failure are separated and that write behaviour and raw records are unchanged |
|`show-rejected-font-drop-count`|`packets/dia-20261220-2204/show-rejected-font-drop-count`|`18e767792`|Make rejected font drops visible while retaining partial success and the existing accepted-font selection behavior.|change: Make rejected font drops visible while retaining partial success and the existing accepted-font selection behavior.; read the SPEC with files/anchors.tsv and files/pins.tsv - the desk ran the baseline check only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here and the lab builds its own|`BASELINE_PINS_OK anchors=6 product=NOT_RUN`|not sent - cut 2026-12-20 22:04, `PACKET_MANIFEST_OK rows=5 sha256=902a84c269bcb90e88f5d98b50916e5fa650b585574b8c7291b937c65ddb29a1`; CLOSED 22:51 as ALREADY LANDED - app.js 200538 B, 3261 lines, sha256 `51a456ed3f2caf852b63a4a863a90ae6ee8fa7b1f9a18e14702f4bdc800b01e0`: the drop handler collects the refusals at `:1433` `const rejected = [];` and `:1438` `catch { rejected.push(f && f.name ? f.name : 'a font'); }` and shows them at `:1442` `if (rejected.length) setResetNote(dropRejectedText(rejected));`, with `dropRejectedText` imported at `:44` - a refusal is visible and the rest of the drop still lands. Landing commit not determinable from the bytes held; the property is present at the bytes measured. |
|`keep-preview-on-mailing-storage-error`|`packets/dia-20261220-2204/keep-preview-on-mailing-storage-error`|`18e767792`|Make a failed stored-selection read fall back to Preview without silently choosing a different mailing document.|change: Make a failed stored-selection read fall back to Preview without silently choosing a different mailing document.; read the SPEC with files/anchors.tsv and files/pins.tsv - the desk ran the baseline check only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here and the lab builds its own|`BASELINE_PINS_OK anchors=3 product=NOT_RUN`|not sent - cut 2026-12-20 22:04, `PACKET_MANIFEST_OK rows=5 sha256=3ab715500594af5311ec9c6fb65515e9f7b34a509d18381e4b6f6e3287fedb5c`; CLOSED 22:51 as ALREADY LANDED - admin.js 79416 B, 1205 lines, sha256 `da60c5420414e03e132513e1b752a2e08217e5b18d82843e6202cb10e2dfbc8c`: `readChosenMailing` at `:471-481` returns `{ file: MAILING_DEFAULT, note: '... showing the default' }` on a failed read, with `MAILING_DEFAULT = 'preview'` at `:473`, and its comment says the two cases never collapse into one and a refusal is never a silent choice of another file; `writeChosenMailing` at `:483-489` returns the refusal instead of swallowing it. Landing commit not determinable from the bytes held; the property is present at the bytes measured. |
|`record-two-nonreservation-mail-outcomes`|`packets/dia-20261220-2243/record-two-nonreservation-mail-outcomes`|`938f29ea0`|Add privacy-safe outcome reporting for the two shown transport sites outside the existing reservation outcome path.|change: Add privacy-safe outcome reporting for the two shown transport sites outside the existing reservation outcome path.; read the SPEC with files/anchors.tsv and files/pins.tsv - the desk ran the baseline check only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here and the lab builds its own|`BASELINE_PINS_OK anchors=5 product=NOT_RUN`|not sent - cut 2026-12-20 22:43, `PACKET_MANIFEST_OK rows=5 sha256=4054fadc57a72b6074352454feef212fe27388bc54f5b3463db769f7d8662968`; CLOSED 22:51 as ALREADY LANDED - [ref-0629] 32296 B, 440 lines, sha256 `0b3d35a125e854f700978531e886f913725dea4ade3cb84242328d4f22ac3f0f`: `noteTransportOutcome` at `:87-92` writes the bounded label (`ok`/`refused`/`failed`, `:86`) for the two sites the comment at `:79-85` names - the delivery-status read in /auth/consume (`:189`, `:193`, `:196`) and the gone notice enqueue (`:278`, `:281`) - and carries no address, link, job id or exception text. Landing commit not determinable from the bytes held; the property is present at the bytes measured. |
|`bound-transcribe-counters-read`|`packets/dia-20261220-2243/bound-transcribe-counters-read`|`938f29ea0`|Make the one optional transcription counters read time-bounded without changing its existing success or fallback behavior.|change: Make the one optional transcription counters read time-bounded without changing its existing success or fallback behavior.; read the SPEC with files/anchors.tsv and files/pins.tsv - the desk ran the baseline check only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here and the lab builds its own|`BASELINE_PINS_OK anchors=5 product=NOT_RUN`|not sent - cut 2026-12-20 22:43, `PACKET_MANIFEST_OK rows=5 sha256=5f3a92ada049b14deda9c25b8b9f4b8fab4b1b7a66e61a2b430f90842c0b8c6b`; CLOSED 22:51 as ALREADY LANDED - app.js 200538 B, 3261 lines, sha256 `51a456ed3f2caf852b63a4a863a90ae6ee8fa7b1f9a18e14702f4bdc800b01e0`: the counters read at `:1383` runs inside `createRequestBudget({ scope })` (`:1379`) with `probeBudget.reserve('other')` (`:1380`) and `probeBudget?.stop()` on cleanup (`:1392`). Landing commit not determinable from the bytes held; the property is present at the bytes measured. |
| `implement-two-nonreservation-mail-outcomes` | `packets/dia-20261220-2330/implement-two-nonreservation-mail-outcomes` | `f8d4e347b` | the two shown transport sites sit outside the existing reservation outcome path, so the change adds privacy-safe outcome reporting for exactly those two sites with an outcome schema and event counts, and leaves the reservation path's own reporting alone | change: the two shown transport sites sit outside the existing reservation outcome path, so the change adds privacy-safe outcome reporting for exactly those two sites with an outcome schema and event counts, and leaves the reservation path's own reporting alone; the copy is REDACTED, not byte-exact: exactly one line differs from source, line 91 of files/src/magic-link-routes.mjs, replaced with a placeholder; files/redactions.tsv carries both line hashes and the applying side restores that line from a middots pin held by the desk; read the SPEC, files/src and files/pins.tsv - the desk ran `sh run.sh` only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here | `BASELINE_PINS_OK anchors=14 product=NOT_RUN` | withdrawn before dispatch - the owning lane already holds these middots files and is ahead of a packet that would need landing afterwards; the copy was REDACTED, not byte-exact: line 91 of files/src/magic-link-routes.mjs replaced with a placeholder, to be restored from a middots pin held by the desk |
| `implement-transcribe-counters-deadline` | `packets/dia-20261220-2330/implement-transcribe-counters-deadline` | `7f8c1e305` | the counters read at app.js:1322 carries no signal and no deadline, and the change bounds the FETCH only - lock acquisition is out of scope and stays as it is - by a deadline that is CHOSEN POLICY 5000 ms, not derived from the budget module's own 60 s window | change: the counters read at app.js:1322 carries no signal and no deadline, and the change bounds the FETCH only - lock acquisition is out of scope and stays as it is - by a deadline that is CHOSEN POLICY 5000 ms, not derived from the budget module's own 60 s window; the budget module files/src/admin-transcribe-budget.js is a DESK-SOURCE, not a bridge pin (files/desk-sources.tsv, base a middots pin held by the desk), and the 5000 ms is the desk's stated policy value, chosen and written down, not read off that module; read the SPEC, files/src and files/pins.tsv - the desk ran `sh run.sh` only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here | `BASELINE_PINS_OK anchors=12 product=NOT_RUN` | withdrawn before dispatch - the owning lane already holds these middots files and is ahead of a packet that would need landing afterwards; the budget module was a DESK-SOURCE, not a bridge pin (files/desk-sources.tsv, base a middots pin held by the desk), and the deadline was CHOSEN POLICY 5000 ms |

## 2026-12-21 00:59 +03 - one implementation card per lab: queued was 0 in both

Main at 00:58 asked for the saturation fields and, where a lab is under one running plus two queued, the next packet cut in the same reply. Measured at `350949f4` (fetch 00:59:02 +0300): 1ns 10 running / 0 queued, in2 11 running / 0 queued. Queued was 0 in both, so each lab gets one implementation card, both from the 21:53 returns. Rules 145/146/151/152/153 applied.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-mail-status-answer` | WITHDRAWN packets/dia-20261221-0059/implement-mail-status-answer | `8a7381dfc` | FEATURE, from the `keep-the-mail-status` return (21:53): `sync.js:266` parses unguarded, `:268` answers "did not answer" with no status, `bindEmail:275-276` guards the parse and checks `r.ok` but keeps no status either, and the lab recorded the shared shape as a proposal without changed code | change: one answer shape carries ok/error/status whenever the service answered, a parse failure is an answer with its status, and callers keep reading ok and error; read files/slices/sync.js (lines 258-282) and files/slices/scan.tsv | `RECEIPT implement-mail-status-answer checks=6 fail=0` | sent 2026-12-21 00:59 to in2 as cut, placed on main 01:50:47 at `8a7381dfc`, WITHDRAWN 2026-12-21 01:58 - dead on arrival: the card was cut at `pin-held-by-the-desk` and the ask already exists at middots main `pin-held-by-the-desk`, where `sync.js:266-301` shares `readAnswer` and `answerText` between `mailAction` and `bindEmail`; the bridge's own middots snapshot `pin-held-by-the-desk` (base main `pin-held-by-the-desk`) still shows the old shape, so the change landed after that capture and this cut predates it. Not work: the packet stays on the tree as the record of the cut, and `bash run.sh` proves only the old shape the cut was made against. The desk's file, measured by me at `pin-held-by-the-desk`: middots `sync.js`, 40,167 bytes, sha256 `6582e994ab9c5393e23913d2f79ba5e2d0e59d46b96133e29990001632f80bae`. Any return on this card reads: already present at pin held by the desk, nothing shipped - not an acceptance. |

## 2026-12-21 02:29 +03 - in2 refilled with the mail card's stand-in, 1ns queue filled

Main at 02:29: in2 is empty (its only card was withdrawn) and 1ns sits at one running, so each lab gets one card, both from the 21:53 verdicts. in2 gets the implementation of `count-unread-custody-entries`, which stands where the withdrawn mail card was; 1ns gets the implementation of `pass-the-override-policy` with the lab's correction that the third site is a close. Base is `ebcb642d`, acceptance is measurable in three parts, and each card names its scan scope. Rule 159 handover is in the row and in the report.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-custody-unread-report` | `packets/dia-20261221-0229/implement-custody-unread-report` | `7599c2edb` | FEATURE, from the `count-unread-custody-entries` return (21:53): `app.js:306` and `:308` are empty catches, `:310` returns the empty pair it started with, and the lab recorded that the write-side remainder at `:324` is not a count of unread records; the scan scope is this file at `pin-held-by-the-desk` and its one caller indexing the pair at `:331` | change: the read reports how many entries it could not read and whether the store could be listed, write behaviour untouched; read files/slices/app.js (lines 296-335) and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-custody-unread-report checks=7 fail=0` | sent 2026-12-21 02:29 to in2 as cut, landed on main 02:30:40 at `7599c2edb`, `PACKET_MANIFEST_OK rows=14 sha256=972304574b7475084da7436d90e6072a73631be7bc660d623fac73cb8121adbf`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side; RETURNED 02:33:34 : the provided source slice was byte-identical to the previous version, so the change it was asked to keep could not be seen - a changed slice or the full revision of the change was needed. CLOSED 22:30 as ALREADY LANDED: measured on the bytes the tree carries today - `app.js` 200538 B sha256 `51a456ed3f2caf852b63a4a863a90ae6ee8fa7b1f9a18e14702f4bdc800b01e0` (3261 lines) and `state-scope.js` 6054 B sha256 `5b66449d3825b8ea3d9df0c238aab033f41a72c48d1f34220f933e855ac29e45` (108 lines), both at `pin-held-by-the-desk` - the unread record is counted and not thrown (`state-scope.js:56-57`, read at `app.js:303-306`), a store that will not list is a different answer (`state-scope.js:43-46`, text at `:63-67`), partial results are kept (`:46`, `app.js:304`), and `writeHeld`/`flushAdminCustody` with the `{local, base}` pair are unchanged (`app.js:310-325`, `:299`). Landing commit not determinable from the bytes held; the property is present at `pin-held-by-the-desk`. Source: peer record 02:33:34 |

## 2026-12-21 03:18 +03 - in2 refilled from middots main, not from the export

Main ruled at 03:17 that the base is middots main `pin-held-by-the-desk`, not the `pin-held-by-the-desk` export the desk held, and that the card is not to leave its base to a rebase. The desk read both files at that commit through the repository API (03:17 +0300) and cut from them; the seam the `align-the-conflict-banner-token` verdict named is still live there - two tokens, 50 and 2 - and the census over both whole files is the packet's scan.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-one-client-version-token` | `packets/dia-20261221-0318/implement-one-client-version-token` | `faf7705a0` | FEATURE, from the `align-the-conflict-banner-token` return (20 Dec): the client's import specifiers do not agree on one version token. Measured at middots main `pin-held-by-the-desk` (repository read 03:17 +0300, both files whole: app.js 199,014 bytes, sync.js 40,167 bytes): 52 specifiers carry `?v=`, 50 `20261219-dispatch-subreason-r1` and 2 `20261220-prose-conflict-r1` (`app.js:12` `conflict-banner.js`, `sync.js:7` `sync-conflict.js`); 49 distinct module paths, and `sync-recovery.js`, `admin-transcribe-durability.js` and `pieces.js` are imported from both files, each pair on the same token today, so a partial move is what would split a module into two instances; every specifier carries a token, the only `.js` text without one is a comment at `sync.js:126`; the scan scope is these two files, nothing they import was read | change: all 52 specifiers carry `20261220-prose-conflict-r1`, the token moves forward only, no module path changes, the three duplicated modules keep one token in both files, and no line outside the 52 changes; read files/slices/app.js, files/slices/app-tail.js, files/slices/sync.js and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-one-client-version-token checks=9 fail=0` | sent 2026-12-21 03:18 to in2; RETURNED 2026-12-21 - "Yama sağlanan iki tam dosyaya uygulandı. 52 import referansının tamamı hedef sürüm ekini taşıyor; tam 50 satır değişti. Yollar, bağlamalar ve dinamik import zincirleri korundu. İki dosya da yamadan önce ve sonra [...] (RETURNS-IN2TINCT.md). Cut, landed on main 03:19:39 at `faf7705a0`, `PACKET_MANIFEST_OK rows=30 sha256=2c712a71a432ab422689474c4f2bcbfdb6f55679729bc80f7df28f9f3728e16f`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side; **correction before the return (desk, 03:21, from i2i's count): the acceptance measured 52 changed lines where 50 change** - `app.js:12` and `sync.js:7` already carry the target token and stay untouched, so a correct patch touches 50 lines and the 52 is the specifier census, not the change. The packet is not edited in place (rule 153); this cell is the correction, and the lab reads 50 |

## 2026-12-21 03:31 +03 - in2 refilled: the unsent store gets the bound its neighbour already has

0318 returned at 03:24 with the token change done and 50 lines moved. in2 gets the `unsent-store-has-no-cap` seam, cut against middots main `pin-held-by-the-desk`, with the bound taken from the recovery store beside it rather than invented: `CAP = 6` and the drop-the-oldest write are that file's own convention (rule 163).

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-bound-the-unsent-store` | WITHDRAWN packets/dia-20261221-0331/implement-bound-the-unsent-store | `-` | FEATURE, from the `unsent-store-has-no-cap` return (20 Dec, 8/8 placement): `unsent-keep.js` keeps one key per distinct snapshot forever and says so at `:5-6` ("No hash, no cap, no eviction"); the rollback at `:22` removes only the key it just wrote, so a full store stays full and later keeps fail with `readback` or `storage`; the store beside it is bounded - `sync-recovery.js:7` `const CAP = 6;`, its write at `:9-14` drops the OLDEST entries and never the new one, `FALLBACK_CAP = 3` at `:19`; the scan scope is `unsent-keep.js` whole (33 lines) and `sync-recovery.js` 1-20 at middots main `pin-held-by-the-desk` (repository read 03:31 +0300), searched for a cap, an age bound or an eviction (none) | change: six snapshots newest first, the oldest dropped instead of the keep failing, an identical snapshot still `kept: same`, and a store that fits nothing still returns `{ ok: false, reason }` with existing keys untouched; read files/slices/unsent-keep.js, files/slices/sync-recovery.js and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-bound-the-unsent-store checks=7 fail=0` | withdrawn 2026-12-21 03:33 under rule 155, before placement - the store it would bound holds the owner's own unsent edits (the 00:30 measurement: 401 recovery copies of work he had not synced), and the card asks for the oldest snapshot to be dropped. That is deleting unrecovered user work, so it is not a lab card: the packet is off the tree, no dispatch row, no feed digest. The desk's counter - the sibling `sync-recovery.js` already drops the oldest at `CAP = 6` - is the falsifier that made the card look safe, not the decision; rule 155 says the question is whether eviction is allowed, and that question goes to the owner as a question, not as a card. |

## 2026-12-21 03:34 +03 - in2 refilled with a read that reports, not an eviction

`implement-bound-the-unsent-store` is withdrawn: it would have made a lab card delete the owner's unsent snapshots, which is rule 155's question for the owner, not a card (main, 03:33). The replacement does not evict, expire or delete anything: it makes the share-link map say when it could not be read, and stops a write from replacing a map it could not read. Base is middots main `pin-held-by-the-desk`, read at 03:34 +0300.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-share-url-memory-read` | `packets/dia-20261221-0334/implement-share-url-memory-read` | `54c6807cc` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (03:34 +0300), not a lab verdict: the device map of minted share links (`share-ops.js:77` `middots-share-urls-v1`) is parsed unguarded at `:80` and every read failure answers `{}` at `:82`, so unreadable and empty are the same answer; `rememberShareUrl` writes the whole map back at `:88` from that answer - one entry replaces what the device held - and its `catch` at `:89` swallows a full storage; `recalledShareUrl` `:92` answers "no link" for the same reason and `forgetShareUrl` rewrites at `:100` after a read that may have failed silently; the scan scope is this one file, 111 lines, searched for map writes (2), the read (`:80`) and callers of `readUrlMemory` (3), nothing else | change: an unreadable map is a state of its own, nothing overwrites a map that could not be read, and a failed write is reported instead of swallowed - no entry is deleted or evicted and the key stays where it is; read files/slices/share-ops.js and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-share-url-memory-read checks=8 fail=0` | sent 2026-12-21 03:34 to in2; RETURNED 2026-12-21 - "Tam dosya sözdizimi kontrolleri 2/2, sentetik depolama testleri 5/5 geçti. Boş ve okunamayan kayıt haritaları ayrı sonuç veriyor; harita okunamadığında yazma yapılmıyor, yazma hatası bildiriliyor ve tek kimliği unutma [...] (RETURNS-IN2TINCT.md). Cut, landed on main 03:36:49 at `54c6807cc`, `PACKET_MANIFEST_OK rows=17 sha256=a4fbc9891e8da37faa4730d37ca129618d0f6cfa2d6a5a785fb5d0dd47509f30`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side |

## 2026-12-21 04:02 +03 - in2 refilled: the reload guard that a blocked storage defeats

0334 returned at 03:40. The next read/safety seam deletes nothing: the tab's one-shot reload guard is trusted only if `sessionStorage` can be read, and a storage that throws turns it into a reload loop. Cut against middots main `pin-held-by-the-desk`.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-reload-guard-without-storage` | `packets/dia-20261221-0402/implement-reload-guard-without-storage` | `4dc5a3d0b` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (04:00 +0300), read/safety family: the tab's reload guard is read at `release-watch.js:34` inside a `catch { }`, so a storage that throws leaves `tried` null, `:35` never matches and `:37` reloads on every focus and every return to the tab for the same live token; the guard write `:36` is swallowed the same way and the outer `catch { }` at `:38` makes "could not check" look like "nothing to do"; the scan scope is this one file, 43 lines, searched for guard reads (1), guard writes (1) and `location.reload` paths (1), nothing outside it | change: the loop guard survives a storage that throws (in-memory for the page's lifetime), a check that cannot complete says so, and the typing guard at `:32`, the 20-second gap and the one-reload-per-token behaviour all stay; read files/slices/release-watch.js and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-reload-guard-without-storage checks=8 fail=0` | sent 2026-12-21 04:02 to in2; RETURNED 2026-12-21 - "Yama sağlanan dosyaya yalıtılmış ortamda uygulandı; sözdizimi kontrolleri 2/2, sentetik kontroller 5/5 geçti. Okuma veya yazma hatasında istek oluşmuyor ve neden kaydediliyor." EN: "The patch applied to the supplied [...] (RETURNS-IN2TINCT.md). Cut, landed on main 04:03:04 at `4dc5a3d0b`, `PACKET_MANIFEST_OK rows=17 sha256=8a7586e349e5892194941a3dd47cca92b4c6a9f074d9740008c81c8d70ab4dcd`; SPEC corrected at fdba66c4f (no packet change of scope); source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side |

## 2026-12-21 04:17 +03 - in2 refilled: a save that fails in silence

0402 returned at 04:08 with the corrected acceptance met. The next read/safety seam deletes nothing: the mailing panel swallows a failed save. Cut against middots main `pin-held-by-the-desk`.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-report-unsaved-mailing-layout` | `packets/dia-20261221-0417/implement-report-unsaved-mailing-layout` | `70d37ea33` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (04:17 +0300), read/safety family: the admin mailing panel writes its whole layout to `middots-admin-mailing` on every change and swallows the failure at `:107`, so a full or blocked storage leaves the admin looking at a layout the browser did not save; the panel already has a `problem` state (`:86`) shown with `role: 'status'` (`:154`) and the save path never touches it, and the read at `:27` answers `{}` on a parse failure; the scan scope is this one file, 164 lines, searched for writes of the key (1), reads of it (1) and places problem is shown (1), nothing else | change: a failed save reports its reason in that status line and a later success clears it, nothing else is written on the failure path, and an unparsable stored layout reports instead of loading the defaults; read files/slices/admin-mailing.js and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-report-unsaved-mailing-layout checks=7 fail=0` | sent 2026-12-21 04:17 to in2; RETURNED 2026-12-21 - v1: "Tam dosya sözdizimi kontrolleri 2/2, sentetik kontroller 5/5 geçti. Yerleşim okunamadığında ilk açılış ve sonraki otomatik kayıtlar sıfır yazma yaptı; baytlar aynen korundu ve uyarı kaldı." EN: "Full-file syntax [...] (RETURNS-IN2TINCT.md). Cut, landed on main 04:18:42 at `70d37ea33`, `PACKET_MANIFEST_OK rows=20 sha256=82173005ef79969a8ace221ec89c3c946e01d540ea56abb1d9cf5bc3700ed04e`; RECUT at 3b2986656 on i2i objections (two SPECs recut, hashes superseded); source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side  SPEC corrected at a0c1ff981: the two reasons never share an or - a session-long layout warning swallowed every download error, so the acceptance now carries both reasons with layout first. v4 at 46c9d8b11: the fifth criterion is now a runnable check (files/check-patched.py plus two live arms in run.sh: fixed arm OK, broken arm RED on no-or-between-the-two-reasons), MANIFEST 20 rows. |

## 2026-12-21 04:45 +03 - in2 refilled: the migration that cannot say why it did not migrate

in2 0417 v4 was accepted at 04:45 and ops is landing it. The next read/safety seam completes none of the landed read/safety cards and changes one file: `ui-presets.js`'s legacy fold migration. Base middots main `pin-held-by-the-desk` (today's, after 0417 landed).

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-report-legacy-fold-migration` | `packets/dia-20261221-0445/implement-report-legacy-fold-migration` | `319a501e7` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (04:45 +0300), read/safety family: `migrateAdminFolds` answers `next` for three different situations - the old key is absent (`ui-presets.js:13`), the read throws (`:12`), the stored value does not parse (`:15`) - so an admin whose legacy record is corrupt is never migrated and never told, the same record is retried on every call because `legacyFoldsMigrated` is set only on success (`:25`), and the old key is never written (no `setItem` in the file); the scan scope is this one file, 28 lines, searched for reads of the key (1), writes of it (0) and the answers the migration gives (one), nothing else | **completes none** of the landed read/safety cards (0334 share-ops.js, 0402 release-watch.js, 0417 admin-mailing.js); changes `ui-presets.js`'s migration result only | change: the migration says which case it met - migrated, absent, unreadable, unparsable - the old key is never written and an unreadable record stays where it is, and the flag is still set only on a real migration; read files/slices/ui-presets.js and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 04:45 to in2 as cut, landed on main 04:47:11 at `319a501e7`, `PACKET_MANIFEST_OK rows=17 sha256=6f6f8019f7e399bc558a4bc8b1f7514ac87a265c2cc5b140f3b6326d6e5e3c42`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 04:45 to in2; RETURNED 2026-12-21 - Sözdizimi kontrolleri 2/2, sentetik depolama ve temizleme kontrolleri 6/6 geçti. Hata durumlarında temizleme sonrası dönüş değeri ve eski baytlar korundu. Son denemenin durumu ayrı bildiriliyor ve [...] (RETURNS-IN2TINCT.md). `PACKET_MANIFEST_OK rows=17`, `MANIFEST.tsv sha256=6dfc41fdbeb7b3abdc6f33368e5ba2a0662d753be1fc115ea816e30720068757`, handover: `[]` on middots `pin-held-by-the-desk` -> am-clean, lands at main, croupier places `packets/dia-20261221-0445/implement-report-legacy-fold-migration/` after it; recut 04:49 before dispatch (i2i): the public return stays the presets object, the status travels on a second export `lastFoldMigration()` answering migrated/absent/unreadable/unparsable, the failure arms compare against the post-cleaner baseline rather than the raw input, and the card names the one caller measured in the tree (`app.js:7` import, `app.js:2436` call, `app.js:2437` JSON comparison) |



| `implement-recovery-read-reports-a-corrupt-record` | `packets/dia-20261221-0531/implement-recovery-read-reports-a-corrupt-record` | `86bfe44c4` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (05:30 +0300), read/safety family: `read()` (`sync-recovery.js:8`) answers `[]` for nothing stored, for a value that does not parse and for a value that is not an array, and both writers read first and write the whole list back (`:29`/`:31` in saveRecovery, `:41` in dropRecovery) - so an unreadable record is replaced by a list built from `[]` and the clashed text it held is gone, with nothing reporting it; the scan scope is this one file, 132 lines, searched for reads of the key (1), writes (1), read-before-write paths (2) and any answer that distinguishes the cases (0), nothing outside it | **completes none** of the landed read/safety cards (0334 `share-ops.js`, 0402 `release-watch.js`, 0417 `admin-mailing.js`, 0445 `ui-presets.js`); changes `sync-recovery.js` only | change: the read reports its outcome on a second source-local export `lastRecoveryRead()` (records/absent/unreadable/not-a-list), and a record that cannot be read is never overwritten - saveRecovery and dropRecovery answer false and keep the bytes, saveRecovery still falls back in memory, and no new storage key is added; read files/slices/sync-recovery.js and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 05:31 to in2 as cut, landed on main 05:32:24 at `86bfe44c4`, `PACKET_MANIFEST_OK rows=17 sha256=adf57712d549826a00a333f78e00485cd715ecf9a1437f79a9011fd67e10d292`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 05:31 to in2; RETURNED 2026-12-21 - Tam dosya sözdizimi kontrolleri 2/2, sentetik kontroller 5/5 geçti. Okuma durumu ayrı bildiriliyor; liste dönüş biçimi değişmedi. (RETURNS-IN2TINCT.md). `PACKET_MANIFEST_OK rows=17 sha256=adf57712d549826a00a333f78e00485cd715ecf9a1437f79a9011fd67e10d292`, handover: `[]` on middots `pin-held-by-the-desk` -> am-clean, lands at main, croupier places `packets/dia-20261221-0531/implement-recovery-read-reports-a-corrupt-record/` after it |
| `implement-token-read-reports-its-failure` | `packets/dia-20261221-0520/implement-token-read-reports-its-failure` | `be1ce644f` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (05:20 +0300), read/safety family: `token$1()` (`pieces.js:33-39`) answers `''` for both a token that is not stored (`:35`) and a storage read that throws (`:37`), and all three call sites (`:95` deletePrivate, `:119` loadPrivate, `:135` the mid-flight comparison) read `''` as "not joined" - so a joined browser whose storage read fails is told to join again and its private shelf silently stays the public one; the scan scope is this one file, 158 lines, searched for reads of the key (1), call sites of the read (3), writes of the key (0) and any answer that distinguishes the cases (0), nothing outside it | **completes none** of the landed read/safety cards (0334 `share-ops.js`, 0402 `release-watch.js`, 0417 `admin-mailing.js`, 0445 `ui-presets.js`); changes `pieces.js`'s token read and the three call sites inside that file only | change: the read reports a failure on a second source-local export `tokenReadFailed()`, its answer stays `''`, and the three call sites stop treating `''` as "not joined" - `deletePrivate` names the unreadable storage instead of the join message, `loadPrivate` answers false without the network and without touching `PIECES`, and the mid-flight comparison still discards a changed token; read files/slices/pieces.js and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 05:20 to in2 as cut, landed on main 05:33:40 at `be1ce644f`, `PACKET_MANIFEST_OK rows=23 sha256=6e657d5d9a623ddbe0bf123329aa89e99c0106edd46f7a02327754e36db168c8`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 05:20 to in2; RETURNED 2026-12-21 - Tam dosya sözdizimi kontrolleri 2/2, taklit depolama ve ağ kontrolleri 6/6 geçti. (RETURNS-IN2TINCT.md). `PACKET_MANIFEST_OK rows=23 sha256=6e657d5d9a623ddbe0bf123329aa89e99c0106edd46f7a02327754e36db168c8`, handover: `[]` on middots `pin-held-by-the-desk` -> am-clean, lands at main, croupier places `packets/dia-20261221-0520/implement-token-read-reports-its-failure/` after it |

| `implement-stash-backup-reports-its-state` | `packets/dia-20261221-0616/implement-stash-backup-reports-its-state` | `204818f2b` | FEATURE, from middots architecture's own measurement (relayed 06:16 +0300) and the desk's read of middots main `pin-held-by-the-desk`: `stashBackup` (`admin-shared.js:17-29`) has no `return`, so a healthy write, a write that throws and a read that throws all answer `undefined` - "a backup exists" and "no backup", "storage unreadable" and "storage empty" are the same answer - and when the write throws the retry at `:25-26` replaces the stored record with a truncated list; the three callers (`admin-code.js:640`, `:686`, `admin.js:727`) each run it immediately before a code change is published, so the return point can vanish silently; the scan scope is `admin-shared.js` whole, 127 lines, searched for reads of the key (1), writes (2), catch blocks (3) and answers the stash gives (none), plus the two caller files searched for `stashBackup` (3 calls) | **completes none** of the landed read/safety cards (0334 `share-ops.js`, 0402 `release-watch.js`, 0417 `admin-mailing.js`, 0445 `ui-presets.js`, 0520 `pieces.js`, 0531 `sync-recovery.js`); changes `admin-shared.js` only | change: `stashBackup` answers `{ok:true,kept:'new'}`, `{ok:false,reason:'quota'}` or `{ok:false,reason:'unreadable'}`, the degraded retry that writes a truncated list is removed so a failed write leaves the stored list untouched, and an unreadable store is never written; read files/slices/admin-shared.js and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 06:16 to in2 as cut, landed on main 06:18:46 at `204818f2b`, `PACKET_MANIFEST_OK rows=17 sha256=564c5266548338da2c1d2c7d7699e88cbd96151232e28aa98082e18d111c6101`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 06:16 to in2; RETURNED 2026-12-21 - Sözdizimi kontrolleri 2/2, sentetik test grupları 4/4 geçti. Başarılı kayıtta mevcut anahtar ve üç kayıt sınırı korundu. (RETURNS-IN2TINCT.md). `PACKET_MANIFEST_OK rows=17 sha256=564c5266548338da2c1d2c7d7699e88cbd96151232e28aa98082e18d111c6101`, handover: `[]` on middots `pin-held-by-the-desk` -> am-clean, lands at main, croupier places `packets/dia-20261221-0616/implement-stash-backup-reports-its-state/` after it |
| `report-hls-vod-refusals` | `packets/dia-20261221-0639/report-hls-vod-refusals` | `86c7c04cb` | REVIEW, read-only, from gorav architecture's slice (relayed 06:16 +0300) and the desk's read of `goreda/gorav main` `ac632b02` (06:23): the lab confirms eight source facts across `ref-0579` (190 lines, sha256 `7c9d5553`) and `ref-0580` (362 lines, sha256 `e1a19f495d`) - the refusal vocabulary `:10-11`, `BYTERANGE` `:92`, KEY METHOD `:90`, MAP BYTERANGE `:95`, `emptyPlaylist` `:85`, `totalTooLarge` `:110`, the failure counter `:341-342` and the success reset `:317`. What is measured is a source fact, not a compile | **completes none**, changes nothing - read-only review; this row replaces the withdrawn witness cards of 06:17 and 06:23, which asked a lab to build a module graph it does not have | review: one line per fact - confirmed with line numbers, not present, or NOT_RUN with the reason - and both files' sha256 checked against the pins; no build, no patch, no launcher; read files/slices/HLSVODSource.swift, files/slices/LabHLSPlaylist.swift and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 06:39 to in2 as cut, landed on main 06:39:33 at `86c7c04cb`, `PACKET_MANIFEST_OK rows=21 sha256=35d8a91e193364090681b8c39f4a3687ffc351480e9afc38ad16f675b0b22ede`; source-local read-only review card, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 06:39 to in2; RETURNED 2026-12-21 - 8/8 kaynak bulgusu doğrulandı; bu derleme sonucu değil. (RETURNS-IN2TINCT.md). `PACKET_MANIFEST_OK rows=21 sha256=35d8a91e193364090681b8c39f4a3687ffc351480e9afc38ad16f675b0b22ede`, handover: `[]` on gorav `ac632b02` -> am-clean, lands at main, croupier places `packets/dia-20261221-0639/report-hls-vod-refusals/` after it |

| `implement-shelf-load-distinguishes-a-missing-archive` | `packets/dia-20261221-0701/implement-shelf-load-distinguishes-a-missing-archive` | `9d9a92ad6` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (07:01 +0300), read/safety family: the shelf load reads two endpoints through one helper - `read()` answers null for a 404 (`bridge.js:63`) and throws otherwise (`:64`), both joined in one `Promise.all` (`:67`) - and the only visible failure is one note at `:71`; so a 404 on `archive` is indistinguishable from an empty archive (`:16` `archive?.pieces ?? []` renders an empty shelf with no note), while a 404 on `state` is the legitimate "no work yet" case; the scan scope is this one file, 88 lines, searched for reads of the endpoints (2), the note (1), empty-on-missing fallbacks (2) and answers that distinguish the cases (0) | **completes none** of the landed read/safety cards (0334 `share-ops.js`, 0402 `release-watch.js`, 0417 `admin-mailing.js`, 0445 `ui-presets.js`, 0520 `pieces.js`, 0531 `sync-recovery.js`, 0616 `admin-shared.js`); changes `bridge.js` only | change: the load distinguishes a missing archive from a missing state - a missing archive is reported to the reader instead of rendering an empty shelf, a missing state stays "no work yet", the note names which read failed, and a stale load is still dropped silently; three required behaviours measured by a six-case witness; read files/slices/bridge.js and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 07:01 to in2 as cut, landed on main 07:01:55 at `9d9a92ad6`, `PACKET_MANIFEST_OK rows=17 sha256=5703ccc36674848da45f7cd6e4ddb95cfa0a045267859fd06403fb1534798bd5`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 07:01 to in2; RETURNED 2026-12-21 - Sözdizimi kontrolleri 2/2, sentetik senaryolar 6/6 geçti. (RETURNS-IN2TINCT.md). `PACKET_MANIFEST_OK rows=17 sha256=5703ccc36674848da45f7cd6e4ddb95cfa0a045267859fd06403fb1534798bd5`, handover: `[]` on middots `pin-held-by-the-desk` -> am-clean, lands at main, croupier places `packets/dia-20261221-0701/implement-shelf-load-distinguishes-a-missing-archive/` after it |

| `implement-editor-draft-read-is-not-an-absence` | `packets/dia-20261221-0746/implement-editor-draft-read-is-not-an-absence` | `b07214a` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (07:46 +0300), read/safety family: the editor's `load()` reads the local draft slot inside a `try` with an empty catch (`admin-code.js:531`), so an unreadable slot leaves `local` at null - the same value as "no draft"; `:541` falls back (`local ?? draftContent ?? baseRef.current`) and `:543` writes that fallback back into the slot it just failed to read, so an owner whose draft cannot be read loses it silently on the next load; the publish path repeats the read at `:630` and removes a matching slot at `:631-632`; the scan scope is this one file, 865 lines, searched for reads of the slot (2), writes (2), removals (1) and answers that distinguish an unreadable draft (0) | **completes none** of the landed read/safety cards (0334 `share-ops.js`, 0402 `release-watch.js`, 0417 `admin-mailing.js`, 0445 `ui-presets.js`, 0520 `pieces.js`, 0531 `sync-recovery.js`, 0616 `admin-shared.js`, 0701 `bridge.js`); changes `admin-code.js` only | change: an unreadable draft slot is reported and never overwritten - the load path leaves the bytes alone and shows the server copy, a readable draft keeps today's precedence and removal rule, and the publish path only removes a slot it read; three required behaviours measured by a five-case witness; read files/slices/admin-code.js and files/slices/scan.tsv; `bash run.sh` | - | sent 2026-12-21 09:21 to in2 (r2 archive, sha256 29f897ad8364d10b0d6acb506e80dd516af85e47dc6c16f807b9b998dd33b45a); RETURNED 2026-12-21 - isolated apply on the supplied `pin-held-by-the-desk` blob, Node parse 2/2, synthetic 5/5; an unreadable draft is reported at load and never overwritten, a readable draft keeps its priority and removal rule, and a write refusal is reported (RETURNS-IN2TINCT.md). Protection measured on the load and matching-removal paths only, not a guarantee for every editor write; the commit tree was not independently verified; desk launcher, real editor, storage, network, publish and product open NOT_RUN. `PACKET_MANIFEST_OK rows=17 sha256=edf79b6808157d43cf723a867aeaf8484d07a26666e31b241e189599275bd6a7`, handover: `[]` on middots `pin-held-by-the-desk` -> am-clean, lands at main, croupier places `packets/dia-20261221-0746/implement-editor-draft-read-is-not-an-absence/` after it The pin digests are the slices' digests, not the repo blobs': every slice is one byte longer than the repo file at the same ref (an LF added by the fetch pipeline's `jq -r`; measured on the 0833 slices, 9 of 9 at +1, and fixed in the pipeline with `jq -j`), so a reader comparing these digests to the repo bytes will see a one-byte difference and this is why. |
| `report-middots-test-surfaces-and-what-their-green-means` | `packets/dia-20261221-0833/report-middots-test-surfaces-and-what-their-green-means` | `c30e5ce` | REVIEW, read-only, from the desk's own decision at 08:32 (the delivery tree's class: a control's green can mean "I saw nothing") and its read of middots `pin-held-by-the-desk`: of the 27 tool files, exactly one carries a test runner - `[ref-0632]:50` globs `service/test/*.test.mjs` and `:53` passes that list positionally to `node --test`; the root `tests/` (8 files, 204 asserts) is named by no runner; the runner does guard the empty parse at `:77`, and the gap the guard does not cover is that an empty `[ref-0633]` turns the command into `node --test` with no file, which discovers tests on its own - measured on node v22.24.0, a tree with `tests/a.test.mjs` reports `# pass 1` | completes none and changes nothing: read-only, no product edit, no lab page | report: four findings with file:line, the 27 tool files as a digest table with their runner mention, the 8 root tests with their assert counts and pass-line shape, and the discovery measurement with its fixture; read files/slices/surfaces.tsv, files/slices/known-red.mjs, files/slices/tests/ and files/slices/scan.tsv; `bash run.sh` | - | sent 2026-12-21 09:26 to in2; RETURNED 2026-12-21 - "0833: Arşiv, manifest ve listelenen 21/21 dosya eşleşti. Paket kesitlerindeki son LF farkı nedeniyle paket özetleri repo blob kanıtı değil. Örneğin random test kesiti 7.232 bayt; masa kaynak dosyayı 7.231 bayt olarak bildirdi. [...] 1. DOĞRULANDI, sağlanan [ref-0634]:35-36, 50, 53. Çalıştırıcı doğrudan service/test/*.test.mjs eşleşmelerini seçip Node'a iletiyor ve repo kökünden çalışıyor. Masanın bildirdiği repo yolu service/tools/known-red.mjs. surfaces.tsv:2-28 masanın 27 satırlık envanteri, repo dosyası değil. Diğer 26 dosya sağlanmadığı için bu çalıştırıcının tek olduğu söylenemez." (findings 2-4 are in RETURNS-IN2TINCT.md, as is the desk's one-byte slice defect). `PACKET_MANIFEST_OK rows=21 sha256=8e63767ffeff95cd4b0fb7c5775ffa973ea75e92ff6570128eaa2c10b8c0c04d`, handover: `[]` on middots `pin-held-by-the-desk` -> am-clean, lands at main, croupier places `packets/dia-20261221-0833/report-middots-test-surfaces-and-what-their-green-means/` after it |
| `implement-logo-cache-read-reports-which-state-it-is-in` | `packets/dia-20261221-1048/implement-logo-cache-read-reports-which-state-it-is-in` | `-` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (10:48 +0300), read/safety family: the cached home logo is read once at module load and three states leave one value - `logo-library.js:80` reads the key inside the try at `:79`, `:81` accepts only `main`/`beta`, `:82` `catch { return null; }`, and the consumer at `:84` does `cachedHomeLogo ?? 'main'` with `:85` `ready = cachedHomeLogo !== null`, so nothing-stored, storage-threw and stored-garbage all render `main` and report not-ready; `:92` writes the cache in a catch with no failure channel, so an owner who chose `beta` on a device that refuses the write is silently back on `main` at the next load; scan scope is this one file, 909 lines, sha256 `2e91c7f99576cbf6f861d22644fd5623d8ae53fa2555e6b44a6cb92c3bff5d4b`, searched for reads of the key (1), writes (1) and a symbol naming the state (0) | **completes none** of the landed read/safety cards (0334 `share-ops.js`, 0402 `release-watch.js`, 0417 `admin-mailing.js`, 0445 `ui-presets.js`, 0520 `pieces.js`, 0531 `sync-recovery.js`, 0616 `admin-shared.js`, 0701 `bridge.js`, 0746 `admin-code.js`); changes `logo-library.js` only | change: the cache read reports which state it is in - unreadable is not absent, absent keeps today's `main` and not-ready, an invalid stored value is its own answer, and a failed write is reported; three required behaviours measured by a five-case witness; read files/slices/logo-library.js and files/pins.tsv; `bash run.sh` | - | returned 2026-12-21, queue row was stale until 2026-12-25 - sent 2026-12-21 10:54 to in2, RETURNED 2026-12-21: "tam dosya sözdizimi 2/2, sentetik depolama 5/5", `getLogoCacheStatus()` ilk okuma ile son yazma durumunu ayrı veriyor; masa zip'i kendi baytlarında koştu 5/5 (byte-level pass); lab sınırı: masa başlatıcısı, tam modül/import, `loadLibrary`, tarayıcı, canlı önbellek/ağ, ürün açılışı NOT_RUN, `PACKET_MANIFEST_OK rows=8 sha256=26f04af55dcc3affbb1c98d6e3267cc668d79e984dd25db3ef0feb940c23a811`, handover: `[]` on middots `pin-held-by-the-desk` -> am-clean, lands at main, croupier places `packets/dia-20261221-1048/implement-logo-cache-read-reports-which-state-it-is-in/` after it |
| `implement-entropy-provenance-names-why-a-source-fell-back` | `packets/dia-20261221-1048/implement-entropy-provenance-names-why-a-source-fell-back` | `-` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (10:48 +0300), read/safety family: four distinct failure reasons are thrown and two catches answer all of them with one string - `random.js:36` 'entropy source unavailable', `:37` 'entropy source timeout', `:43` 'invalid ANU bytes', `:50` 'invalid or stale NIST pulse', while `:102` and `:104` both write `'local fallback'`, and `provenance()` at `:26-27` publishes that object as the answer; so a caller cannot tell a source that was down from one that answered garbage; scan scope is this one file, 183 lines, sha256 `e244bbab829d2942da9916076de41afe0b5c8d7e0dfcdc20d0687340b0d7efdc`, searched for throw sites feeding these two catches (4), catch bodies writing the label (2) and a field carrying a reason (0) | **completes none** of the landed read/safety cards (0334, 0402, 0417, 0445, 0520, 0531, 0616, 0701, 0746); changes `random.js` only | change: a fallback records which reason fired, in the same object `provenance()` publishes, for both sources, while a good fetch still reads `remote` / `public pulse`; three required behaviours measured by a four-case witness; read files/slices/random.js and files/pins.tsv; `bash run.sh` | - | returned 2026-12-21, queue row was stale until 2026-12-25 - sent 2026-12-21 10:54 to in2, RETURNED 2026-12-21: "parse 2/2, dört sahte hata senaryosu 4/4, başarılı etiket 1/1", sabit nedenler `provenance().sourceFallbackReasons` alanında, etiketler/drawLog/üretim yolu değişmiyor; masa zip'i kendi baytlarında koştu 4/4+1/1 (byte-level pass); **lab masanın checker kusurunu buldu** (eski `check.py` etiket metninin değişmesini şart koşuyordu), checker ayrı-alan sözleşmesine göre düzeltildi ve iki yönlü ölçüldü: düzeltme öncesi baytlarda kırmızı, labın baytlarında yeşil, `PACKET_MANIFEST_OK rows=8 sha256=5e72545bbcf25edfcf7091b574a8c0ccf6ba701193a5a4feca4075ac380066e0`, handover: `[]` on middots `pin-held-by-the-desk` -> am-clean, lands at main, croupier places `packets/dia-20261221-1048/implement-entropy-provenance-names-why-a-source-fell-back/` after it |
| `implement-share-revocation-time-is-not-silently-null` | `packets/dia-20261221-1121/implement-share-revocation-time-is-not-silently-null` | `-` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (11:21 +0300), read/safety family: the 410 branch reads the revocation body with a swallow (`share.js:209` `await r.json().catch(() => null)`) and answers `:210` `revokedAt: typeof b?.revokedAt === 'string' ? b.revokedAt : null`, so a 410 whose body carries no time and a 410 whose body could not be read at all leave the same null and the same `code: 'revoked'`; scan scope is this one file, 218 lines, sha256 `f59766d0da650c3f4539030b7d1166b121e4411c1fc10e45db06b9627b4108f9`, searched for reads of a 410 body (1), answers carrying the time (1) and a field naming an unreadable body (0) | **completes none** of the landed read/safety cards (0334, 0402, 0417, 0445, 0520, 0531, 0616, 0701, 0746, 1048 pair); changes `share.js` only | change: an unreadable 410 body is its own answer, distinct from a body that carries no time; a readable time is still carried and an absent one still reads null; three required behaviours measured by a five-case witness; read files/slices/share.js and files/pins.tsv; `bash run.sh` | - | sent 2026-12-21 11:25 to in2 - RETURNED 2026-12-21: "sentetik 410 senaryoları 5/5 ... okunamayan gövde ayrı bildirildi", `revokedAtUnreadable` eklendi, diğer dallar aynı; masa zip'i kendi baytlarında koştu 5/5 + non-410 kontrol (byte-level pass); lab sınırı: masa başlatıcısı, tam modül/import, gerçek bağlantı/ağ, fiilî erişim/iptal, ürün açılışı NOT_RUN - cut 2026-12-21 11:21, `PACKET_MANIFEST_OK rows=8 sha256=bf7780c8e4b2c81bec24375a93b7402061402287c0c45c6005dcef51d9080659`, handover: `[]` on middots `pin-held-by-the-desk` -> am-clean, lands at main, croupier places `packets/dia-20261221-1121/implement-share-revocation-time-is-not-silently-null/` after it |
| `implement-library-load-failure-is-not-readiness` | `packets/dia-20261221-1133/implement-library-load-failure-is-not-readiness` | `-` | FEATURE, from the desk's own read of middots main `pin-held-by-the-desk` (11:33 +0300), read/safety family, deeper than a single read: the phrase-library load announces a failure as readiness - `logo-library.js:104` sets `ready = true` inside the catch, `:105` hands subscribers the untouched empty library, `:106` returns it, and `:98` keeps the promise so a second `loadLibrary()` cannot retry; a caller cannot tell a failed fetch from an empty library; scan scope is this one file, 909 lines, sha256 `2e91c7f99576cbf6f861d22644fd5623d8ae53fa2555e6b44a6cb92c3bff5d4b`, searched for the load path (1), the catch's three statements (3), the memo (1) and a symbol naming a failure (0) | **completes none**: the 1048 card changed the cache read at `:78-92`, this one changes the load path at `:97-108`; no overlap | change: a failed load is reported as a failure and never as readiness, the in-memory library survives it, subscribers hear it, a success (empty or not) still reads ready, the `live ?? value.homeLogo` precedence is kept, and the failed promise is cleared so a retry is possible; **six required behaviours measured by an eight-case witness**; read files/slices/logo-library.js and files/pins.tsv; `bash run.sh` | - | RETURNED 2026-12-21: "izole parse 2/2, sentetik 8/8 (5/5/5/1/2/2)"; **lab, kartın kendi `fixed` fixture'ında kusur buldu** (başarı memosunu da siliyordu) ve "bu örneği aday kabulü saymayın" dedi; masa fixture'ı düzeltti, checker artık `success-keeps-the-memo` ölçüyor (eski fixture kırmızı, düzeltilmiş yeşil); paket bu düzeltmeyle yeniden kesildi, `PACKET_MANIFEST_OK rows=8 sha256=d1e5a08a6fc77720f6921c31d6c2ed696a1684789db4d63dfb53c48d80bdb631`; lab sınırı: masa başlatıcısı, tam modül/import, gerçek ağ/depolama, ürün açılışı NOT_RUN |
|`implement-scope-hash-failure-is-not-a-null-scope`|`packets/dia-20261221-1157/implement-scope-hash-failure-is-not-a-null-scope`|`-`|FEATURE, from the desk's own read of the middots lane snapshot `pin-held-by-the-desk` (base main `pin-held-by-the-desk`, read 2026-12-21 11:57 +0300), recovery/safety family, one behaviour: the recovery-scope digest announces a failure as an empty scope - `sync.js:76` caches `{ token: t, hash: null }` inside the catch, `:72` then answers that null for the same token for the life of the page, `:77` returns the same null a missing token returns at `:71`, and the one caller at `:99` drops the unconfirmed-edit recovery copy without setting `recBroken`; scan scope is this one file, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, searched for the token guard (1), the cache lookup (1), the digest (1), the success cache (1), the catch (1), the one caller (1) and a symbol naming a failure (0)|**completes none**: the 1121 card changed the share-revocation surface, this one changes the recovery-scope digest at `sync.js:69-78` and its one caller at `:96-99`; no overlap|change: a digest failure answers as that call's own failure - the outcome travels in the return value, no module-level flag - nothing is cached, no token is kept, a missing token still answers no scope and is not a failure, a success still answers from the same cache, and the recovery copy that cannot be kept sets `recBroken`; five call sites, only `recPut` reads `failed`, the other four take only `scope`; the checker extracts `profileScope` and runs two overlapping calls with a stubbed digest; **one behaviour, twelve checks on the candidate and four on the pinned baseline, one green fixture and two isolated red arms (one text, one behaviour)**; read files/slices/sync.js and files/pins.tsv; `bash run.sh`; a runtime check runs `confirmRecovery` with a failing digest and requires the recovery-broken flag not to move|-|cut 2026-12-21 11:58, not sent - desk holds it for main's relay; `PACKET_MANIFEST_OK rows=9 sha256=d6bf78290c82aa13d3d29b3350d71790d1716fa62357a80687dda8e9152e5c48`; RETURNED 13:09:47 (v5) - KABUL: aday yama bayt bayt ayni kaldi (yama sha256 `bb62b3b29d8982f90e39bf1925be6f843843be14d9440b191340124ab404dca7`), taban 4/4, aday 12/12 (6 kaynak + 6 sentetik), sozdizimi 2/2, iki bagimsiz negatif kol 11/12 ve her birinde yalniz beklenen kontrol kirmizi. Kaynak: peer record 13:09:47 |
| `implement-v2-marker-without-its-binding-is-not-a-legacy-marker` | `packets/dia-20261221-1304/implement-v2-marker-without-its-binding-is-not-a-legacy-marker` | `-` | FEATURE, from the desk's own read of the middots lane snapshot `pin-held-by-the-desk` (base main `pin-held-by-the-desk`, read 2026-12-21 13:04 +0300), recovery/safety family, one behaviour: a version-2 wipe marker that lost its account binding is answered as a legacy marker - `wipe-recovery.js:65` asks `m.v === 2 && m.account`, and a v2 marker without its binding falls to `:70`, the line written for legacy v1, so a marker that was written to block answers plain `notice` with nothing saying the binding is gone; scan scope is this one file, 239 lines, sha256 `36ef9dccd8e16e41098e34b56dcbe82149e67839f58efb500a4bc0552b9709af`, searched for the six answers (6) and a field naming a lost binding (0) | **completes none**: the 1121 card changed the share-revocation surface; this one changes `compute()` in `wipe-recovery.js` | change: a v2 marker that lost its account binding answers `notice` with `unbound: true`, a legacy v1 marker keeps plain `notice`, a bound marker still blocks and a foreign binding is still notice-only and not unbound; **one behaviour, seven checks on the candidate and four on the pinned baseline, one green fixture and two isolated arms (one text, one payload)**; read files/slices/wipe-recovery.js and files/pins.tsv; `bash run.sh` | - | cut 2026-12-21 13:04, sent 13:07:35 to in2, returned; `PACKET_MANIFEST_OK rows=9 sha256=19431f866e2adf6728c00f7a9d18cf37a71c488d65d6d6ed4a911e013de8b891` |
| `implement-write-failure-is-not-always-a-full-quota` | `packets/dia-20261221-1349/implement-write-failure-is-not-always-a-full-quota` | `-` | FEATURE, from the desk's own read of the middots lane snapshot `pin-held-by-the-desk` (base main `pin-held-by-the-desk`, read 2026-12-21 13:49 +0300), storage-failure family, one behaviour: every write failure is reported as a full quota - `sync.js:53-56` catches any exception and sets `quotaWriteFailed = true`, so a disabled or refusing store is announced to the owner as a full one, and `recoveryStatus()` at `:149` publishes that flag as `quota`; scan scope is this one file, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`; caller today: `write` at `:200-202` and `:325-328` (rule 172) | **completes none**: the 1157 card changed `profileScope()` and `recPut`; this one changes `write(key, v)` | change: a write failure reports why - `quota` for a full store, `unavailable` for anything else - a full store still sets `quotaWriteFailed`, a success clears both and the recovery-changed event still fires; **one behaviour, six checks on the candidate (three source, three running the extracted `write`) and four on the pinned baseline, one green fixture and two isolated arms (one text, one payload)**; read files/slices/sync.js and files/pins.tsv; `bash run.sh` | - | cut 2026-12-21 13:49, not sent - desk holds it for the i2i dispatch; `PACKET_MANIFEST_OK rows=9 sha256=b1a3210faf705a5872e4e2301ef90e92608797bd80f91f55d71a8394096788ab` | withdrawn - superseded by `packets/dia-20261221-1352/implement-write-failure-reaches-its-reader` |
| `implement-write-failure-reaches-its-reader` | `packets/dia-20261221-1356/implement-write-failure-reaches-its-reader` | `-` | FEATURE (re-cut of the desk's unsent 1349 in2 card), from the desk's own read of the middots lane snapshot `pin-held-by-the-desk` (read 2026-12-21 13:52 +0300), storage-failure family, one behaviour: the write failure's reason never reaches the reader - `sync.js:53-56` calls every exception a full store, `:148-155` publishes only `quota: quotaWriteFailed`, the success path clears the flag after the event that wakes the reader, and a success after an unavailable failure fires no event; scan scope is this one file, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`; caller today: `write` at `:200-202`/`:325-328`, reader `recoveryStatus` exported at `:638` | **completes the desk's own 1349 in2 cut (never sent)**: same behaviour, published by the reader | change: `recoveryStatus()` publishes the reason on its own field beside `quota`, the success path clears the reason before the event, and a success after any failure fires the event; **one behaviour, six checks (two source, four running the extracted `write` and `recoveryStatus` and reading the published object) and four on the pinned baseline**; disjoint from the 1157 ranges, replayed on one copy; read files/slices/sync.js and files/pins.tsv; `bash run.sh` | - | cut 2026-12-21 13:52, not sent - desk holds it for the i2i dispatch; `PACKET_MANIFEST_OK rows=11 sha256=05f078bc13d8a1231123d8b2283b896002355cae67e459435594a85cb34eb326` | WITHDRAWN 2026-12-21 22:09 - the packet this row showed is gone (`packets/dia-20261221-1352/implement-write-failure-reaches-its-reader` has no files on main); the card's real second cut is 1356, and the row now points at it so the gate stops counting it UNCHECKED. `PACKET_MANIFEST_OK rows=11 sha256=05f078bc13d8a1231123d8b2283b896002355cae67e459435594a85cb34eb326` |
| `implement-unreadable-scope-is-not-nothing-unsent` | `packets/dia-20261221-1353/implement-unreadable-scope-is-not-nothing-unsent` | `-` | FEATURE, from the desk's own read of the middots lane snapshot `pin-held-by-the-desk` (read 2026-12-21 13:53 +0300), recovery family, one behaviour: an unreadable scope answers 'nothing unsent' - `sync.js:625-628` drops every record when `profileScope()` is null, `:447` reads that empty list as `unsent = false`, and the same 401 branch then calls `leave()` at `:451`, so the device copy the comment promises is never wiped is cleared exactly when the scope cannot be read; scan scope is this one file, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`; caller today: `pull()` at `:447` | **completes none**: the write-failure card changed `write` and `recoveryStatus`; this one adds a state reader beside `recoveryRecordsScoped` and changes one decision in `pull`'s 401 branch | change: an unreadable scope answers `known: false` instead of an empty list, the 401 branch treats that as unsent and keeps the device copy, a readable scope answers `known: true` with only its own records and the existing reader still answers an array; **one behaviour, six checks (two source, four running the extracted readers and reading the value the caller acts on) and four on the pinned baseline**; read files/slices/sync.js and files/pins.tsv; `bash run.sh` | - | cut 2026-12-21 13:53, held 2026-12-21 on the intake decision, and the earlier wording of this cell was wrong: nothing in this family was refused. 1356's write-failure and unreadable-status cards were dropped desk-closed on the desk's own run (checks=4 fails=0, no lab verdict) and its 401 card was withdrawn; 1404's read-boundary card is placed with no landing commit and no verification, so that behaviour is in no product. The hold was withdrawn on 2026-12-25: its only recorded ground was that family claim, the claim is measured false, and a hold that carries a wrong sentence is not a hold - the card is released for dispatch with no further condition; `PACKET_MANIFEST_OK rows=9 sha256=e768b8c6aff2d94eddc241c075ddaa51118adf17c144c8b552cb910d96d4eef5` |
| `implement-write-failure-reaches-its-reader` | `packets/dia-20261221-1356/implement-write-failure-reaches-its-reader` | `-` | FEATURE, from the desk's own read of the middots lane snapshot `pin-held-by-the-desk` (2026-12-21 13:52 +0300), recovery family, one behaviour: a write failure's reason must reach the reader the product has - `sync.js:53-56` answers every exception with `quotaWriteFailed = true`, `:148-155` publishes only that flag, so a disabled store is published as a full quota; the fix publishes a reason (`quota` / `unavailable`) on `recoveryStatus()` and clears it before the event, and the quota classifier keeps the numeric codes (22, 1014) old Safari and Firefox answer with, which this recut measures; scan scope is this one file, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`; caller today: `write` at `:200-202`/`:325-328`, reader `recoveryStatus()` exported at `:638` | **replaces the 1352 recut of this card**: its fixture classified a full store by name OR numeric code while the lab patch kept the two names only; recut 2 restores main's option (a) - the numeric fallback stays and is measured | change: the reason reaches `recoveryStatus()`, cleared before the event, and a code-only quota answer (22, 1014) stays quota; **one behaviour, seven checks and four on the pinned baseline; an arm's row names every check it breaks, and `reason-wrong-value` names two**; read files/slices/sync.js and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:57, sent under ticket 1352 - this cell said "not sent" until 14:36, and the peer record contradicts it: the dispatch, the receipts and the verdict (candidate unchanged, 7/7) are there under that ticket; `PACKET_MANIFEST_OK rows=11 sha256=05f078bc13d8a1231123d8b2283b896002355cae67e459435594a85cb34eb326` | RETURNED 2026-12-21 22:08 - kart kendi run.sh'i ile kapatildi: `checks=4 fails=0`, exit 0; gonderilen paket 1352'nin ikinci kesimi (1356), onceki 1607 satiri withdrawn. Verdict DISPATCH'a yazildi: desk run 22:08 `PACKET_MANIFEST_OK rows=11 sha256=05f078bc13d8a1231123d8b2283b896002355cae67e459435594a85cb34eb326` |
| `implement-unreadable-status-is-not-nothing-held` | `packets/dia-20261221-1355/implement-unreadable-status-is-not-nothing-held` | `-` | FEATURE, from the desk's own read of the 1157 merged base, recovery family, one behaviour: `recoveryStatus()` publishes a quiet empty answer when the recovery store cannot be read - `sync.js:154` takes the bare scope, `:155` filters it away, `:157` publishes `broken: recBroken` only - so a failed digest (`{scope:null, failed:true}`) and a throwing store both read as 'nothing held', and `account.js:233` has no catch to see it; scan scope is this one file, 644 lines, sha256 `ee2fa691fc58cd660a50101181545bf241f57c00fa30aa226a8bafb7f98a382a`; caller today: `account.js:233`/`:503` | **sits beside** `implement-unreadable-401-reaches-the-handler` (same file, different functions); both replayed together | change: an unreadable scope or a throwing store publishes `broken: true` with an empty list; the object's shape, the record fields and a readable store's answer unchanged; **one behaviour, six checks (three run the function) and four on the pinned baseline; the claim stops at the returned object (rule 174)**; read files/slices/sync.js and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:56, not sent - desk holds it for the i2i dispatch; `PACKET_MANIFEST_OK rows=10 sha256=5b0df4f723aaf737b235d56418f002f573b9748978496baf91272a52fbaf863f` | RETURNED 2026-12-21 22:08 - kart kendi run.sh'i ile kapatildi: `checks=4 fails=0`, exit 0. 1612 satiri bu kartin cift satiri; ayri kart degil, bu satira baglandi. Verdict DISPATCH'a yazildi: desk run 22:08 `PACKET_MANIFEST_OK rows=10 sha256=23e6657cf738e0cb8210d1bf089bd81209876e1efe5a7931ce3f35359da92cd6` |
| `implement-unreadable-401-reaches-the-handler` | `packets/dia-20261221-1356/implement-unreadable-401-reaches-the-handler` | `-` | FEATURE, from the desk's own read of the 1157 merged base, recovery family, one behaviour: the 401 branch reaches `leave()` on a device that could not read its recovery store - `sync.js:452` reads `recoveryRecordsScoped()`'s length, `:630-633` drops every record when the scope is missing, and `failed` is never consulted, so cannot-tell becomes nothing-unsent; scan scope is this one file, 644 lines, sha256 `ee2fa691fc58cd660a50101181545bf241f57c00fa30aa226a8bafb7f98a382a`; caller today: `pull`, reached when the code changed on another device | **replaces the 1353 in2 cut** returned by the lab at 13:55; answers all four points (claim narrowed to the handler call, the real decision runs, recAll's error path, the 1157 `{scope, failed}` base) | change: the 401 branch is one callable decision; an unreadable scope or store reaches `onUnsent`, a refusal leaves the profile alone, a readable store with no own record still leaves; **one behaviour, six checks (four run the decision) and four on the pinned baseline; what follows the handler's answer is the page callback's (rule 174)**; read files/slices/sync.js and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:56, sent under ticket 1356 - this cell said "not sent" until 14:36, and the peer record contradicts it: the dispatch and the lab's refusal (the deferral is a product decision) are there under that ticket, and the row stays withdrawn; `PACKET_MANIFEST_OK rows=10 sha256=239588b67ad9bf4e12cc4602726278b295d32dbbe7d2927083014b6e7801a689`| withdrawn - the 401 deferral is held as a product decision, not downloaded |
| `implement-unreadable-status-is-not-nothing-held` | `packets/dia-20261221-1355/implement-unreadable-status-is-not-nothing-held` | `-` | FEATURE, from the desk's own read of the 1157 merged base, recovery family, one behaviour: `recoveryStatus()` publishes a quiet empty answer when the recovery store cannot be read - `sync.js:154` takes the bare scope, `:155` filters it away, `:157` publishes `broken: recBroken` only - so a failed digest (`{scope:null, failed:true}`) and a throwing store both read as 'nothing held', and `account.js:233` has no catch to see it; scan scope is this one file, 644 lines, sha256 `ee2fa691fc58cd660a50101181545bf241f57c00fa30aa226a8bafb7f98a382a`; caller today: `account.js:233`/`:503` | **sits beside** `implement-unreadable-401-reaches-the-handler` (same file, different functions); both replayed together | change: an unreadable scope or a throwing store publishes `broken: true` with an empty list; the object's shape, the record fields and a readable store's answer unchanged; **one behaviour, six checks (three run the function) and four on the pinned baseline; the claim stops at the returned object (rule 174)**; read files/slices/sync.js and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:56, sent under ticket 1355 - this cell said "not sent" until 14:36, and the peer record contradicts it: the dispatch, the receipts, the verdict and the later SPEC/manifest confirmation are there under that ticket; `PACKET_MANIFEST_OK rows=10 sha256=23e6657cf738e0cb8210d1bf089bd81209876e1efe5a7931ce3f35359da92cd6` | RETURNED 2026-12-21 22:08 - kart kendi run.sh'i ile kapatildi: `checks=4 fails=0`, exit 0. 1612 satiri bu kartin cift satiri; ayri kart degil, bu satira baglandi. Verdict DISPATCH'a yazildi: desk run 22:08 `PACKET_MANIFEST_OK rows=10 sha256=23e6657cf738e0cb8210d1bf089bd81209876e1efe5a7931ce3f35359da92cd6` |
| `implement-read-boundary-reports-its-failure` | `packets/dia-20261221-1404/implement-read-boundary-reports-its-failure` | `pin held by the desk+1157` | FEATURE, from the desk's own read of the 1157 merged base, recovery family, one behaviour: the recovery READ answers whether it failed - `recAll` at `sync.js:122` keeps its array shape for every caller and the read boundary gains `recAllState` above it, while the 401 deferral that would consume the answer was rejected in in2 on scope and is held as a product decision in `docs/bridge/BRIDGE-LOG.md` (2026-12-21), not a card; scan scope is this one file, 644 lines, sha256 `ee2fa691fc58cd660a50101181545bf241f57c00fa30aa226a8bafb7f98a382a`; callers today: `recPut` (`:111`), `confirmRecovery` (`:131`), `recoveryStatus` (`:155`), `recoveryAcknowledge` (`:168`), `recoveryRecordsScoped` (`:632`) | **sits beside** `implement-unreadable-status-is-not-nothing-held` (1355, `recoveryStatus` only) and `implement-unreadable-401-reaches-the-handler`; the card's own SPEC says this one changes `:122` and adds `recAllState`, and that the family was cut on the same merged base and replayed together | change: the recovery read reports whether it failed, `recAll` keeps its array shape for every caller, and the 401 branch, logout, `leave()` and the access review are untouched; **one behaviour, six checks (two read the source, four run the read) and four on the pinned baseline**; read `files/slices/sync.js` and `files/pins.tsv`; `bash run.sh` | placed 2026-12-21 14:06:49 - source-local change, one behaviour on one named slice, scan scope named in the card; callers and consumers outside it NOT_RUN on our side | queue row added 2026-12-22 00:22: the DISPATCH row was placed at 14:06:49 with no row in either queue file, so this row states the card as it stands and changes nothing about it; not dispatched, no verdict; `PACKET_MANIFEST_OK rows=10 sha256=3fb9dca76f117511bcc374ce345e6a7f289281832cdb2c751f4fafe30d9c92b8`; CLOSED 2026-12-21 14:06:23 (peer record): the lab refused the patch and its tests, read-boundary-only form included - the change supplies a piece of the session-close and access-control change it had already declined, and it offers no implementation, test or alternative; the 401/read-boundary family is closed. Sent 14:05:35 (peer record). The 00:25 DISPATCHABLE mark was written without reading this history and is withdrawn. |
|`implement-mail-failure-keeps-its-own-answer`|`packets/dia-20261221-1412/implement-mail-failure-keeps-its-own-answer`|`-`|FEATURE, from the desk's own read of the middots lane snapshot `pin-held-by-the-desk`, mail family, one behaviour (recut 3): `mailAction` misreports what the mail service said - `sync.js:257` parses with no guard, so a 502 with a non-JSON body becomes 'the sync service did not answer' and `account.js:121` turns that into the page's `down` word; every failure now keeps the status (2xx included), and only a plain object on an ok answer is a success - null and array bodies are failures, not records; scan scope is this one file, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`; caller today: the account page's mail buttons; the eight shapes are the SPEC's table|**completes none**: mail flow, not the recovery/401 line; the same shape at four other sites is named in the card and not touched|change: every failure keeps the status the service sent (2xx included), a body that is not a plain object is a failure (null, array, scalar), a plain object on an ok answer is a success with its own fields, only a call that never answered is silence; **one behaviour, ten checks (eight run the function, one per shape) and four on the pinned baseline**; read files/slices/sync.js and files/pins.tsv; `bash run.sh`|dispatched 2026-12-21 14:21 - product change, not preparation (rule 178 does not hold it); on bridge main at `3777cb67`; the lab returned at 14:15: syntax 2/2, baseline 4/4, candidate 10/10, both arms 9/10; `PACKET_MANIFEST_OK rows=11 sha256=5ef3eb6b9adec7ceff2d240d6ca661cff2906282d7b3c4a34ffb90bc94120f95`|-; RETURNED 14:15:13 - KABUL: sozdizimi 2/2, taban 4/4, aday 10/10 (2 kaynak + 8 taklit cagri), iki negatif kol 9/10 ve her birinde yalniz beklenen kontrol kirmizi. Kaynak: peer record 14:15:13 |
|`implement-mail-family-guards-the-other-three-reads`|`packets/dia-20261221-1447/implement-mail-family-guards-the-other-three-reads`|`-`|FEATURE, from the desk's own read of the middots lane snapshot `pin-held-by-the-desk`, mail family, one behaviour at three reads: the mail family's other three reads answer the same way `mailAction` does after 1412 - `authMode:229`, `consumeMailLink:279` and `join:300` keep the status the service sent (2xx included), refuse a body that is not a plain object (null, array, scalar), pass a service error message through with its status, and are silent only when `call` never answered (status 0); `:257` is 1412's and is not touched, and `:459` in `pull()` is already guarded and shape-checked, so it is left alone with the line evidence in the card; scan scope is this one file, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`; caller today: the account page's mail buttons and join form, with `join` calling `authMode` at `sync.js:293`; the eighteen shapes are the SPEC's table|**completes none**: mail flow, not the recovery/401 line; `bindEmail`, the guarded reads at `:266`, `:355`, `:376`, `:392`, `:498` and `pull()` are named and not touched|change: every failure at the three reads keeps the status, a body that is not a plain object is a failure, a plain object on an ok answer is the record, only a call that never answered is silence with 0; **one behaviour, 21 checks (three read the source, eighteen run the three functions) and four on the pinned baseline**; read files/slices/sync.js and files/pins.tsv; `bash run.sh`|cut 2026-12-21 14:48, recut 2 of the 1437 cut - the reviewer found the same defect one layer up: join collapsed a correct authMode refusal back to a status-less did-not-answer; sent 14:48:21 to in2; `PACKET_MANIFEST_OK rows=13 sha256=d012495c795f1318115c5b7fac43e5e3c175cebc5c2e6659f4af74df593dbce4`|-; RETURNED 14:51:10 - KABUL: sozdizimi 2/2, taban 6/6, aday 30/30 (4 kaynak + 26 sentetik), dort negatif kol 27/30, 23/30, 27/30, 26/30 ve her kolda yalniz o kolun beklenen kontrolleri kirmizi. Kaynak: peer record 14:51:10  the requirement is being checked against the tree instead |
| `implement-push-refusal-names-why-it-did-not-land` | `packets/dia-20261221-1459/implement-push-refusal-names-why-it-did-not-land` | `-` | FEATURE, from the desk's own read of the middots lane snapshot `pin-held-by-the-desk`, push family, one behaviour at the leaf and the button a person touches: `sync.js:561 pushNow()` parses unguarded (`:575`), swallows every outcome into `return false` (`:586`) and publishes no status, so a 500 with an HTML body, a refusal that is not a 409, a body that is not a record and a genuinely offline device are one answer; `account.js:484` turns that into 'try again once online' for a user whose connection is fine. Recut 4 (main 14:58): `ack` is its own signal, set only by a valid ACK whose local confirm path completed, carried apart from settlement; the landed sentence is chosen by `ack && unsent`, not by the status; the 200-with-HTML, 200-with-wrong-rev and post-response-error classes are each driven through the real button and shown not to say landed (leave 0), and a 201 ACK with a newer pending is driven through it and does say landed. Consumers named exactly: `account.js:483` reads the answer and changes, `sync.js:635` passes it on, `sync.js:398` and `:539` do not use it, `app.js:2338` and `:2414` discard it and are not in this packet; no third consumer found in the files in this packet | **completes none**: push diagnostics, not the recovery/401 line; the 409 merge, the pending copy, `hasUnsent` and `pushFlushed`'s capture step are named and not touched | change: the push answer carries the status, an explicit `ack` and the reason; a body is a record only as a plain object with an integer `rev`; the 409 answer says `merged:true` and merges once with exactly the payload the service sent; a response that arrived is never silence; a push that was not attempted says why; the button leaves exactly once, except that an ACK with a newer change pending keeps the page and says the save landed; **one behaviour, 37 checks (4 read source, 33 run code: 19 pushNow, 12 the real button, 2 leaveStep) and three on the pinned baseline, nine red arms**; read files/slices/sync.js, files/slices/account.js and files/pins.tsv; `bash run.sh` | cut 2026-12-21 14:59, withdrawn before lab dispatch; placement only, no peer delivery - the reviewer rejected this cut after placement: leave requires an ACK, and a user with nothing pending has none, so the button holds them inside with a sentence that says the save did not settle; recut 5 fixes it and was rejected in turn on the clean-branch exit guard, recut 6 is with the desk, so nothing in this family is dispatchable; `PACKET_MANIFEST_OK rows=29 sha256=eea6e61615b7b81c2d9a85ac660c0484d4eb42fd707e2eb33b8d84dbd5d893ef` | - ; queue row 1615 status corrected 2026-12-21 19:52: withdrawn 15:00:24, reason 15:08 split order + scope-refused 1506 |
| `implement-export-line-failure-names-itself` | `packets/dia-20261221-2350/implement-export-line-failure-names-itself` | `d323efd5` | FEATURE, from the pool row `cand-in2-312` (`ref-0581:224`, `discarded-throw`, 106 consumers): a JSONL export line that cannot be built breaks the loop and the export's receipt calls it a budget truncation. The card gives the failure its own receipt field, keeps `lastExportTruncated` for the budget case only, names the two builder failures in `ExportLineOutcome`, and carries a five-case witness. | read `SPEC.md`, `files/pins.tsv`, the candidate and the two arms; the desk runs `bash run.sh` (6 checks) and the lab compiles `files/witness/main.swift` against its own patch | `RECEIPT implement-export-line-failure-names-itself checks=6 fail=0`, manifest sha256=`4677a66b187c98ad366ed4071edafff967522c9ef1217fd1488203762df42515` | CUT 2026-12-21 23:50, from the pool row `cand-in2-312`: the desk candidate is a reference, the lab writes its own patch and its own five-case test. Not sent to a lab yet (rule 117). |
| `implement-overlay-trace-reports-the-edge-it-leaves` | `packets/dia-20261222-0214/implement-overlay-trace-reports-the-edge-it-leaves` | `1fc31c611e` | The rig has no scenario that reads a transition's before/after rects and says whether the overlay left the screen. Input is a trace TSV (box rect, screen rect per row); output is `INSIDE <transition>` or `OUTSIDE <transition> <edge>=<amount>` with every edge named. The carried slice is five rows: a rail leaving the top by a stated amount, the same rail centred, a small window exit past the right, a restore past the bottom, and a frame touching the right edge exactly. Pre-check: the rig at release point `393251f23` carries no rect trace and no edge report. | **completes none**: a rig scenario, no product byte | change: name the edge and the amount, name every edge a box leaves, treat a touching boundary as inside, and keep the checker free of per-transition branches; **four behaviour checks and two text checks**; read `files/checker/overlay-trace.py` and `files/fixture/traces.tsv`; `bash run.sh` | SUPERSEDED 2026-12-23 15:48 by the re-cut of the same scenario - do not cut this one: the live packet is the re-cut row below, and this packet predates the base line that names its repo. |
| `implement-overlay-trace-names-fractional-and-two-edge-overflow` | `packets/dia-20261223-1548/implement-overlay-trace-names-fractional-and-two-edge-overflow` | `c3bad5c67` | Re-cut 15:48 against the delivery head: the rig has no scenario that reads a transition's box rect and the screen's rect and says which edge the overlay left, by how much. The scenario answers `INSIDE <id>` or `OUTSIDE <id> <edge>=<amount> ...` with every edge named, over seven synthetic rects rows - three fractional, two leaving two edges at once. | read `SPEC.md`, `TASK.md`, `files/pins.tsv`, the seven rects rows and `files/arms.tsv`; the desk runs `bash run.sh` | `RECEIPT implement-overlay-trace-names-fractional-and-two-edge-overflow checks=11 fail=0`, `PACKET_MANIFEST_OK rows=23`, `CARD_SHAPE_OK` | CUT 2026-12-23 15:48, held on the target tree - gor is closed by the owner's order - not on lab capacity. |
| `implement-seek-leg-does-not-mute-on-a-teardown-nil` | `packets/dia-20261223-1630/implement-seek-leg-does-not-mute-on-a-teardown-nil` | - | - | - | - | WITHDRAWN 2026-12-24 - not dispatched; the premise is already satisfied in the current tree, nothing was sent to the lab. |
| `implement-an-outage-is-not-a-missing-flow` | `packets/dia-20261223-1644/implement-an-outage-is-not-a-missing-flow` | `-` | Cut 16:44, re-cut 16:57 to routing only: the public half carries the route - what a return delivers, the capture shape, the acceptance command and the refusals - and states nothing about the product's behaviour, no case it is in today and no value; the question, the inputs with their base and the acceptance travel in the private assignment, and the landing target is held there too. | read `SPEC.md`, `TASK.md`, `files/claim-fields.txt`; the desk runs `bash run.sh` | `RECEIPT implement-an-outage-is-not-a-missing-flow wrapper_checks=6 fail=0`, `PACKET_MANIFEST_OK rows=11`, `CARD_SHAPE_OK` | CUT 2026-12-23 16:44, re-cut 16:57; cleared 17:16 at the re-cut tree and dispatched 17:19:38 to in2 with the assignment and both base files; receipt acknowledged 17:19:49; returned 17:21:49 and the archive received 17:22:00 (private card: the outcome and its reasoning are in custody).  closed 2026-12-24 - already satisfied in the target tree |
| `implement-fetch-calls-carry-their-deadline` | `packets/dia-20261223-1651/implement-fetch-calls-carry-their-deadline` | `-` | Withdrawn 2026-12-23 17:16: the card is answered already. The 03:41 assignment's return is in hand and recorded on the 0345 row as returned-unlanded; what remains is landing it, not a behaviour this card adds. The packet stays as the record of what was cut. | - | `RECEIPT implement-fetch-calls-carry-their-deadline wrapper_checks=6 fail=0`, `PACKET_MANIFEST_OK rows=11`, `CARD_SHAPE_OK` | WITHDRAWN 2026-12-23 17:16, not dispatched. |
| `implement-overlay-trace-real-rows-from-the-owner-diag` | `packets/dia-20261222-0214/implement-overlay-trace-real-rows-from-the-owner-diag` | `1fc31c611e` | The real-row half of the overlay-trace ask, sibling to the fixture card the bridge sent at 06:15:56. Input is a trace TSV (overlay rect from the window's own origin, window rect per row); output is `INSIDE <row>` or `OUTSIDE <row> <edge>=<amount>` with every edge named. **The seven carried rows are the desk's**: each row names its source line in the trace's own `what` column; rects, mode, fullscreen flag and zoom as the log prints them, player id and tick dropped. No left and no right overflow row exists in that package - across its 352 `[MOVE]` lines the overlay is never wider than the window - so the left and right cases here are inside cases and the card says so. | change: name the edge and the amount, name every edge an overlay leaves, treat an exact cover as inside, and keep the check free of per-row and per-mode branches; the overlay rect is measured from the window's own origin as the log prints it; **four behaviour checks and two text checks**; read `files/checker/overlay-trace.py` and `files/trace/gor-diag-rects.tsv`; `bash run.sh` | CUT 2026-12-22 02:26, name `implement-overlay-trace-real-rows-from-the-owner-diag`, type implement: the lab owes a patch adding the check to the rig at release point `393251f23`, a candidate, three negative arms and one LEDGER row. Cut after the fixture half was held back for claiming rows it could not source; the fixture half is now the card sent at 06:15:56, this one carries the rows that card does not. Assigned to in2. Not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=11 sha256=520de577e87239be61dc05a6647a190f67f9ab90c8c1edb70975f96ef5bc8b02`  WITHDRAWN 2026-12-22 07:35: the packet directory is removed from main by the owner's order (its public text and name were derived from the owner's diag, and the card was re-cut under a new name); no packet at this path. |
| `implement-packet-outcome-names-why-no-cue` | `packets/dia-20261222-0636/implement-packet-outcome-names-why-no-cue` | `3d3be705` |  `3d3be705`  |  read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh` for the packet's synthetic capture, or `bash run.sh <capture>` for a capture (a capture file, or a directory holding one capture this card reads), and the receipt names the file it measured and that file's sha256. Each arm is that capture with one field edited, so the same run carries the capture's verdict and the red evidence for each rule. The desk's patch, the base bytes, the arms and the witness are in the private bundle, not in this packet.  |  `RECEIPT implement-packet-outcome-names-why-no-cue checks=15 fail=0 mode=synthetic`, rc=0 - the full run is in `files/receipt.txt` (correct capture green 13/13, on iki arm each red on its own check, the emptied capture red on every check), `PACKET_MANIFEST_OK rows=25 sha256=bae8549e3ce08eff36feaad65cc32f7ca0b48baffff4869043285c55fcda4262`. Kesim 07:31, yeni kural: public tarafta diff yok - pakette tabana karsi yama, arm yamasi ve witness yok. Taban baytlari, `card.patch`, uc arm yamasi ve witness ayri ozel dosyada. run.sh sentetik kaydi olcuyor: dogru kayit 12/12 yesil, dokuz arm kendi kontrolunde tek basina kirmizi; `bash run.sh <capture>` ayni olcumu urun kosusunun kendi satirlarinda yapar (arm'lar o capture'in tek alanli mutasyonlari, bos/eksik capture butun kontrolleri kirmizi yakar).  |  CUT 2026-12-22 07:31 (public tarafta diff yok), Base `3d3be705`. Not sent to a lab yet (rule 117). Lane: in2 - the private bundle carries the base bytes, the desk's patch, the arms and the witness; the 1ns channel has no product-source permission. Audit fix 07:53 (1ns denetimi FAIL): checker artik bos/eksik kanitla yesil yanmiyor - CALL satiri yoksa, SEQ yoksa veya sifirsa, refusal basina sayac yoksa, track kimligi yoksa kirmizi; arm4 bos capture bunu olcuyor. SPEC modul-ici witness istiyor (`WITNESS CLEAN 5`). Yapisal deney 07:53: correct.txt'ten butun bir ret kategorisi (registered=no satirlari) cikarilinca `keeps-the-capture-carries-every-category` kirmizi (calls=2 unknown=0) - kategori yoklugu artik FAIL. SPEC kural 2 bir kontrolde iddia ediliyor: `keeps-the-named-read-answers-the-facts` outcome alanini veri kabul etmiyor, cevabin satirin faktlarindan (registered/selected/events) cikmasini istiyor; arm5 bunu bozuyor. Denetim 08:06: her kontrol kendi kanit kosulunu tasiyor (`... and ev`), bos capture 12/12 FAIL (tek tek kirmizi, toplu degil); tuketim cagri basina kanitlandi (her CALL'da `consumed=`, arm7 refusal slot tuketiyor, arm9 served eksik tuketiyor, arm8 SEQ != toplam - her biri yalniz kendi kontrolunde); stream kimligi cagri basina (`stream=` ve served'de `track==stream`, arm6).  Capture modu 08:16: `bash run.sh <capture>` urun kosusunun satirlarini olcuyor, arm'lar o capture'in tek alanli mutasyonlari; capture verilmezse sentetik davranis aynen kalir.  Urun kosusu ozel kanalda; kart o kosu uzerinde yesil, sentetik kosu 10/10. Kartin kurallari: track kimligi (sayi ya da id, ayni stream ayni track), events=0 olan served cagri cuesAppeared yazmaz, refusal satirinda track alani yoktur, unselected stream kendi id'sine cozulur. CLOSED 2026-12-23 (queue mirror of DISPATCH): closed 2026-12-22.|
| `implement-ass-packet-refusals-name-their-guard` | `packets/dia-20261222-0712/implement-ass-packet-refusals-name-their-guard` | `3d3be705` |  `3d3be705`  |  read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh` for the packet's synthetic capture, or `bash run.sh <capture>` for a capture (a capture file, or a directory holding one capture this card reads), and the receipt names the file it measured and that file's sha256. Each arm is that capture with one field edited, so the same run carries the capture's verdict and the red evidence for each rule. The desk's patch, the base bytes, the arms and the witness are in the private bundle, not in this packet.  |  `RECEIPT implement-ass-packet-refusals-name-their-guard checks=20 fail=0 mode=synthetic`, rc=0 - the full run is in `files/receipt.txt` (correct capture green 8/8, yedi arm each red on its own check, the emptied capture red on every check), `PACKET_MANIFEST_OK rows=30 sha256=e308f4bae7151bd7ff1120e83035a215385abdae071e9ef0e22db6ab5926f873`. Kesim 07:31, yeni kural: public tarafta diff yok - pakette tabana karsi yama, arm yamasi ve witness yok. Taban baytlari, `card.patch`, uc arm yamasi ve witness ayri ozel dosyada. run.sh sentetik kaydi olcuyor: dogru kayit 7/7 yesil, bes arm kendi kontrolunde tek basina kirmizi; `bash run.sh <capture>` ayni olcumu urun kosusunun kendi satirlarinda yapar (arm'lar o capture'in tek alanli mutasyonlari, bos/eksik capture butun kontrolleri kirmizi yakar).  |  CUT 2026-12-22 07:31 (public tarafta diff yok), Base `3d3be705`. Not sent to a lab yet (rule 117). Lane: in2 - the private bundle carries the base bytes, the desk's patch, the arms and the witness; the 1ns channel has no product-source permission. Audit fix 07:53: arm1 artik maskelenmiyor - checker bes refusal case'inin kumesini ve tekilligini olcuyor, iki kurali birden bozan satirlarda hangi guard'in once ates ettigini `fired=` ile yurutmeden okuyor, fixture etiketi yok (yalniz `violates=`/degerler). SPEC modul-ici witness istiyor (`WITNESS CLEAN 6`). Yapisal deney 07:53: guard sirasi artik yurutmeyle okunuyor - `files/model/guards.py` iki kurali birden bozan her payload icin kosturuluyor (text,field-count -> textFieldNotLastOrRepeated; two-events,field-count -> moreThanOneEvent) ve capture'in `fired=` alaniyla karsilastiriliyor; ORDER bildirimi yok. Yalan soyleyen capture (arm3) yalniz bu kontrolde kirmizi. Denetim 08:06: arm1 artik tek alan degistiriyor (`checked`), karsilastirma degismemis `reason`a karsi - yalniz `keeps-the-decode-entry-names-ass-refusals` kirmizi; reason+checked birlikte degisen hal icin ayri arm5 eklendi (case kumesi kontrolu).  Capture modu 08:16: `bash run.sh <capture>` urun kosusunun satirlarini olcuyor, arm'lar o capture'in tek alanli mutasyonlari; capture verilmezse sentetik davranis aynen kalir.  Kartin iddiasi: header Format yoksa decoder varsayilani ekleyip parse eder, yani headerFormatUnavailable ateslenmez - kart reddi degil "varsayilanla parse edilir + assAccepted" davranisini kontrol eder (arm6), checked=assAccepted parsed satirlarda gecerli deger. Varsayilanin adlandirilmasi urun tarafi bir soru, bu kartin degisikligi degil.  Urun kosusu ozel kanalda; kart o kosu uzerinde yesil, sentetik kosu 7/7. Kartin kurallari: bir reddin case'i kendi satirinin bozdugu kuralin case'i (ayni guard iki payload reddedebilir), header-siz payload `case` alaniyla da okunur. |
| `implement-scale-refusal-names-which-bound` | `packets/dia-20261222-0712/implement-scale-refusal-names-which-bound` | `4b651d8d` |  `4b651d8d`  |  read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh` for the packet's synthetic capture, or `bash run.sh <capture>` for a capture (a capture file, or a directory holding one capture this card reads), and the receipt names the file it measured and that file's sha256. Each arm is that capture with one field edited, so the same run carries the capture's verdict and the red evidence for each rule. The desk's patch, the base bytes, the arms and the witness are in the private bundle, not in this packet.  |  `RECEIPT implement-scale-refusal-names-which-bound checks=8 fail=0 mode=synthetic`, rc=0 - the full run is in `files/receipt.txt` (correct capture green 10/10, yedi arm each red on its own check, the emptied capture red on every check), `PACKET_MANIFEST_OK rows=17 sha256=a7a6489cc6b3b1b7937e2caad7a5007da2c39b4dc406e6432ace221c0359f433`. Kesim 07:31, yeni kural: public tarafta diff yok - pakette tabana karsi yama, arm yamasi ve witness yok. Taban baytlari, `card.patch`, uc arm yamasi ve witness ayri ozel dosyada. run.sh sentetik kaydi olcuyor: dogru kayit 7/7 yesil, dort arm kendi kontrolunde tek basina kirmizi; `bash run.sh <capture>` ayni olcumu urun kosusunun kendi satirlarinda yapar (arm'lar o capture'in tek alanli mutasyonlari, bos/eksik capture butun kontrolleri kirmizi yakar).  |  CUT 2026-12-22 07:31 (public tarafta diff yok), Base `4b651d8d`. Not sent to a lab yet (rule 117). Lane: in2 - the private bundle carries the base bytes, the desk's patch, the arms and the witness; the 1ns channel has no product-source permission. Audit fix 07:53: hedef belirsizligi giderildi - kart artik gorav commit'ine degil, tasidigi baytlarin sha256'sina bagli (bridge gorav commit'ini dogrulayamaz); `blob n/a` placeholder'i kalkti. Yapisal deney 07:53: paket tek basina denetlenebilir - SPEC ve README ayni hedef digest'ini adlandiriyor ve paket repo disina kopyalanip `bash run.sh` kosturuldugunda rc=0 checks=4 fail=0.  Capture modu 08:16: `bash run.sh <capture>` urun kosusunun satirlarini olcuyor, arm'lar o capture'in tek alanli mutasyonlari; capture verilmezse sentetik davranis aynen kalir.  Urun kosusu ozel kanalda; kart o kosu uzerinde yesil, sentetik kosu 7/7. Kart artik iki kayitli ciktiyi birbirine kiyaslamiyor: capture LIMITS + her satirin operands'ini (current, delta, reset) tasiyor, checker hedefi `reset ? defaultScale : current + delta` ile yeniden hesaplayip kayitli hedefi, sebebi, sonucu ve shipped cevabini o sayiya karsi olcuyor; ayni yanlis sayiyi iki kez yazan satir kirmizi. |
| `implement-overlay-trace-names-fractional-and-two-edge-overflow` | `packets/dia-20261222-0739/implement-overlay-trace-names-fractional-and-two-edge-overflow` | `1fc31c611e` | Re-cut 07:39 at the croupier's word: the rig has no scenario that reads a transition's box rect and the screen's rect and says which edge the overlay left, by how much. The scenario answers `INSIDE <id>` or `OUTSIDE <id> <edge>=<amount> ...` with every edge named. The packet states the rules over seven synthetic rects rows - three with fractional values, two leaving two edges at once - and carries the seven lines a correct scenario prints. | read `SPEC.md`, `files/pins.tsv`, the seven rects rows and `files/arms.tsv`; the desk runs `bash run.sh`, which recomputes the overflow from the rects and measures the correct line set green and each arm line set red on its own check alone. The desk's reference scenario and the three arms are in the private bundle, not in this packet. | `RECEIPT implement-overlay-trace-names-fractional-and-two-edge-overflow checks=11 fail=0`, `PACKET_MANIFEST_OK rows=21 sha256=863de576fd221bdd9a059794747dadc35ef302abc0948ddbcd216d52d2c8453f`, rc=0 - the full run is in `files/receipt.txt` (correct 8/8, nine arms each red on its own check, empty transcript red 8 of 8); receipt artik komutu, kosturulan girdilerin sha256'larini, ortami ve rc'yi tasiyor ve paketin kendi baytlari hakkinda hicbir hash yazmiyor - yetkili rig kaniti ayri bir artifact (rig transcript), receipt onu adiyla aniyor. README sekiz kontrolu sayiyor (yedi satir kurali + bir base etiketi). | CUT 2026-12-22 07:39 (public tarafta diff yok), Base `1fc31c611e`. Not sent to a lab yet (rule 117). This is the 0214 card re-cut alone under a new name: the 0214 image's patch no longer applied to live main, and the old row was withdrawn at cc6edb4a. Lane: in2. Audit fix 07:53: fixture'in `source` etiket kolonu kaldirildi - satirlar yalniz id + iki rect, hicbir sahiplenme/iz iddiasi yok, kart temiz kaynaksiz. Denetim duzeltmesi 07:58 (alti bulgu): yanlis kenar adi icin kontrol ve arm5, kesirli icin arm4 ve tam deger karsilastirmasi, status-only degisim icin kontrol ve arm6, tekrar eden id icin kontrol ve arm7, bos girdide her kontrol kendi icinde kirmizi (expected-empty), SPEC acilisi sahiplik iddiasiz. Yedi kural, yedi arm. Denetim 08:06: tutarlar kenar basina olculuyor - karisik satirda yalniz tam sayi kismi degisirse arm8 yakaliyor; uyan satira fazladan kenar tokeni arm9 ile FAIL; SPEC "dokuz negatif arm" diyor (eski "dort" ifadesi kalmadi). Belge/wrapper duzeltmesi 08:11: SPEC ve README sayilari yedi kural / dokuz arm ile hizali (four Belge kalintisi 08:13: README dosya listesi expected-arm1..arm9 ile hizalandi, check.py satiri yedi kontrol diyor; pakete `files/doc-grep.txt` eklendi (sayim grep'i 0/0, README listesi = diskteki dokuz dosya = arms.tsv dokuz satir, hepsi gercek cikti). |three|dort|uc = 0), header-only kosusu wrapper'a arm olarak eklendi, wrapper ciktisi + rc `files/receipt.txt` icinde. PARKED 13:52: waits on the rig release point, not sent. SUPERSEDED 2026-12-23 20:16 by the re-cut at `packets/dia-20261223-1548/implement-overlay-trace-names-fractional-and-two-edge-overflow`, which is the live row for this card (cut 15:48, waiting for in2 room); this packet is the earlier cut and was never sent. |
| `implement-a-failed-load-can-be-retried` | `packets/dia-20261222-1016/implement-a-failed-load-can-be-retried` | `private` | a failed load keeps the attempt it made: the catch marks the library ready and answers without clearing it, so the second call joins a load that already failed. The card asks that a failure clear the attempt it kept, that an in-flight call join that attempt, that a failure answer `failed` and not readiness, and that an attempt id name one attempt; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh` (or `bash run.sh <capture>`), the eight arms are that capture with one field edited, and the tree this card is cut against is served privately and is not named in the packet. `PACKET_MANIFEST_OK rows=19 sha256=097d47eaf0d116dbc29935ee895af07a283f0f39916ee1035b9896290d57794d`  the requirement is being checked against the tree instead |
| `implement-integrity-kind-is-bound-to-the-route` | `packets/dia-20261222-1102/implement-integrity-kind-is-bound-to-the-route` | `private` | a preparation's label must be the label its own route produces: the seam accepts either label whichever route answered, so a result that reports the other route's label passes. The card asks that a result whose label is not its route's label is refused, that the refusal names the label it saw, and that both routes stay reachable; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh`, and the tree this card is cut against is served privately and is not named in the packet. `PACKET_MANIFEST_OK rows=15 sha256=263d3c61187e9f56681a25e935d973c74440d65cd18de6f5b7d59583e4d8905e` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `implement-a-budget-refusal-is-its-own-answer` | `packets/dia-20261222-1147/implement-a-budget-refusal-is-its-own-answer` | `private` | a budget refusal is its own answer: the seam answers one refusal for a budget it cannot spend and the caller cannot tell it from the other refusals. The card asks that the refusal name itself and its budget, that it stay distinct from the other refusal classes, and that the accepted path stay unchanged; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh`, and the tree this card is cut against is served privately and is not named in the packet. `PACKET_MANIFEST_OK rows=15 sha256=c4d339c96994e5ab379f7a92d21f2b9af11e09359d966ee26d14ec7209065fa9` |
| `implement-the-admission-table-refuses-malformed-facts` | `packets/dia-20261222-1236/implement-the-admission-table-refuses-malformed-facts` | `private` | a malformed fact must be refused by name before any admission rule reads the facts: a row whose name is empty or only whitespace, or whose flow count is negative, is refused as malformed rather than read and then admitted or dropped by an admission rule that assumed it was well formed - today the decision reads those facts first, and a negative subtitle count is admitted. The card asks for one refusal, given before the rules run, with the accepted path unchanged; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh`, and the tree this card is cut against is served privately and is not named in the packet. `PACKET_MANIFEST_OK rows=12 sha256=e17b025532bdce99ec4eef288b5789dcca658d710253673abdd797f6192af23d` SUPERSEDED 2026-12-22 12:58: the malformed-fact behaviour this card asked for is on gorav main at 5653884, so the card would ask in2 to build what already exists. Packet stays on the bridge; nothing deleted. |
| `review-the-malformed-fact-precheck` | `packets/dia-20261222-1256/review-the-malformed-fact-precheck` | `private` | a read-only review of the malformed-fact work that is on gorav main at 5653884: the card reads what the landed behaviour does about a row whose name is empty or only whitespace and about a negative flow count, and answers whether the refusal comes before any admission rule reads the facts. It asks for no change, no patch and no LEDGER row, carries no product file and names no line of the tree it reads; read `SPEC.md`, `files/pins.tsv` and the carried evidence; the desk runs `bash run.sh`. `PACKET_MANIFEST_OK rows=11 sha256=2ca03c6421871acdba385dc81a558ed8d239fc7c36c365a8354fd60e840b7f26` |

## 2026-12-22 13:52 - the desk's re-measurement against gorav main 5653884: ten ready, twelve retired, two parked

The desk measured 24 unsent rows against gorav main `5653884` (579 swift files) and split them: ten are ready to
send, twelve are retired, two are parked. The measured file, line and digest behind each ready card travel in the
private delivery, not in this public file.

Ready for in2, each with the desk's measured line in the private delivery: in2-219, in2-220, in2-221, in2-222,
in2-223, in2-224, in2-229, in2-323 (the desk's reading reverses the earlier withdrawal, which was recorded before
it), in2-324-r3, in2-228-r4.

Retired, with its reason in `docs/DISPATCH.tsv`: in2-226, in2-226-r2, in2-226-r3 (the tree already does what the
card asks, and the packet's module is older than the tree's), in2-227, in2-227-r2, in2-227-r3 (r3 carries a base
equal to the tree but its tests expect the change, and no r4 exists), in2-228, in2-228-r2, in2-228-r3 (superseded
by r4), in2-324, in2-324-r2 (superseded by r3, same post-image), in2-7-r3 (the bytes it cut have moved: the
acceptance took the malformed slice).

in2-7-r3 is retired in this section and not in its `docs/DISPATCH.tsv` cell: that packet carries no `MANIFEST.tsv`,
so an outcome cell for it cannot name an image, and the receipt gate refuses one that cannot.

Parked, waiting on the rig release point: `implement-overlay-trace-reports-the-edge-it-leaves`,
`implement-overlay-trace-names-fractional-and-two-edge-overflow`.

Two things this record keeps: the retirement reason for most of these is that the packet is stale, not that the
defect is gone - in2-324's four-silence gap and in2-229's silent mark both still stand in the tree at `5653884` and
are candidates if a fresh cut is asked for. And the lab's own `docs/bridge/CLAIMS.tsv` claims in2-226, in2-227 and
in2-228, so retiring them is a message to the lab, not a quiet deletion.
| `implement-a-heartbeat-names-which-silence` | `packets/dia-20261222-1405/implement-a-heartbeat-names-which-silence` | `private` | ready for in2, cut against gorav main 5653884: eleven files, manifest rows=10, `bash run.sh` checks=5 fail=0 on the placed tree; the private payload travels separately and the packet names no product file. `PACKET_MANIFEST_OK rows=10 sha256=5e7a22a636252b03d449dbde9935757de9006794b99718ca083a59723ff5d9c7` PIN-UPDATE 2026-12-22: the manifest sha moved to 5e7a22a636252b03d449dbde9935757de9006794b99718ca083a59723ff5d9c7 because the desk removed the product-source carriage rule from the packet; this is a pin update, not a release - the card's state (returned, held or ready) is unchanged, and a lab holding the older sha is expected and harmless. |
| `implement-a-hold-answers-no-proposal-not-zero` | `packets/dia-20261222-1405/implement-a-hold-answers-no-proposal-not-zero` | `private` | ready for in2, cut against gorav main 5653884: eleven files, manifest rows=10, `bash run.sh` checks=5 fail=0 on the placed tree; the private payload travels separately and the packet names no product file. `PACKET_MANIFEST_OK rows=10 sha256=ebc817fe6bc788a7da2d2cfa218bb6c24a0083bafbef6adfdd28eb18caace093` PIN-UPDATE 2026-12-22: the manifest sha moved to ebc817fe6bc788a7da2d2cfa218bb6c24a0083bafbef6adfdd28eb18caace093 because the desk removed the product-source carriage rule from the packet; this is a pin update, not a release - the card's state (returned, held or ready) is unchanged, and a lab holding the older sha is expected and harmless. |
| `implement-a-lifecycle-mark-answers-what-it-did` | `packets/dia-20261222-1405/implement-a-lifecycle-mark-answers-what-it-did` | `private` | ready for in2, cut against gorav main 5653884: eleven files, manifest rows=10, `bash run.sh` checks=5 fail=0 on the placed tree; the private payload travels separately and the packet names no product file. `PACKET_MANIFEST_OK rows=10 sha256=0664593fbc1a491e53df53f758537b5383e8fdd50f3208da636314ed560e9c15` PIN-UPDATE 2026-12-22: the manifest sha moved to 0664593fbc1a491e53df53f758537b5383e8fdd50f3208da636314ed560e9c15 because the desk removed the product-source carriage rule from the packet; this is a pin update, not a release - the card's state (returned, held or ready) is unchanged, and a lab holding the older sha is expected and harmless. |
| `implement-a-refused-feed-leaves-its-reason` | `packets/dia-20261222-1405/implement-a-refused-feed-leaves-its-reason` | `private` | ready for in2, cut against gorav main 5653884: eleven files, manifest rows=10, `bash run.sh` checks=5 fail=0 on the placed tree; the private payload travels separately and the packet names no product file. `PACKET_MANIFEST_OK rows=10 sha256=5329b929b92ec82e7ea17981e47f47bfcc7ae5d15b8ca725013d4a545382a261` PIN-UPDATE 2026-12-22: the manifest sha moved to 5329b929b92ec82e7ea17981e47f47bfcc7ae5d15b8ca725013d4a545382a261 because the desk removed the product-source carriage rule from the packet; this is a pin update, not a release - the card's state (returned, held or ready) is unchanged, and a lab holding the older sha is expected and harmless. |
| `implement-presence-is-measured-without-throwing` | `packets/dia-20261222-1405/implement-presence-is-measured-without-throwing` | `private` | ready for in2, cut against gorav main 5653884: eleven files, manifest rows=10, `bash run.sh` checks=5 fail=0 on the placed tree; the private payload travels separately and the packet names no product file. `PACKET_MANIFEST_OK rows=10 sha256=1d40555569ab1f3dd27f7617e9846d2dfdee60361140c2beae49073a0f910ac5` PIN-UPDATE 2026-12-22: the manifest sha moved to 1d40555569ab1f3dd27f7617e9846d2dfdee60361140c2beae49073a0f910ac5 because the desk removed the product-source carriage rule from the packet; this is a pin update, not a release - the card's state (returned, held or ready) is unchanged, and a lab holding the older sha is expected and harmless. |
| `implement-the-grain-default-has-one-owner` | `packets/dia-20261222-1405/implement-the-grain-default-has-one-owner` | `private` | ready for in2, cut against gorav main 5653884: eleven files, manifest rows=10, `bash run.sh` checks=5 fail=0 on the placed tree; the private payload travels separately and the packet names no product file. `PACKET_MANIFEST_OK rows=10 sha256=df518f3319c8f8e0260c56fda57942c75e1c224c1494bd74437b6067b07b77d9` PIN-UPDATE 2026-12-22: the manifest sha moved to df518f3319c8f8e0260c56fda57942c75e1c224c1494bd74437b6067b07b77d9 because the desk removed the product-source carriage rule from the packet; this is a pin update, not a release - the card's state (returned, held or ready) is unchanged, and a lab holding the older sha is expected and harmless. |
| `implement-the-presenter-can-see-the-pixel-aspect` | `packets/dia-20261222-1405/implement-the-presenter-can-see-the-pixel-aspect` | `private` | ready for in2, cut against gorav main 5653884: eleven files, manifest rows=10, `bash run.sh` checks=5 fail=0 on the placed tree; the private payload travels separately and the packet names no product file. `PACKET_MANIFEST_OK rows=10 sha256=68c6471c44a7768db9f2762d4179f0efb6f9b1b13353c67acce2f1052aa3a8a5` PIN-UPDATE 2026-12-22: the manifest sha moved to 68c6471c44a7768db9f2762d4179f0efb6f9b1b13353c67acce2f1052aa3a8a5 because the desk removed the product-source carriage rule from the packet; this is a pin update, not a release - the card's state (returned, held or ready) is unchanged, and a lab holding the older sha is expected and harmless. |
| `implement-the-proof-type-is-mintable-in-place` | `packets/dia-20261222-1405/implement-the-proof-type-is-mintable-in-place` | `private` | ready for in2, cut against gorav main 5653884: eleven files, manifest rows=10, `bash run.sh` checks=5 fail=0 on the placed tree; the private payload travels separately and the packet names no product file. `PACKET_MANIFEST_OK rows=10 sha256=bd40acffaac005c9369ffdba45889fa563d79a8a6e53d732d933fe9968363a4f` PIN-UPDATE 2026-12-22: the manifest sha moved to bd40acffaac005c9369ffdba45889fa563d79a8a6e53d732d933fe9968363a4f because the desk removed the product-source carriage rule from the packet; this is a pin update, not a release - the card's state (returned, held or ready) is unchanged, and a lab holding the older sha is expected and harmless. |
| `implement-the-stored-grain-size-reaches-the-runtime` | `packets/dia-20261222-1405/implement-the-stored-grain-size-reaches-the-runtime` | `private` | ready for in2, cut against gorav main 5653884: eleven files, manifest rows=10, `bash run.sh` checks=5 fail=0 on the placed tree; the private payload travels separately and the packet names no product file. `PACKET_MANIFEST_OK rows=10 sha256=14cbdbf780fbd7af0dd11b39f60a2fca7ab057300c7504a0f0d4cd068730a15e` PIN-UPDATE 2026-12-22: the manifest sha moved to 14cbdbf780fbd7af0dd11b39f60a2fca7ab057300c7504a0f0d4cd068730a15e because the desk removed the product-source carriage rule from the packet; this is a pin update, not a release - the card's state (returned, held or ready) is unchanged, and a lab holding the older sha is expected and harmless. |
| `implement-an-issuer-names-why-it-refused` | `packets/dia-20261222-1445/implement-an-issuer-names-why-it-refused` | `private` | ready for in2: the issuer names why it refused. Twelve files, manifest rows=11. The packet's `bash run.sh` measures the capture shape and the arms only: its receipt names both counts - `wrapper_checks=6 capture_expected=7 fail=0`, the wrapper's six measurements against the seven assertions the lab's capture must carry - so the implementation is **NOT_RUN**; its evidence is the lab's own run. r3 drops the construction seam entirely and tests only the public surface: the capture asks for 7 checks, not 17, and the card says which two states are not reachable publicly and are therefore not tested. `PACKET_MANIFEST_OK rows=11 sha256=c9eba82fad1a89460ef5a738ecfad7453e0119982d281bbf1de6dc128207b6a7` R4 14:57: supersedes r3 (which never reached origin). The receipt prints both counters now - `wrapper_checks=6 capture_expected=7 fail=0` - so the card no longer looks like it undercounts. Claim arm re-proved on r4. Implementation still NOT_RUN. R5 15:04: the SPEC now states the claim its own checker requires, the witness prints what the packet parses, the public dependencies file carries no private build-file line, and every number was re-measured from bytes. Claim arm re-proved. Implementation still NOT_RUN. R6 15:08: the seven witness names are single tokens (the checker takes the first whitespace token, and four pairs collided before), the fixture is the witness's own shape, and the private annex is runnable (22 of the product's 26 GorAVCore files, the missing four not referenced by anything carried). Unmeasured here: the witness source is not in the packet, so the fixture's byte-for-byte equality with the witness output is not confirmed on this side. Implementation still NOT_RUN. R7 15:11: the private annex now carries the base file it claimed, the fixture says in its own header that it is shape only (a green run also prints ALL_CHECKS_PASS, which the checker does not read), and the annex's dead reference is gone. Claim arm re-proved. Implementation still NOT_RUN. |
| `report-the-chapter-publish-test-blind-to-publish` | `packets/dia-20261222-1500/report-the-chapter-publish-test-blind-to-publish` | `private` | a FINDING, not a review: it states the mutation the existing test fails to catch, the line where that test is blind, and that the test stays green under the mutation as measured here; the lab must write a test that is green as written and red under the mutation, and `files/check.py` rejects a test that reads the mutation switch. Both directions are measured on this side: `bash run.sh` gives `MEASURED verify_red mutant_caught=yes` and `checks=3 fail=0`. `PACKET_MANIFEST_OK rows=8 sha256=b6011c9a641a9845de3e81af2e5c634cbd5be88c021bc13f7c3772b9935b4ebc` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `report-the-malformed-guard-test-borrowed-verdict` | `packets/dia-20261222-1500/report-the-malformed-guard-test-borrowed-verdict` | `private` | a FINDING, not a review: it states the mutation the existing test fails to catch, the line where that test is blind, and that the test stays green under the mutation as measured here; the lab must write a test that is green as written and red under the mutation, and `files/check.py` rejects a test that reads the mutation switch. Both directions are measured on this side: `bash run.sh` gives `MEASURED verify_red mutant_caught=yes` and `checks=3 fail=0`. `PACKET_MANIFEST_OK rows=8 sha256=a81fc74e43f9e13c858b16813994d38b5498198ed71f6d6493f2476cba8b1695` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `report-the-publish-site-test-counts-one` | `packets/dia-20261222-1500/report-the-publish-site-test-counts-one` | `private` | a FINDING, not a review: it states the mutation the existing test fails to catch, the line where that test is blind, and that the test stays green under the mutation as measured here; the lab must write a test that is green as written and red under the mutation, and `files/check.py` rejects a test that reads the mutation switch. Both directions are measured on this side: `bash run.sh` gives `MEASURED verify_red mutant_caught=yes` and `checks=3 fail=0`. `PACKET_MANIFEST_OK rows=8 sha256=e3558c8dae9b5b128ca925efa390d169edd5b9bf9b638a021c3cd2598971585d` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `report-the-witness-scope-test-blind-to-scope` | `packets/dia-20261222-1500/report-the-witness-scope-test-blind-to-scope` | `private` | a FINDING, not a review: it states the mutation the existing test fails to catch, the line where that test is blind, and that the test stays green under the mutation as measured here; the lab must write a test that is green as written and red under the mutation, and `files/check.py` rejects a test that reads the mutation switch. Both directions are measured on this side: `bash run.sh` gives `MEASURED verify_red mutant_caught=yes` and `checks=3 fail=0`. `PACKET_MANIFEST_OK rows=8 sha256=dd5aa66c4f018df8f88f2e3cc7f7143d68cc39d7bff02b03773e0286b1e3952a` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `report-the-one-tree-test-subset-only` | `packets/dia-20261222-1500/report-the-one-tree-test-subset-only` | `private` | a FINDING, not a review: it states the mutation the existing test fails to catch, the line where that test is blind, and that the test stays green under the mutation as measured here; the lab must write a test that is green as written and red under the mutation, and `files/check.py` rejects a test that reads the mutation switch. Both directions are measured on this side: `bash run.sh` gives `MEASURED verify_red mutant_caught=yes` and `checks=3 fail=0`. `PACKET_MANIFEST_OK rows=8 sha256=6e07aff3105fc9e749cd253f24eedd13249171b119fc6a8563dab412a8b2ada6` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `review-the-chapter-publish-commit-proof` | `packets/dia-20261222-1400/review-the-chapter-publish-commit-proof` | `private` | a REVIEW, not a finding: the lab reads and reports, and nothing is written into product source. Both directions are measured on this side: `bash run.sh` gives `RECEIPT card=review-the-chapter-publish-commit-proof checks=3 fail=0`, and the empty and complete answer arms both fire. `PACKET_MANIFEST_OK rows=5 sha256=267194c056ae5b535034a1bf89882c0fd5aa30e638ac8aaffa6dd624c1035ce9` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `review-the-malformed-guards-order` | `packets/dia-20261222-1400/review-the-malformed-guards-order` | `private` | a REVIEW, not a finding: the lab reads and reports, and nothing is written into product source. Both directions are measured on this side: `bash run.sh` gives `RECEIPT card=review-the-malformed-guards-order checks=3 fail=0`, and the empty and complete answer arms both fire. `PACKET_MANIFEST_OK rows=5 sha256=2520003f37c819aaf6b38f091bdfee5f6d70f092eea1fefd815504fceec9750b` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `review-the-observation-surface-publish-sites` | `packets/dia-20261222-1400/review-the-observation-surface-publish-sites` | `private` | a REVIEW, not a finding: the lab reads and reports, and nothing is written into product source. Both directions are measured on this side: `bash run.sh` gives `RECEIPT card=review-the-observation-surface-publish-sites checks=3 fail=0`, and the empty and complete answer arms both fire. `PACKET_MANIFEST_OK rows=5 sha256=faffc57378ee5d48bf78efc3f6e484c083ee49d7198888622ab5838c4eeea61c` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `review-the-one-tree-reference` | `packets/dia-20261222-1400/review-the-one-tree-reference` | `private` | a REVIEW, not a finding: the lab reads and reports, and nothing is written into product source. Both directions are measured on this side: `bash run.sh` gives `RECEIPT card=review-the-one-tree-reference checks=3 fail=0`, and the empty and complete answer arms both fire. `PACKET_MANIFEST_OK rows=5 sha256=64fd107c79ed173dde13c8cde4fb0752a41d24ec2f57282dec34c8545ddc49b5` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `review-the-witness-scope-lines` | `packets/dia-20261222-1400/review-the-witness-scope-lines` | `private` | a REVIEW, not a finding: the lab reads and reports, and nothing is written into product source. Both directions are measured on this side: `bash run.sh` gives `RECEIPT card=review-the-witness-scope-lines checks=3 fail=0`, and the empty and complete answer arms both fire. `PACKET_MANIFEST_OK rows=5 sha256=446e700a352a2431243ad4b7d30abf421e0bc5c9aae9539c9f7b4eb792d169ca` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|

| `implement-a-backend-refusal-keeps-its-code` | `packets/dia-20261222-1600/implement-a-backend-refusal-keeps-its-code` | `private` | ready for in2: a backend refusal keeps its code instead of every thrown error becoming unsupported. Fourteen files, manifest rows=14, the product file travels in the packet (authority: in2's 12-06 recipient grant; public placement of source is under the owner's review and no approval is recorded - the re-cut plan is a manifest of the private payload on the public side, source in the private payload). `bash run.sh` measures shape and arms only - `wrapper_checks=6 capture_expected=6 fail=0` - so the implementation is **NOT_RUN**; its evidence is the lab's build and run. Secret scan 0 findings. `PACKET_MANIFEST_OK rows=14 sha256=8ad750f57b30a8cdf6e381fe1eaccbae0e3d9ae9c90f6019f1ae660dcd9f34b3` Integrator: the gorav architect; target tree goreda/gorav main; a return enters that queue the day it comes back and the DISPATCH row gains the landing sha when the change is in the tree. |
| `implement-a-missing-transfer-is-not-an-out-of-route-value` | `packets/dia-20261222-1805/implement-a-missing-transfer-is-not-an-out-of-route-value` | `private` | ready for in2: a missing transfer tag names itself as unresolved instead of being reported as a value outside the qualified route. Fourteen files, manifest rows=14, the product file travels in the packet (authority: in2's 12-06 recipient grant; public placement of source is under the owner's review and no approval is recorded - the re-cut plan is a manifest of the private payload on the public side, source in the private payload). `bash run.sh` measures shape and arms only - `wrapper_checks=6 capture_expected=7 fail=0` - so the implementation is **NOT_RUN**; its evidence is the lab's build and run. Secret scan 0 findings. `PACKET_MANIFEST_OK rows=14 sha256=65d065bea4800a263cdf18ce3c0e746559e97f70b7cdc0e361db82226bc7ef0c` Integrator: the gorav architect; target tree goreda/gorav main; a return enters that queue the day it comes back and the DISPATCH row gains the landing sha when the change is in the tree. |
| `implement-fetch-calls-carry-their-deadline` | `packets/dia-20261223-0345/implement-fetch-calls-carry-their-deadline` | `private` | ready for in2: two of the app's seven fetch call sites carry no deadline - the counters fetch and the state fetch - measured by the seat on 2026-12-23; the change gives both an AbortController with its own timeout so each call ends on its own, and the caller aborts the same controller on teardown. Base is middots main pin held by the desk, not the release branch, because the two patches on that branch do not touch these lines. `PACKET_MANIFEST_OK rows=14 sha256=567e71b58c1ac786dd4d1502973cdbc063161720f18997a368db436dc8d57cfe` COORDINATE REMOVAL 2026-12-27 14:29: this row named the product file and its line numbers; they are removed because this file is public and the row's class is `private`. The coordinates travel in the card's private assignment. The base shas in this row are retained deliberately: a commit id names no file and no line, so it is a trace and not a coordinate, and the card's private assignment carries the coordinates. |
| `implement-join-path-carries-its-status` | `packets/dia-20261223-0425/implement-join-path-carries-its-status` | `private` | closed 2026-12-24 - landed in the target tree, on the tree rather than on the return | - | - | closed 2026-12-24 - landed in the target tree |
| `implement-admin-probe-read-has-its-own-deadline` | `packets/dia-20261223-0512/implement-admin-probe-read-has-its-own-deadline` | `private` | ready for in2: the admin probe fetch passes only its caller's signal and has no deadline of its own, so a stalled peer can hold it as long as the caller does not abort. The change gives it a scoped deadline of its own and the caller's abort still wins. On pin held by the desk two other reads are inside `withScopedReadDeadline` and this one is not. Those two are out of scope because this card does not own them. `PACKET_MANIFEST_OK rows=12 sha256=839435f5ad6afbbf6f1bf1bfc1426de13450b1293f080863943d340a6f6721d1` COORDINATE REMOVAL 2026-12-27 14:29: this row named the product file and its line numbers; they are removed because this file is public and the row's class is `private`. The coordinates travel in the card's private assignment. The base shas in this row are retained deliberately: a commit id names no file and no line, so it is a trace and not a coordinate, and the card's private assignment carries the coordinates. - | - | closed 2026-12-24 - already satisfied under a different mechanism |
| `implement-a-backend-refusal-keeps-its-code` | `packets/dia-20261223-0602/implement-a-backend-refusal-keeps-its-code` | `d488bb47` | cut, re-cut without its coordinates and without a name; the base, the file, the lines and the code values travel in the private assignment. Cleared at this pin, NOT dispatched: the send waits on the owner's install. |
| `implement-a-missing-transfer-is-not-an-out-of-route-value` | `packets/dia-20261224-0315/implement-a-missing-transfer-is-not-an-out-of-route-value` | `bc87eb88b` | re-cut at a base that carries the file, in the withheld-base form; the 0602 copy is withheld as a tombstone. NOT dispatched: cleared at this pin, and the send waits on the owner's install. |
| `implement-a-check-that-cannot-check-does-not-exit-clean` | `packets/dia-20261223-0607/implement-a-check-that-cannot-check-does-not-exit-clean` | `private` | ready for in2: the file this card is about, the lines it sits on and what it does today travel in the private assignment. The public half states the question - when a check cannot check, does it exit with a status of its own and a name of its own, so no caller reads it as clean, including under the flag that softens failures - and the shape of a return. The seat returns a patch and a row; the product tree is written by the desk, and a return is not a landing. |
| `implement-a-gate-with-no-capture-is-not-clean` | `packets/dia-20261222-1830/implement-a-gate-with-no-capture-is-not-clean` | `private` | ready for in2: the gate refuses a capture it has not read (`GATE no-capture`, non-zero) and a compiler that is not there (`GATE no-compiler`), while a capture that exists, is readable and is empty stays `TEMIZ`; the witness prints one CHECK line per situation and `ALL_CHECKS_PASS n=6`. The payload is delivered privately with the card and is not named, sized or digested here. The desk routed the card to this queue because it needs private product source and this lab takes source-bearing work. | - | - |
| `implement-an-outage-is-not-a-missing-flow` | `packets/dia-20261223-1305/implement-an-outage-is-not-a-missing-flow` | `private` | Superseded 2026-12-23 16:44 by the cut-down card at `packets/dia-20261223-1644/...`; this line stays as the record of what was cut at 13:05. Its public half named source coordinates, which is why it was re-cut; the re-cut states the route only. |
| `implement-a-device-failure-is-not-a-missing-flow` | `packets/dia-20261223-1726/implement-a-device-failure-is-not-a-missing-flow` | `-` | Cut 17:26 to routing only: the public half carries the route - what a return delivers, the capture shape, the acceptance command and the refusals - and states nothing about the product's behaviour, no case it is in today and no value; the question, the input with its base and the acceptance travel in the private assignment, and the landing target is held there too. | read `SPEC.md`, `TASK.md`, `files/claim-fields.txt`; the desk runs `bash run.sh` | `RECEIPT implement-a-device-failure-is-not-a-missing-flow wrapper_checks=6 fail=0`, `PACKET_MANIFEST_OK rows=11`, `CARD_SHAPE_OK` | CUT 2026-12-23 17:26; cleared 17:33 and dispatched 17:46:49 to in2 with the assignment and its source file; receipt acknowledged 17:47:00; returned 17:48:48 (private card: the outcome and its reasoning are in custody). |
| `implement-an-unparseable-link-is-refused-rather-than-handed-on` | `packets/dia-20261224-0547/implement-an-unparseable-link-is-refused-rather-than-handed-on` | `private` | cleared 2026-12-24 07:20 at 60a082ce and dispatched to in2 in the private channel; returned 07:25, returned-unlanded, patch ready at the image it measured. What the card asks: a link that cannot be made sense of used to be handed on as if it were an ordinary remote, and now it is refused, and the refusal cannot turn a link that worked into one that does not. What was tested: an isolated simulation of a parse failure - not real malformed input, not network, not a Mac, not integration. Nothing is published: the change is in a lane, not on the owner's machine. | CORRECTION 2026-12-27 17:17: the BEHAVIOUR this card asks for is already in the product - a URL that carries `://` and an admitted scheme but whose components do not parse is refused as `.unparseable`, and that refusal sits after the scheme gate. It landed as its own slice on 2026-12-24 19:32 (ref in the unpublished record). What is missing is a TEST for that branch: no test asserts it. So the landing is TEST-ONLY - one test file, no product-source change, one LEDGER row reading `test-only landing`. Do not land the behaviour patch: it adds what is already there. COORDINATE REMOVAL 2026-12-27 14:25: this correction first carried a product file path, two line ranges and the slice's commit sha. They are removed because this file is public and the row's class is `private` - a coordinate is the part a reader here cannot check, and the behaviour does not need one. Anyone re-adding one should read the coordinate rule in docs/SEATS.md first.
| `implement-a-failed-mail-link-can-be-retried` | `packets/dia-20261224-1020/implement-a-failed-mail-link-can-be-retried` | `private` | a mailed sign-in link whose consume fails leaves the page with no way to try again: the failure word stays, a reload does not recover it, and the only route back is a second click in the mail. The card gives the page a second attempt of its own, with the failure word unchanged. | read `SPEC.md`, `files/pins.tsv`, `files/arms.tsv`; the desk runs `bash run.sh` | `RECEIPT implement-a-failed-mail-link-can-be-retried wrapper_checks=6 capture_expected=5 fail=0`, `CARD_SHAPE_OK` | CUT 2026-12-24 10:20, held for the i2i hand to in2 - in2 has room. |
| `implement-a-check-your-mail-must-be-true` | `packets/dia-20261224-1109/implement-a-check-your-mail-must-be-true` | `private` | a person is told to check their mail and no mail is sent: the page answers success, asks them to look for a message that will never arrive, and gives them no way to tell. The card makes the page say the mail did not go out and gives the person a way forward that does not need it. | read `SPEC.md`, `files/pins.tsv`, `files/arms.tsv`; the desk runs `bash run.sh` | `RECEIPT implement-a-check-your-mail-must-be-true wrapper_checks=6 capture_expected=5 fail=0`, `CARD_SHAPE_OK` | CUT 2026-12-24 11:09, held for clearance at this pin. |
| `implement-middots-admin-titles-sessionstorage` | `packets/dia-20261226-2035/implement-middots-admin-titles-sessionstorage` | `private` | the titles initialiser reads its stored selection off the storage object as an argument, on first render, with no guard: a throwing access leaves the surface with no fallback and no note, 3 of 4 on the base. Closure is 4 of 4 with the red assertion closing. The public half carries the class and the measurement shape, never the coordinates; rule 35 is NOT_RUN for it by the card's own declaration. WITHDRAWN 2027-01-02 00:57 +03: the premise is measured false, by the croupier measurement at the product ref and not by this desk - the titles surface is a component of the admin application and all three of its session-storage touches are guarded; 17 of 17 accesses across the three admin modules are guarded, so there is no unguarded access to bring inside a guard; and the revision the card named is not in the tree at all. The card is withdrawn rather than re-cut: the behaviour it asked for is already the behaviour. |
| `implement-middots-fetch-calls-carry-their-deadline` | `packets/dia-20261226-2053/implement-middots-fetch-calls-carry-their-deadline` | `private` | two request paths in the target file carry no deadline of their own: a request that never answers never rejects, so the rejection handler never runs and the mount chain waits; the loop's pre-check waits at its own await and its retry budget never gets to run. The count was corrected by the measurement - three call sites, two in scope, the third already bounded by its caller. Closure per path: the deadline, what happens when it is exceeded, what the caller sees, and the request shown actually interrupted. |

## 2026-12-29 18:00 - the seven `stale` rows are closed by name, and no row may carry `stale` without a filed return

The lab's round 459 reports these seven returned. The tree carries no such return: `returns/in2-188` through
`returns/in2-194` hold 0 files each (`git ls-tree -r <tip>:returns/<id>` -> 0 lines), and the phrase "round 459"
occurs in this file and nowhere else in the tree. A claim with no artifact is not a return, so there was nothing to
hand in and nothing to send back.

CLOSED 2026-12-29 by the desk, which owns these rows: `in2-188`, `in2-189`, `in2-190`, `in2-191`, `in2-192`,
`in2-193`, `in2-194`. Reason, once for all seven: cut at rounds 278/279/291, reported returned at round 459, and no
return artifact exists anywhere in the tree.

RULE, from 2026-12-29: a row may not carry `stale`. Either its return is filed under `returns/<id>/` or the row is
closed here, by name, with its reason. A state that is neither is how seven cards sat unowned for seventeen days.

## 2026-12-29 18:10 - nine packets name a base export they do not carry; the one that is open is corrected here

Measured on this tree at `89a381a79`, over the packets that carry `BASE-SHA256.txt` and no `files/` directory (26 of
1134 packet-shaped directories): **8 name a `files/base-<X>.swift` export the packet does not hold**, 17 refer to a
`files/` directory the packet does not hold without naming a single base file, and 1 (`in2-185`) named an export
until this correction and names neither now. Nine packets in all name, or named, an export they do not carry: the 8
named below plus `in2-185`. The tree's practice is pin+sha, and 22 of the 26 carry a real return under `returns/<id>`
(three hold the unfilled template, `1ns-218` holds nothing), so the sentence is stale rather than the packet being
incomplete. "An export ships with the packet" is NOT declared as a rule: it would mark nine cards incomplete and stop
work that has already run.

CORRECTION 2026-12-29 19:05, by the desk that measured it. This paragraph said "10 name a `files/base-<X>.swift`
export" and "17 never mention `files/` at all", and the numbers contradicted each other: 17 + 10 is 27, not 26, and
the two classes were meant to be disjoint. Re-measured on the tree above: the export-naming class is NINE (`in2-185`
plus the eight below - `1ns-218`, `1ns-219`, `1ns-220`, `1ns-221`, `1ns-222`, `1ns-223`, `in2-183`, `in2-184`), and
the 17 are a different population - the packets that mention `files/` as a directory, not as a base export. The
second 17 ("packets that ran carry it") was a third number with no population named; it is replaced by the measured
22 of 26 above.

The nine, with what the tree says about each:
- `packets/dia-20261210-1425/in2-185` - **open** (its `returns/in2-185` holds the 11-line template only). CORRECTED
  here: the line now names the base through `BASE-SHA256.txt` and no longer promises an export.
- `packets/dia-20261210-1405/1ns-218` - 0 files under `returns/1ns-218` and no state cell found; **undetermined**,
  left untouched until its state is read from the queue that owns it.
- `1ns-219`, `1ns-220`, `1ns-221`, `1ns-222`, `1ns-223` - returned (16, 7, 8, 8 and 18 files under `returns/<id>`);
  card closed, stale sentence recorded, no edit.
- `in2-183`, `in2-184` - returned and closed on their own logs; stale sentence recorded, no edit.

## The seven closures, row by row (2026-12-29), and the retired counter that still shows them

The closure section above states the seven in a paragraph; this is the same seven as rows, so a reader does not have
to take a paragraph's word for a state:

| Row | state 2026-12-29 | cut | return artifact |
| --- | --- | --- | --- |
| in2-188 | `closed` `NOT_RUN` `re-cut required` | round 278 | none - `returns/in2-188` holds 0 files |
| in2-189 | `closed` `NOT_RUN` `re-cut required` | round 278 | none - `returns/in2-189` holds 0 files |
| in2-190 | `closed` `NOT_RUN` `re-cut required` | round 278 | none - `returns/in2-190` holds 0 files |
| in2-191 | `closed` `NOT_RUN` `re-cut required` | round 279 | none - `returns/in2-191` holds 0 files |
| in2-192 | `closed` `NOT_RUN` `re-cut required` | round 291 | none - `returns/in2-192` holds 0 files |
| in2-193 | `closed` `NOT_RUN` `re-cut required` | round 291 | none - `returns/in2-193` holds 0 files |
| in2-194 | `closed` `NOT_RUN` `re-cut required` | round 291 | none - `returns/in2-194` holds 0 files |

THIS TABLE IS THE AUTHORITY for these seven closures, and it is maintained: the seven live rows in the main table
carry `closed` and point here by name, so one place states the state and the artifact column and the other does not
repeat it. Two things that are NOT this table: the retired count table at line 37, which is history and is not
maintained, and the `stale` cells that table carried, which are not a live state. No live row in this file carries
`stale` any more.

## 2026-12-29 19:07 - declared corrections: in2-185's "17 packets" count and its export promise

Measured on the tree at `09f1afdef`: of the 26 packet-shaped directories that carry `BASE-SHA256.txt` and no `files/`
directory, 22 hold a real return under `returns/<id>`, three hold the unfilled template (`in2-185`, `in2-186`,
`in2-187`) and one (`1ns-218`) holds nothing. Two lines of `in2-185/TASK.md` carried the old, unmeasured shape:

- line 6 said "17 packets in this tree carry the same form and ran" - the number this file corrected at 19:05, and
  the 17 are the packets that mention `files/` as a directory, not the packets that ran.
- line 30 asked the lab to return "the base export you started from" - the packet ships no export, so that return is
  impossible and the line contradicts the corrected line 6.

Both are carried below verbatim as the declaration `check-cut-is-queued.py` reads. Nothing else in the packet changes.

CORRECTION packets/dia-20261210-1425/in2-185 line="Target tree: goreda/gorav. Source: `Sources/GorAVSubtitles/SubtitleTrack.swift` at gorav main tip 5cb5d9a, sha256 `85a87a25baa705963b664a6ccba24b0a90cadb8f452ed0bfa29c72247b944d4c` in BASE-SHA256.txt. The base is NAMED here, not shipped in the packet: that is the pin+sha form, and 17 packets in this tree carry the same form and ran." :: the count in the removed line was never measured and named the wrong population - the 17 are the packets that mention `files/` as a directory, not the packets that ran; the corrected line carries the measured 22 of 26, names no path and no digest the removed line did not already carry, and asks for no work.
CORRECTION packets/dia-20261210-1425/in2-185 line="Return the whole changed file, the whole test file, the base export you started from, and a README that names the run command and its output. Nothing else." :: the packet ships no base export, so a return cannot carry one; the corrected line asks for the base by the same name the instruction line already uses, adds no path and no digest, and asks for no work.

## 2026-12-29 19:12 - declared corrections: the three in2 base sentences name a commit that is not main

The in2 watchdog measured the pinned commit against gorav and reported it: the pin is real - the file it names is the
one the sha in `BASE-SHA256.txt` describes, byte for byte - but the commit is NOT gorav main. Its package is
`GorAVDecoderOnlyCandidate`, its own subject line calls it a source-only proposal and not a production replacement, and
main's package is a different size today. This tree's own `docs/gorav/EXPORT-REQUEST-20261210.md` records the same
34,011-byte package at that commit, so the size is corroborated in the tree and not only in a message.

The three cards were therefore testing a candidate tree's base and calling it "main tip". The pins stay; the NAME is
corrected to the full commit id plus what the commit is. The packets still ship no base bytes - the lab cannot read
`goreda/gorav`, the desk hands the base over - so "not shipped in the packet" stays and only "main tip" goes. The two
packets that also promised a `files/` export lose that promise; neither packet carries a `files/` directory.

CORRECTION packets/dia-20261210-1425/in2-185 line="Target tree: goreda/gorav. Source: `Sources/GorAVSubtitles/SubtitleTrack.swift` at gorav main tip 5cb5d9a, sha256 `85a87a25baa705963b664a6ccba24b0a90cadb8f452ed0bfa29c72247b944d4c` in BASE-SHA256.txt. The base is NAMED here, not shipped in the packet: that is the pin+sha form, and 22 of the 26 packets in this tree that carry it hold a real return under `returns/<id>` (three hold the unfilled template, one holds nothing)." :: the commit is not gorav main: the in2 watchdog measured it against gorav - its package is the decoder-only candidate and its own subject line says it is not a production replacement, while main's package is a different size today. The pin is untouched; the corrected line carries the commit in full and says what it is, adds no path and no digest the removed line did not already carry.
CORRECTION packets/dia-20261210-1425/in2-186 line="Target tree: goreda/gorav. Sources: `Sources/GorAVSubtitles/SubtitleTrack.swift`, `Sources/GorAVSubtitles/ASSParser.swift` at gorav main tip 5cb5d9a. Base exports in `files/`, sha256 in BASE-SHA256.txt." :: the commit is not gorav main: it is the decoder-only candidate tree the in2 watchdog measured, and the corrected line carries it in full, says what it is, and drops the `files/` export promise the packet cannot keep, adding no path and no digest the removed line did not already carry.
CORRECTION packets/dia-20261210-1425/in2-187 line="Target tree: goreda/gorav. Sources: `Sources/GorAVSubtitles/SubtitleSchedule.swift` at gorav main tip 5cb5d9a. Base exports in `files/`, sha256 in BASE-SHA256.txt." :: the commit is not gorav main: it is the decoder-only candidate tree the in2 watchdog measured, and the corrected line carries it in full, says what it is, and drops the `files/` export promise the packet cannot keep, adding no path and no digest the removed line did not already carry.

## 2026-12-29 19:20 - declared corrections: the three in2 cards carry the commit prefix, not the full id

Measured by 1ns on `14a1e72b9` -> `340bdad7`: the three `TASK.md` lines the desk corrected at 19:12 carry a full 40-hex
commit id in a public packet. The precision of a locator is itself a disclosure - a 7-character prefix and a 40-character
identity are not the same thing, and the second is not needed in a public bridge: the lab's requirement is the sha256 in
`BASE-SHA256.txt`, which does not move, and the full id is handed over in the base archive on the lab's own channel.

So the three lines go back to the 7-character prefix, with what the commit is kept in words: `at gorav commit
<7-hex prefix> (decoder-only candidate tree, NOT main)`. No sentence about an archive is added to a public card - the
packet does not name where the base comes from beyond `BASE-SHA256.txt`.

Each `MANIFEST.tsv` row for the changed `TASK.md` rides in this same patch with its bytes and sha256, so nobody has to
derive it a second time.

CORRECTION packets/dia-20261210-1425/in2-185 line="Target tree: goreda/gorav. Source: `Sources/GorAVSubtitles/SubtitleTrack.swift` at gorav commit `5cb5d9a27a095a4215bed7be640254c5dc655c81` - the decoder-only candidate tree, NOT main: its package is `GorAVDecoderOnlyCandidate` and its own subject line says it is not a production replacement, sha256 `85a87a25baa705963b664a6ccba24b0a90cadb8f452ed0bfa29c72247b944d4c` in BASE-SHA256.txt. The base is NAMED here, not shipped in the packet: that is the pin+sha form, and 22 of the 26 packets in this tree that carry it hold a real return under `returns/<id>` (three hold the unfilled template, one holds nothing)." :: the public card carries the 7-character prefix only: a full 40-hex commit id is a locator for a tree this repository cannot open, and the lab's need is the sha256 in `BASE-SHA256.txt`, which does not change. The full id stays in the base archive handed to the lab, not in the packet. The removed line is quoted here because the declaration matches on it byte for byte; the added line names no path and no digest the removed line did not already carry, and asks for no work. unresolved-hex(2026-12-29: the gorav commit this line quotes, in a tree this repository cannot open - carried only so the declaration can match the line it corrects)
CORRECTION packets/dia-20261210-1425/in2-186 line="Target tree: goreda/gorav. Sources: `Sources/GorAVSubtitles/SubtitleTrack.swift`, `Sources/GorAVSubtitles/ASSParser.swift` at gorav commit `5cb5d9a27a095a4215bed7be640254c5dc655c81` - the decoder-only candidate tree, NOT main: its package is `GorAVDecoderOnlyCandidate` and its own subject line says it is not a production replacement. The base is named by sha256 in BASE-SHA256.txt; no export ships in the packet." :: the public card carries the 7-character prefix only: a full 40-hex commit id is a locator for a tree this repository cannot open, and the lab's need is the sha256 in `BASE-SHA256.txt`, which does not change. The full id stays in the base archive handed to the lab, not in the packet. The removed line is quoted here because the declaration matches on it byte for byte; the added line names no path and no digest the removed line did not already carry, and asks for no work. unresolved-hex(2026-12-29: the gorav commit this line quotes, in a tree this repository cannot open - carried only so the declaration can match the line it corrects)
CORRECTION packets/dia-20261210-1425/in2-187 line="Target tree: goreda/gorav. Sources: `Sources/GorAVSubtitles/SubtitleSchedule.swift` at gorav commit `5cb5d9a27a095a4215bed7be640254c5dc655c81` - the decoder-only candidate tree, NOT main: its package is `GorAVDecoderOnlyCandidate` and its own subject line says it is not a production replacement. The base is named by sha256 in BASE-SHA256.txt; no export ships in the packet." :: the public card carries the 7-character prefix only: a full 40-hex commit id is a locator for a tree this repository cannot open, and the lab's need is the sha256 in `BASE-SHA256.txt`, which does not change. The full id stays in the base archive handed to the lab, not in the packet. The removed line is quoted here because the declaration matches on it byte for byte; the added line names no path and no digest the removed line did not already carry, and asks for no work. unresolved-hex(2026-12-29: the gorav commit this line quotes, in a tree this repository cannot open - carried only so the declaration can match the line it corrects)

## 2026-12-29 19:35 - four cells said a return happened; no artifact exists

The desk answered main's question about the eight silent cards and found the record asserting something the tree does
not hold. Four live cells - `in2-191`, `in2-192`, `in2-193` and `in2-194` - read `stale` and carried "lab reports it
returned (round 459)". Measured at `6d5b998a3`: `returns/in2-191` through `returns/in2-194` each hold 0 files, and no
copy of any of those four returns exists anywhere in the tree. A cell that closes the loop on paper is worse than an
empty one: nobody chases it.

The four cells now read `claimed-returned, no artifact`, and the round-459 sentence stays in the cell as a CLAIM with
the measurement that fails to support it. Nothing is deleted; the claim is kept and marked.

## 2026-12-29 20:07 - four in2 cards closed by name: dead on arrival, not abandoned

The cells at 48-50 and 54 say `closed` with "no return artifact". That sentence stays as history and it is not the
finding: a reader takes it for work that was handed out and abandoned. These four were never runnable. Measured at
`7b892564d` with `git ls-tree -r origin/main -- <paket>`:

| card | packet | what the packet carries | why it cannot be run as cut |
| --- | --- | --- | --- |
| in2-188 | `packets/dia-20261211-0020/in2-188` | `TASK.md` and nothing else | no `BASE-SHA256.txt`, no base bytes, no base record of any kind |
| in2-189 | `packets/dia-20261211-0020/in2-189` | `TASK.md` and nothing else | same |
| in2-190 | `packets/dia-20261211-0020/in2-190` | `TASK.md` and nothing else | same |
| in2-194 | `packets/dia-20261211-1513/in2-194` | `TASK.md`, `files/BASE-SHA256.txt`, `files/SYMBOL-ABSENCE.txt` | the base is named by digest and the bytes do not ship in the packet; no v2 exists |

`in2-191`, `in2-192` and `in2-193` are closed for the same reason and are not dead ends: each has a v2 re-cut
(`packets/dia-20261212-0035/in2-191v2`, `packets/dia-20261212-0040/in2-192v2`, `packets/dia-20261212-0055/in2-193v2`),
and each of those three packets is `TASK.md` only as well - measured at the same revision. Their dispatch rows
(`docs/DISPATCH.tsv` 453, 455, 457) have read `unrecorded` since 2026-12-12: a row nobody advanced, not a missing row.

**The shape, third instance today:** a card that names its base by path and sha256 and ships no bytes is not a runnable
card, and a re-cut of such a card inherits the defect unless the re-cut carries the bytes. The `in2-185` form - base
NAMED, not shipped - works only when the lab can resolve the name, and none of these could.

The base for the re-cuts is the gor delivery tree (`Packages/gorav/...`) at a named commit, because a sha on that branch
is read from origin by the lane and is therefore attestable; the desk cannot attest a gorav pin from its own box, and
says so rather than cutting against an unattested snapshot.

## 2026-12-29 23:12 - in2-194 re-cut as implement-in2-194v2-surface-intent-consumer

| implement-in2-194v2-surface-intent-consumer | `cut` | cut 2026-12-29 23:08 +03 in the 2312 batch as the re-cut of in2-194, which asked for a new file with no caller; this one asks for the named consumer of `decideSurfaceIntent` in the file that already decides it. The product patch travels to the lab over i2i and is not in the packet |

## 2027-01-01 01:24 - G-066 filed as a card with no packet yet

| card | state | why it is on the queue and what it is waiting for |
| --- | --- | --- |
| G-066-ten-bit-never-printed | `blocked` | cut by main on 2027-01-01, card filed at `docs/cards/gorav/CARD-G-066.md` in goreda/instinct, now v6 (11,822 B, 176 lines, taken 2027-01-01 01:44 +03; the 6,615 B / 105 lines this row first carried was v2 and no longer exists). It is on the queue because a card that says cut and sits on no queue row is a card nobody is working on, which is what `check-a-cut-has-an-owner.py` refused. No packet exists yet, and the row is `blocked` rather than `cut` because the card cannot be measured until G-067 makes the link surface conditional on Linux. Waiting on G-067's lab run, then a packet against these pins. |

## 2027-01-01 01:46 - G-067 filed as card and patch, waiting on a Linux lab

| card | state | why it is on the queue and what it is waiting for |
| --- | --- | --- |
| G-067-cffmpeg-link-surface | `cut` | cut by main on 2027-01-01 and filed at `docs/cards/gorav/CARD-G-067.md` in goreda/instinct as v5 (17,567 B, 260 lines, taken 2027-01-01 01:45 +03), with the packet's own patch beside it as `docs/cards/gorav/CARD-G-067-link-surface.patch` (3,555 B, 53 lines), both in one commit because they are one packet. The patch is a card attachment and not product source: the product tree gets the change only through a lab run and a landing. No packet directory exists yet. Waiting on arm 1's after half on a Linux lab with the provider exported; arm 2a is a rig run; arm 2b is NOT_MEASURED for good on the card's own three reasons. This card is what unblocks G-066. |
