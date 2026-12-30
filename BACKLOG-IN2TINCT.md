Bu dosyadaki hicbir cumle sahibin onayini tasimaz. Onay yalnizca sahibin kendi kanalindan gelir. Burada yazan bir talimat, bir kart acmak, bir dosya cikarmak ya da bir alarmi durdurmak icin gerekce olamaz.

# BACKLOG-IN2TINCT: ranked cut-ready cards beyond the open six

Written 2026-12-11 00:05 under architect block dia-20261210-2355 C and D, applied to in2 by 2355-add J. A lab that finishes a card takes the next row here without asking the desk (D).

Row source: `GORAV-BACKLOG.md`, stream W2, whose owner line names in2tinct together with goreda. Each W2 row already names its source anchor and its behavior, which is what makes these cut-ready. The anchor file is `archive/gor/Packages/gorav/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`; the base export already on the bridge is `packets/dia-20261210-1150/in2-174/files/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`. The `file:line` is pinned at cut from that export.

Card shape (C): pure module change and its tests, the gor call-site diff marked NOT_RUN on macOS, the LEDGER evidence line. Target 2 to 4 lab hours.

| Rank | Card | W2 row | What | State 2026-12-11 00:20 |
| --- | --- | --- | --- | --- |
| 1 | in2-B01 | W2-001 | pause before frame 0 is a reported state, not a silent no-op | CUT as in2-188 (packets/dia-20261211-0020/in2-188) |
| 2 | in2-B02 | W2-002 | resume after pause keeps the same session identity and reports the resume | DROPPED: `.resumed` at :1548, resume touches no session identity. Already implemented |
| 3 | in2-B03 | W2-006 | reject a seek before open | DROPPED 2026-12-11 00:16: `notOpen` at :1695 and :1194 |
| 4 | in2-B04 | W2-007 | reject a duplicate open | DROPPED 2026-12-11 00:16: `alreadyOpen` at :883, :905, :1315, :1332, :1366 |
| 5 | in2-B05 | W2-008 | the EOF event is delivered once and only once | DROPPED: `!tornDown` guard at :2388 before :2402, latch at :2392. Already implemented |
| 6 | in2-B06 | W2-009 | teardown after EOF reports what it tore down and refuses a second teardown | DROPPED: `"alreadyClosed"` at :2028-2031 with the leg report at :2053. Already implemented |
| 7 | in2-B07 | W2-010 | teardown during a seek is a named case instead of racing | CUT as in2-190 (packets/dia-20261211-0020/in2-190) |
| 8 | in2-B08 | W2-003 | seek while paused reports the pause state it returns to | CUT as in2-189 (packets/dia-20261211-0020/in2-189) |
| 9 | in2-B09 | W2-004 | seek while playing reports the playing state it returns to | FOLDED into in2-189: same field `wasPausedAtSeek`, and two cards on one seam is the shape the desk refused on 2026-12-10 14:25 |
| 10 | in2-B10 | W2-005 | the first frame after a committed seek is the reported one, and a stale frame is a named case | NOT CUT: the path already re-arms one frame per generation (`tracker.firstFrame` at :2304, `emitFirstFrame` at :2368) and the read is unfinished; cutting now risks a second dead row |

## Cut notes

- Ranks 8 to 10 sit next to in2-174's seek surface. The desk reads `returns/in2-174/PlaybackCore.swift` and `CoreSeekTests.swift` before cutting them, and drops any row that in2-174 already covers, with the line written here.
- No row on this list is a plan, an options table, a comment-only change or a check of a check.
- The stream has twelve rows; the two not listed here are the ones whose behavior the desk has not read yet, and they are added when the top ten are consumed.

## Why this list is not the ASS lane

in2's open cards (182 to 187) are subtitle and tool work. These ten are the embedded session lane, so a pull from here does not collide with an open card's file and the WIP of 3 stays meaningful.

## State 2026-12-11 00:20 (round 156): one row left, the stream is nearly exhausted

Seven of the ten rows above are consumed: three cut as in2-188, in2-189 and in2-190, three dropped because the shipped file already has the behaviour, and W2-004 folded into in2-189. Only `W2-005` is still a live row, and it needs the rest of the seek-path read before it is cut.

The two rows of the stream not listed in the table, `W2-011` (frames exceed 240 on the E1 fixture) and `W2-012` (close latency below 300 ms on a real process), are bench measurements on a running process, not pure-module cards with a Linux-runnable test. They cannot be cut as desk cards without breaking the card shape, so they are named here as measured rows for whoever holds the bench, not counted toward the backlog.

That leaves this backlog one short of a single row and ten short of the standing ten. The honest next source is a wider gorav export: the playback and render files the bridge does not hold, read the same way the in2-174 export was read. The desk asks goreda for that export rather than cutting thin rows to make a count.

## Refill 2026-12-11 01:05 (round 160): ten ranked rows read from the wider export

Base export for every row below: `packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/` (gorav main `5d90e4a7`, 119 `.swift` files, MANIFEST with a sha256 per file). Rows are `none` in `snapshots/LATEST/gorav/docs/LEDGER.tsv`; each anchor was opened before the row was written, and each absence was checked by grep across the whole export rather than assumed.

**Every card in this refill carries the counting runner by construction**, which is what goreda asked for after 221: the card's test helper increments a `passed` counter, success prints `ALL_CHECKS_PASS n=<count>`, and the runner refuses to exit 0 when `count == 0`. A hollow green cannot be produced, not merely caught later.

| Rank | Card | M1 rows | What | Anchor read at cut |
| --- | --- | --- | --- | --- |
| 1 | in2-191 | `CONF-hdr-fix-tone-mapping` (mobius) | the seeded profile value `tone-mapping=mobius` becomes a typed tone curve instead of a literal in the plan: one pure selector from the configured string to `ToneMapCurve`, an unknown value a typed refusal that never falls back silently, and the wire ID taken from the module's own table rather than re-derived | `Sources/GorAVPlaybackCore/RenderGraph.swift:48-58` (`curveID`: none 0, clip 1, mobius 2, hable 3, reinhard 4); `MobiusToneCurve.swift:10` |
| 2 | in2-192 | `CONF-hdr-fix-gamut-mapping-mode` (perceptual) | the same selector shape for `gamut-mapping-mode`: `perceptual` maps to the perceptual gamut mode and the wire ID comes from the module's mapping, with the other mpv modes refused typed | `RenderGraph.swift:59` (`gamutID`: perceptual 0, otherwise 1); `GamutMap2020to709.swift:106` (`perceptualMap`) |
| 3 | in2-193 | `CONF-hdr-fix-saturation` (-10) | the configured `-10` (mpv's percent scale around 0) becomes a typed saturation on the frame uniform, with the module's own band stated and a value outside it refused rather than clamped | `FrameUniformABI.swift:59` (`(0...2).contains(u.saturation)`); `RenderGraph.swift:44` (`saturation: Float = 1`) |
| 4 | in2-194 | `CONF-global-target-colorspace-hint` (no) | with the hint configured off, the presenter must not claim a negotiated HDR surface: one pure decision from the configured value plus the decoder's report to the surface intent, with the refusal reason named | `GorAVMetalPresenter/core/HDRSurfaceState.swift:22-31` (intent), `:80-95` (fallback reasons), `:118-136` (state) |
| 5 | in2-195 | `CONF-hdr-fix-hdr-compute-peak`, `CONF-dolby-vision-hdr-compute-peak`, `CONF-sdr-fix-hdr-compute-peak` (all `no`) | three profile rows, one key, one function: the peak-compute switch becomes a typed value that decides whether the peak fields are measured or carried, and the three profiles are shown to reach the same seam | `RenderGraph.swift:41-42` (`srcPeakNits`, `dstPeakNits`); `HDRSurfaceState.swift:95-110` |
| 6 | in2-196 | `PROP-demuxer-cache-state`, `PROP-paused-for-cache` | the observed cache state comes back typed: the module carries the outbound policy and nothing inbound, so a demuxer cache state and a paused-for-cache flag are read into one report with its generation, and an absent or malformed value is a named case | `CacheParity/CachePolicyConsumption.swift:59-65` (`CacheConsumption` carries policy fields only); grep across the export: no `demuxer-cache-state`, no `paused-for-cache` anywhere |
| 7 | in2-197 | `PROP-hls-bitrate` | the observed HLS bitrate against the pinned HLS budget: one typed comparison of the measured bitrate with the segment and playlist caps, reporting which cap is at risk rather than a bare number | `CacheParity/HLSCacheBudget.swift:16-48` (`goravPinned`) |
| 8 | in2-198 | `PROP-frame-drop-count`, `PROP-mistimed-frame-count`, `PROP-vo-delayed-frame-count` | three rows on one report: decoder and presenter drop counters come back as one typed snapshot with monotonicity enforced, next to the counters the module already keeps | `CaptureStats/CaptureStats.swift:4-29` (`CaptureCounter` has presenter counters only); grep: no `dropCount`, `mistimed`, `delayedFrame` anywhere |
| 9 | in2-199 | `LAUNCH-cache`, `LAUNCH-cache-secs`, `LAUNCH-cache-pause-initial` | the policy renders the launch argument list: the inverse of the table, so the three launch rows stop being literals in the app and the arguments are built from `CacheTuningPolicy`, with the app-side call marked NOT_RUN on macOS | `CacheParity/CacheTuningPolicy.swift:70-120` (fields and `gorParityBaseline`); grep: no argument builder anywhere in the export |
| 10 | in2-200 | `PROP-video-params-aspect`, `PROP-keepaspect`, `PROP-keepaspect-window` | the aspect and keepaspect rows land in one window-plan function: a typed plan that reports the fitted frame and refuses an impossible fit, instead of a literal aspect in the app | `WindowModePlan.swift:10-42` (`WindowFrame`, `WindowMode`, refusals; no aspect anywhere) |

Cut notes:

- Ranks 1 and 2 are two cards because they land in two different functions (`curveID` and `gamutID`); merging them would be one card with two seams, which C does not ask for.
- Rank 5 merges three rows because they are the same key in three profiles reaching one decision function; rank 8 merges three rows on one report; rank 9 merges three launch rows on one builder; rank 10 merges three window rows on one plan. That is the C merge rule applied, not padding.
- Rank 6 and rank 7 are kept apart: the cache state report is a different type from the HLS bitrate comparison, and the 00:16 warning about two cards on one seam applies.
- No row here is record work, verification work or a check of a check. Each is a pure module change with its tests, the app-side call-site diff marked NOT_RUN on macOS, and the LEDGER evidence line.

waiting on: the desk's packets, cut in rank order as the lab pulls them; the ten rows themselves are cut-ready now, 2026-12-11 01:05.

## State 2026-12-11 13:54 (round 279): rank 1 is cut, nine cut-ready rows remain

Rank 1, `in2-191 CONF-hdr-fix-tone-mapping`, is cut as **in2-191** at `packets/dia-20261211-1353/in2-191/TASK.md` (M1, `n=12`), with both anchors read in the export before the cut: `ToneMapCurve` `ColorStage.swift:17` (five cases, String rawValues), `RenderGraph.curveID(_:)` `RenderGraph.swift:49` (wire IDs 0-4, **no caller anywhere in the export**), and `StageGeometry.swift:73` as the source of the string `auto`. The type is named `ToneMappingSelection` because `ToneMapPlan` is taken at `ColorStage.swift:57`; both reference files are carried whole and neither is edited.

**Cut-ready after this cut: nine (in2-192 to in2-200)**, cut in rank order as the lab pulls them. Nothing on this list was dropped or merged by this round.

## State 2026-12-11 15:13 (round 291): ranks 2, 3 and 4 are cut

**in2-192, in2-193 and in2-194 are cut** at `packets/dia-20261211-1513/`, in rank order, each with its anchors read in the export before the cut:
- rank 2 `CONF-hdr-fix-gamut-mapping-mode` -> in2-192 (`n=10`), anchors `GamutMode` `ColorStage.swift:21` and `RenderGraph.gamutID` `:59` with its existing caller at `:155`;
- rank 3 `CONF-hdr-fix-saturation` -> in2-193 (`n=11`), anchors `FrameUniforms.saturation` `RenderGraph.swift:44`/`:151` and the band `(0...2)` enforced at `FrameUniformABI.swift:59`;
- rank 4 `CONF-global-target-colorspace-hint` -> in2-194 (`n=10`), anchors `HDRNegotiatedIntent` `HDRSurfaceState.swift:22-25` and `PresenterHDRFallbackReason` `:80-95`.

**One placement decision worth recording:** in2-194's decision lives in `GorAVPlaybackCore`, not beside the presenter's enums, because `GorAVMetalPresenter` does not build on Linux - so the two vocabularies are mirrored in core with the relationship stated in the file header, and the presenter file is reference only. A card whose test cannot run proves nothing, and this keeps the test runnable.

**Cut-ready after these three: six (195-200).**

## Refill 2026-12-11 15:33 (round 292): ranks 5, 6 and 7 cut, seven rows written back

Ranks 5, 6 and 7 of the 01:05 list are cut as **in2-195**, **in2-196** and **in2-197** at `packets/dia-20261211-1533/`. Three rows (198, 199, 200) were left cut-ready, so this refill writes seven to hold the standing ten.

Source: the architect's missing-fields table `docs/OBS-MISSING-FIELDS-2026-12-11.tsv` (4,994 B, sha256 `4b45e6b9...` on `lane/gorav/obs-missing-fields`, read through the connected GitHub account) plus the export's own surfaces. Every anchor below was opened in `packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/` before the row was written, and **three rows are held on a file the export does not carry** - stated, not filled.

| Rank | Card | M1 rows | What | Anchor read at cut | Cuttable now? |
| --- | --- | --- | --- | --- | --- |
| 8 | in2-201 | `OBS-F01`, `OBS-F02` | the presented frame size comes back typed: width and height of the frame as rendered, with an absent value before the first presented frame and for an audio-only source, instead of a number nobody published | `HostTransform.swift:56-60` (`EffectiveVideoGeometry.frameWidth`/`frameHeight` at `:57-58`); session exposure `GorAVEmbeddedSession.swift:175` `effectiveVideo` | yes |
| 9 | in2-202 | `OBS-F01`, `OBS-F02` | a degenerate geometry input is a **named refusal**, not `nil`: the rect builder refuses four inputs today (`drawableW/drawableH/frameW/frameH`) and the caller cannot tell which one was zero | `HostTransform.swift:67-68` (`effectiveVideoRect` guard returns `nil`), `:77` (`effectiveVideoGeometry` propagates the same `nil`) | yes |
| 10 | in2-203 | `OBS-F01`, `OBS-F02` | an admission that does not match says **which field** failed: `matches` today collapses session, source, generation, epoch, width and height into one `false` | `StereoLookStageSource.swift:101-105` (six-way conjunction ending in `uncroppedWidth > 0 && uncroppedHeight > 0`); `uncroppedWidth`/`Height` at `:81-82` | yes |
| 11 | in2-204 | product-native (grain) | an out-of-band grain parameter is **refused by name** instead of silently skipped: the scene feed writes four keys only when each value passes a range test, so a bad value leaves the previous one in place as if nothing happened | `PhotonGrainRuntime.swift:112` (`if v.isFinite,v>=0,v<=1{p[key]=v}` over `GR_FRAME_PEAK`, `GR_SCENE_CONTRAST`, `GR_NOISE_LEVEL`, `GR_MOTION_LEVEL`); the error enum already exists at `:3` (`PhotonGrainRuntimeError`, three cases) and is thrown for time at `:100` | yes |
| 12 | in2-205 | `OBS-F09` | the decoder-level drop count is an **honest absence with its reason**: the product has no decoder drop counter, and the pump-side counters are the nearest carried values - the card types the absence and names `outOfOrderDrops` and `nonFiniteDrops` as what it is not | `PlaybackCore.swift:489-500` (`PumpStats.dropped` at `:490`, `outOfOrderDrops` `:499`, `nonFiniteDrops` `:500`); session exposure `GorAVEmbeddedSession.swift:182` `dropped`, `:196` `seekLandingDrops`, `:222` `seekPrerollSkipped` | yes |
| 13 | in2-206 | `OBS-F03`, `OBS-F04` | the display size (coded size times pixel aspect) with an absent value when the aspect is unknown - **never** the coded size substituted for it | HELD: the table's anchor is `MediaInventory.swift:230-232`, and **that file is not in the export** (`find` over 119 `.swift` files: no `MediaInventory.swift`; `grep -rn pixelAspect` returns 0). The nearest carried surface is `StereoLookStageSource.swift:81-82`, which has the coded size and no aspect | no - held on the file |
| 14 | in2-207 | `OBS-F05` | `video-params` as a typed dict with exactly the keys the product carries (`pixfmt`, `w`, `h`, `par`, `colormatrix`) and absent keys absent rather than empty | HELD: the table's anchors are `FFmpegSoftwareDecoder.swift:2022`/`:2157` and `MediaInventory.swift:232`, and **neither file is in the export** (the export holds `GorAVPlaybackCore`, `GorAVMetalPresenter` and `GorAVEmbeddedSession.swift` only) | no - held on the files |

Two table rows are named here as **not cuttable** rather than dropped silently:

- `OBS-F06` container-fps: the value is not carried anywhere and the table itself says the card would be "a read of the demuxer stream frame rate" - the read lives in `FFmpegSoftwareDecoder.swift`, which the export does not carry. Held on the same file as rank 14, not counted as a row.
- `OBS-F07` estimated-vf-fps: the table forbids deriving it from shown/duration, and no rate is measured anywhere (`PlaybackCore.swift:489-507` `PumpStats` counts shown, dropped, waits, starves and pauses and never a rate). A card would have to invent the measurement, so it is not a card.

**The request this refill puts to the architect:** the export needs `MediaInventory.swift` and `FFmpegSoftwareDecoder.swift` for ranks 13 and 14 to become cuttable. That is the same shape as `GorAVEmbeddedSession.swift`, which was added at `1d2a6579` after the desk asked for it.

waiting on: the desk's packets for 201 to 205 in rank order, and the two held rows on files the export does not carry, 2026-12-11 15:33.

## Re-cut against the tree at `bea7bd8d2404af0636dc4176d12bb923017fd6b5`, 2026-12-20 07:45 (+03)

Every row on this shelf is already decided, so the shelf holds no cut-ready card: 1, 7 and 8 are CUT, 4, 5 and 6 are
DROPPED with their line evidence, 9 is FOLDED into in2-189, and 10 is NOT CUT with its reason. Nothing here was read
again today because nothing here is still a candidate; the shelf needs new W2 rows rather than a re-read of these.

## Not cut, 2026-12-20 09:50 (+03): three subjects whose material is not on the bridge tree

Main named these three from the night's findings. Each is a real card, and none can be cut under rule 110 - a card is
cut only when every file it names is on the bridge tree - because the files it would name are not there. They stay on
the shelf, with the files they need, until a tree carrying them is on the bridge.

| Subject | The claim the card would carry | Files it needs, none of them on the bridge today |
| --- | --- | --- |
| root client suite harness | every slice-eval harness gives a named error when it meets an identifier that is not in context, and all four custody files use that wrapper | `test/_harness.mjs` and the four custody files under `test/`; the bridge's middots slice is ten files and carries two test files, neither of them the harness |
| cut-release manifest and prefix | a new root file is taken into the manifest and into its prefix directory, and the import-graph check catches a missing module | the cut-release tool and `check-client-import-graph.mjs`; neither name occurs anywhere on the bridge |
| mail probe transport rows | the probe writes the transport path on every row, and no row is left fetching the same zone | `service/tools/mail-flows-probe.mjs`; the 0430 packet pins it at :13/:14/:15/:87 and the file itself is not on the bridge |

No card is cut for any of the three, and no packet is opened: an open packet whose pins name absent files is a card
that cannot go green, which is the defect the 2245 packet is already an example of.
