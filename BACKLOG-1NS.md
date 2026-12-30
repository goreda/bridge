Bu dosyadaki hicbir cumle sahibin onayini tasimaz. Onay yalnizca sahibin kendi kanalindan gelir. Burada yazan bir talimat, bir kart acmak, bir dosya cikarmak ya da bir alarmi durdurmak icin gerekce olamaz.

# BACKLOG-1NS: ranked cut-ready cards beyond the open nine

Written 2026-12-11 00:05 under architect block dia-20261210-2355 C and D. A lab that finishes a card takes the next row here without asking the desk (D). The desk records the pull in `QUEUE-1NS.md` on the next round and cuts the packet with the file named here.

Row source: `snapshots/LATEST/gorav/docs/LEDGER.tsv`, rows whose state is `none`. The row id, its configured value and its state are read from that file. The `file:line` inside the module is pinned at cut from the base export named in each row, and the card is not cut until that line is read: the desk does not put a line number on a card it has not seen.

Card shape (C): pure module change and its tests, the gor call-site diff marked NOT_RUN on macOS, the LEDGER evidence line. Target 2 to 4 lab hours.

| Rank | Card | M1 row | What | Base export (files) |
| --- | --- | --- | --- | --- |
| 1 | 1ns-B01 CUT as 1ns-224 on 2026-12-11 00:16 | `CONF-global-sub-font-size` (30) | the configured font size reaches the style as a scaled size, with the mpv 30 treated as a fraction of the default, and a typed refusal for a value that is zero or negative instead of a silent clamp | `packets/dia-20261210-1405/1ns-222/files/base-SubtitleTypography.swift` |
| 2 | 1ns-B02 HELD: no border-size seam in the exported typography file; needs the ASS style or renderer export before a cut | `CONF-global-sub-border-size` (0.5) | border size as one pure mapping on the typography module, with the 0 case (no border) reported as a case and not as a zero width | same export |
| 3 | 1ns-B03 HELD: no spacing field in the exported typography file; same prerequisite | `CONF-global-sub-line-spacing` (-15) | line spacing applied to the style with the negative sign preserved and the unit stated; a refusal when the value would make lines overlap | same export |
| 4 | 1ns-B04 | `CONF-global-sub-spacing` (-0.25) | letter spacing as a separate seam from line spacing, with the sign preserved | same export |
| 5 | 1ns-B05 | `CONF-global-sub-margin-x` (100) and `CONF-global-sub-margin-y` (5) | one card for both margins, per the C merge rule: two rows that land in the same margin function are one card, with the x and y defaults carried and the boundary case reported | same export |
| 6 | 1ns-B06 | `PROP-sub-pos` | the sub-pos property read path returns the position with its own type, and an unset property is a named case, not a zero | `packets/dia-20261210-1405/1ns-223/files/base-SubtitleCue.swift` |
| 7 | 1ns-B07 | `PROP-sub-scale` | the sub-scale property read path, same shape as B06, with the launch sub-scale value as the fallback and the source of the value reported | same export |
| 8 | 1ns-B08 | `LAUNCH-sub-visibility` | the launch `--sub-visibility=no` decision becomes a typed launch value instead of a literal in the argument list, with the HUD reason carried | `packets/dia-20261210-1150/1ns-204/files/Sources/GorAVSubtitles/SubtitleController.swift` |
| 9 | 1ns-B09 | `PROP-sub-start` and `PROP-sub-end` | one card for the cue-time property pair: both read paths report the same cue and refuse the same way when no cue is active, which is the family rule applied to two rows on one read path | `packets/dia-20261210-1405/1ns-223/files/base-SubtitleCue.swift` |
| 10 | 1ns-B10 | `CONF-global-sub-ass-override` follow-through | the override policy already returned in in2-180 gets its gor call site pinned: the card is the call-site diff plus the test that the policy reaches the plan, and it is product work because today the policy has no caller in the product tree | `packets/dia-20261210-1405/1ns-220/files/base-SubtitlePlan.swift` |

## Cut notes

- Rank 5 and rank 9 are already merged pairs. Cutting them as separate single-function cards is what C forbids.
- Every row above is state `none` in the LEDGER at `snapshots/LATEST`. A row that has moved to `source` or `linux-run` before the cut is dropped from this list and the reason is written here in the next round.
- B10 is the only row here that depends on a return already decided (in2-180, INTEGRATE). Its base export is the plan file, and the call site is on the gor side, so it is the one card on this list that needs a gor read before it is cut.
- Nothing on this list is record work, verification work or a check of a check. There are no plan, options or comment-only cards here.

## Owed beyond the ten

The subtitle module has more `none` rows than these ten (the full `CONF-global-sub-*` and `PROP-sub-*` sets). When the ten are consumed the desk re-reads `LEDGER.tsv` and refills this file in the same round, so the list never drops below ten while `none` rows remain.

## State 2026-12-11 00:46 (round 157): ranks 1 to 9 returned, rank 10 being cut

Ranks 1 to 9 are returned and live on the 1ns page (G1198, G1199, G1201, G1202, G1203, G1204, G1205, G1207, G1208). Rank 1 (B01) is superseded by the desk's own 1ns-224 cut (G1217) and B01 is closed on its own run line; B02 and B03 are closed on theirs; the desk's 00:16 hold on both is withdrawn. Ranks 8 and 9 (B08, B09) are returned, B08 closed green, B09 back for a test-shape revise.

Rank 10 (B10, `CONF-global-sub-ass-override` follow-through) is being cut as 1ns-225. Base pin: in2-180's returned `SubtitlePlan.swift`, because the force policy and its trailing content-hash field are not in product yet; caller scope `gor@56181f76 archive/gor/Resources/vendor/mpv/mpv.conf:77`. The review-lane grounding is mirrored at `returns/review-1ns-b10-grounding/`.

The follow-up card the review lane asked for, the Track carry of 1ns-221's S6, is being cut as 1ns-226: chained on 1ns-221's returned `ASSParser.swift` (sha256 `0b8f15e9...`) and on `SubtitleTrack.swift` after 219's load rework, sequenced after 221.

This backlog is now empty of cut-ready rows. The next ten cards come from the wider export goreda delivered (`packets/dia-20261211-0040/gorav-5d90e4a7-playback-render.tar.gz`, 119 Swift files: GorAVPlaybackCore 99, GorAVMetalPresenter 20), read the way the in2-174 export was read.

## State 2026-12-11 00:58 (round 158): the ten are consumed, the refill is blocked on one file

Ranks 1 to 10 are all cut or closed now. Rank 10 (B10) is cut as **1ns-225** with its base pin (in2-180's plan file, not the main tip) and its caller scope (the two compute sites); the Track carry the review lane asked for is cut as **1ns-226**, gated on 219's revision.

The refill this file owes is **not cuttable yet, and the reason is one missing file**: the next ten cards come from the wider export goreda delivered (`gorav-5d90e4a7-playback-render`, 119 Swift files: GorAVPlaybackCore 99, GorAVMetalPresenter 20), which reached the desk as a tarball and was held by the inbound gate in round 157. It comes back expanded as `packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/` with a MANIFEST line and a sha256 per file. The desk removed the held tarball from the tree this round rather than shipping an archive the gate refuses again.

So the backlog stands at zero cut-ready rows with 15 open 1ns cards against a floor of 9. The 12:00 TR deadline for a ten-card backlog is met only if that export lands and the ten are read from it; if it does not, the desk reports the shortfall and names the rows it could not cut, one by one, rather than padding the count. That report is owed at 12:00 TR.

waiting on: the expanded playback/render export under packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/, since 2026-12-11 00:58.

## Refill, round 173 (2026-12-11 01:42): the ten are consumed, and the refill stops at the seam

**The queue is empty and this is the finding.** Every rank above is consumed: rank 1 became 1ns-224 (closed on gorav main), rank 10 became 1ns-225 (closed), ranks 4 to 9 became 1ns-232 to 1ns-236 and are in the lab, rank 2 and rank 3 were held and are now overtaken by the implementation (below). **Cut-ready cards in this file at 01:42: zero.**

### Two held ranks are no longer cards: the seam exists now

The held reasons for rank 2 and rank 3 were "no border-size seam" and "no spacing field" in the exported typography file. Read in the newest typography base the desk holds, `packets/dia-20261211-0125/1ns-233/files/SubtitleTypography.swift` sha256 `afe3a6046ba1e5495e4a7277381ff3c60ca811304dd026189dedeb5b2afbcddf`:

- `CONF-global-sub-border-size` (0.5): `public static func borderSize(configured: Double) -> Result<BorderSize, BorderSizeRefusal>` at **:84**
- `CONF-global-sub-line-spacing` (-15): `public static func lineSpacing(configured: Double, lineHeight: Double) -> Result<Double, LineSpacingRefusal>` at **:116**

Both rows are implemented in the chained card tree. They are not cards and must not be cut as cards: when the chain lands on main they move to `source` in the LEDGER with these two lines as the evidence. Until then the honest state is "implemented in the chain, not yet on main", which is neither `none` nor `source`.

### What the next ten would be, and what each one needs

The desk read the module it holds before listing any of these, because a row already implemented is dropped on evidence rather than cut (the W2 lesson). Files read: the newest typography base `afe3a604`, the newest cue base `packets/dia-20261211-0125/1ns-236/files/SubtitleCue.swift` sha256 `20add07a608195b59cceff127859f3b111bc0ccd33e9715a10c9e6674fa8108e`, the newest track base `packets/dia-20261211-0125/1ns-230/files/SubtitleTrack.swift` sha256 `247f5b598a3ef561472ea3179ff921f0e978aa1da095add357e00d3fe0dbb8c8`, and the snapshot module `snapshots/LATEST/gorav/Sources/GorAVSubtitles/` for the files the cards have not touched.

| Rank | Card | M1 row | Seam, read | Cut-ready today |
| --- | --- | --- | --- | --- |
| 1 | 1ns-B11 | `CONF-global-sub-file-paths` (sub;Sub;subs;…) | `SubtitleSidecarPlan` exists in the module but the only copies the desk holds predate the 224-236 chain (`8f387a6b…`) | no: needs the current copy of `SubtitleSidecarPlan.swift` at main |
| 2 | ~~1ns-B12~~ CONSUMED 2026-12-30: `implement-1ns-218v2-sub-auto-modes` is this row and it has run | `CONF-global-sub-auto` (all) | taken by the 218v2 card, which the 1ns lab ran on 2026-12-30: ALL_CHECKS_PASS n=21 (the base's eleven plus the card's ten), rc=0, M7's loop scenario NOT_RUN by name; the return stands at accepted-files-pending-landing until the file lands through the gorav lane | no: consumed - do not cut it again |
| 3 | 1ns-B13 | `CONF-global-sub-fonts-dir` (~~/fonts) | no path-expansion seam in any file the desk holds | no: needs the current copy of the path/config seam |
| 4 | 1ns-B14 | `CONF-global-sub-fix-timing` (yes) | `CueTimingRefusal` (:37) and `SkippedCue` (:63) exist in the cue base, but the module states "nothing here repairs or clamps" | no: needs a decision, see below |
| 5 | 1ns-B15 | `CONF-global-sub-blur` (0.2) | no blur field in the typography base | no: needs a style/decoration model |
| 6 | 1ns-B16 | `CONF-global-sub-gray` (yes) | no gray field | no: same model |
| 7 | 1ns-B17 | `CONF-global-sub-gauss` (0) | no gauss field | no: same model |
| 8 | 1ns-B18 | `CONF-global-sub-shadow-color` + `CONF-global-sub-shadow-offset` | no shadow field; the two rows land in one shadow function, so they are one card when the model exists | no: same model |
| 9 | 1ns-B19 | `CONF-global-sub-font` ("Ackerhof-Book") | no font-family field in the typography base | no: same model |
| 10 | 1ns-B20 | `PROP-sub` | the read path is 1ns-236's, which is in the lab now | no: cut after 236 lands, as the text accessor on the same three-case result |

Rows deliberately **not** on this list: `CONF-global-blend-subtitles` and `CONF-global-subs-with-matching-audio` are renderer and track-selection rows, not subtitle-module rows, and belong to those lanes. `PROP-current-tracks-sub-codec` and `-id` would need a track id the module does not carry, so cutting them would mean inventing where the id comes from.

### The two things that unblock the rest

1. **One export: `Sources/GorAVSubtitles` at main.** The newest subtitle-module files the desk holds are card-tree bases (`afe3a604`, `20add07a`, `247f5b59`), not main. Four of the ten above need nothing else; with that export they become cut-ready in one round.
2. **One decision: `sub-fix-timing`.** mpv's `sub-fix-timing=yes` shortens overlapping cues. This module's stated rule is "nothing here repairs or clamps" (`SubtitleCue.swift`, the `timingRefusal` doc comment). A card cannot both clamp and refuse. The desk's default, if nobody decides otherwise, is: the card reports every overlap as a typed record and changes no time, because a report cannot corrupt a schedule and a clamp can.

## Orders, round 175 (2026-12-11 01:45): the same ten rows, written as orders rather than reasons

A row below is an order with an owner, not an explanation. Nothing here is cut today, and the reason is stated once, per file, at the end of this section.

| # | Card | M1 row | Order | Acceptance shape |
| --- | --- | --- | --- | --- |
| 1 | 1ns-B11 | `CONF-global-sub-file-paths` (sub;Sub;subs;Subs;subtitles;Subtitles;srt;Srt;SRT;ass;Ass;ASS;) | gorav: include `Sources/GorAVSubtitles/SubtitleSidecarPlan.swift` in the export. Desk: read the sidecar search seam and cut the card against that copy. | one pure function over a directory listing and the configured path list, returning candidates in the configured order, with a typed refusal for a path entry that is not a directory name, and the count derived from the file before the run |
| 2 | ~~1ns-B12~~ CONSUMED 2026-12-30 by `implement-1ns-218v2-sub-auto-modes` (ran in the 1ns lab, n=21 rc=0) - do not cut | `CONF-global-sub-auto` (all) | gorav: include `SubtitleAutoLoad.swift`. Desk: cut against that copy. | the auto-load policy as a typed value (`all`, `exact`, `fuzzy`, `no`) with the mode carried and an unknown mode refused by name, not defaulted |
| 3 | 1ns-B13 | `CONF-global-sub-fonts-dir` (~~/fonts) | gorav: include whichever file expands mpv's `~~/` prefix in the product tree; if none exists, say so and the row becomes a design order rather than a card | the prefix expansion as a pure function with `~~` resolving to the config dir passed in, never to the process's home directory behind the caller's back |
| 4 | 1ns-B14 | `CONF-global-sub-fix-timing` (yes) | desk: the decision is made (`DESK-RULES.md` item 13: report, never repair). The card waits only on 1ns-236's returned `SubtitleCue.swift`, because 236 is in the lab on that same file | overlap records carrying both original times and the overlap in milliseconds, no cue time changed anywhere in the card |
| 5 | 1ns-B15 | `CONF-global-sub-blur` (0.2) | gorav: decide whether the product carries a style/decoration model at all. If it does, export it; if it does not, this row and rows 6 to 9 are one design order, not four cards | a blur value carried as a typed style field with a refusal for a negative value, no rendering claim |
| 6 | 1ns-B16 | `CONF-global-sub-gray` (yes) | same as row 5 | the flag carried as a typed value, with the "only when blur is off" rule stated if the product's model says so |
| 7 | 1ns-B17 | `CONF-global-sub-gauss` (0) | same as row 5 | the radius carried as a typed field, zero meaning no gaussian pass and stated as such |
| 8 | 1ns-B18 | `CONF-global-sub-shadow-color` + `-shadow-offset` | same as row 5, one card for both rows (they land in one shadow function) | colour as four components in 0..1 with a refusal outside the range, offset as a signed scaled value, both carried together |
| 9 | 1ns-B19 | `CONF-global-sub-font` ("Ackerhof-Book") | same as row 5 | the family name carried as a typed value with the fallback named, and the empty name refused rather than treated as "use the default" |
| 10 | 1ns-B20 | `PROP-sub` | desk: cut after 1ns-236 lands, as the text accessor on 236's three-case result | the active cue's text with the cue named, `.noActiveCue` shared with 236's refusals, no new result type |

Not on the list, with the reason: `CONF-global-blend-subtitles` and `CONF-global-subs-with-matching-audio` are renderer and track-selection rows and belong to those lanes. `PROP-current-tracks-sub-codec` and `-id` need a track id the module does not carry, so the first order for them is a decision on where the id comes from, not an export.

### Why nothing is cut today, file by file

Not a reason to idle: it is the state of the desk's copies, and each line names the file that closes it.

- `SubtitleCue.swift`, `SubtitleTypography.swift`, `SubtitleTrack.swift`: **in the lab right now** as 1ns-230 and 232 to 236. A card cut on any of them today would be cut on a base a return is about to replace.
- `SubtitleSidecarPlan.swift`: the copies the desk holds are `8f387a6b…` (snapshot and returns) and `49783fb9…` (1ns-212's return), all older than the 224-236 chain. Cutting on an older base is how a card names a line that no longer exists.
- `SubtitleAutoLoad.swift`: copies held are `fd515bdd…` (subset tree) and `bdf2a96b…` (archive tree), both older than the chain.
- no file at all carries blur, gray, gauss, shadow or a font family, so rows 5 to 9 have no base to read until the model question is answered.

When the `Sources/GorAVSubtitles` export at main arrives, the desk compares its file count against the bridge's own module directory and writes the difference as a line in the round, because a file count difference is the explanation for why the queue dried up and it will happen again otherwise.

## Standing condition (round 176, 2026-12-11 01:50): the base is a main-bytes snapshot, the per-card archive is history

Three rules, standing, not notes.

**1. A card is cut from a snapshot directory, and the header names it.** The directory is `snapshots/main-bytes/gorav-<sha12>/`, whose name is the gorav main sha it was taken from. The card header cites **that directory plus the blob sha256 of the file the card is cut from**, read off `FILES.tsv` in that snapshot. A card whose header does not name both is **not cut-ready** and does not go in the queue.

**2. The per-card archive on the bridge is history and never a base.** That is the measured finding: of main's 17 subtitle files only 8 have a byte-identical copy under a `Sources/GorAVSubtitles` path on the bridge, 7 exist only as older bases (ASSParser 16 copies none matching, SubtitleController 17, SubtitleTypography 17, SubtitlePlan 14, SubtitleCueOutput 13, SRTParser 11, VTTParser 11) and 2 have no same-named copy at all (EmbeddedCueSession, SubtitlePacketSequencer); the newest per-card subtitle tree holds 13 files, 1 matching main. A card cut there is cut against bytes nobody can identify. That is what an archive of per-card copies is, not a fault in it, and the count is not an accusation.

**3. A snapshot says whether it has been superseded, and silence is not currency.** `MAIN-SHA.txt` carries `supersedes` and `superseded by` lines. Do not read the absence of a `superseded by` line as proof a snapshot is current: the current one is the snapshot whose sha matches gorav main now, and that can be checked directly. Refreshes ride along with landings rather than getting their own commit, so a new directory name appears when main moves and the old one is superseded from that moment. **If the directory a round is cutting against is superseded mid-round, finish the round against the bytes it started with and say so in the round header** rather than switching bytes halfway.

Snapshot in hand and verified 2026-12-11 01:50: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`, tar sha256 `26544e22433c455614907086d26df468ab557d29b015e84276340f33bf9691bb`, 184320 bytes, 17 files. Independently checked here: every file's bytes, sha256 and git blob sha1 in `FILES.tsv` recomputed from the snapshot's own files, 17 of 17 correct, and the file set and shas identical to the export list received by message. So rows 1 to 4 and 10 of the orders above can be cut from these bytes now; rows 5 to 9 still wait on the style/decoration model question, and the snapshot answers it too: the module at main carries no blur, gray, gauss, shadow or font-family field either.

## Round 177 (2026-12-11 02:05): two cut, and the whole family accounted for row by row

Cut from `snapshots/main-bytes/gorav-0c01c0c7/` (gorav main `0c01c0c7`), each header carrying the directory and the source file's blob sha256:

- **rank 1 `CONF-global-sub-file-paths` cut as `1ns-237`** against `SubtitleAutoLoad.swift` sha256 `5a99db1d…`, not against `SubtitleSidecarPlan.swift` as the order said: that file is a selection policy whose own header states "no Foundation dependency, no file I/O, no discovery", it takes no configured path list and never sees a directory. The order's acceptance shape is unchanged, its file is corrected on the bytes.
- **rank 2 `CONF-global-sub-auto` cut as `1ns-238`**, chained on 237 on the same file.

Rank 3 `CONF-global-sub-fonts-dir` (`~~/fonts`) **is not a card and becomes a design order**. The order's own fallback applies: no file among the 17 carries `~~` expansion, a config dir, or a home-directory call, and the module's three file-touching seams (`SubtitleTrack.load`, `SubtitleSidecarSession`, `SubtitleAutoLoad.discover`) all take an already-built path and none takes a config root. Expanding `~~` is the config layer's job and the module should receive an absolute path; until someone owns that seam there is nothing to cut.

Ranks 4 and 10 stay blocked, now with the reason read off the bytes rather than assumed. `CONF-global-sub-fix-timing` needs `CueTimingRefusal` and `SkippedCue`, and `PROP-sub` needs the three-case result with `.noActiveCue`; **none of those exist in main's `SubtitleCue.swift`** (sha256 `e17bdc50…`, 32 lines, a plain struct with `text` and `contains`). They exist only in 1ns-236's in-lab base `20add07a…` at :37 and :63. A card cut against main bytes would name symbols main does not have, so both are cut in the round 236 returns, not before.

### The whole family, so nobody has to guess why the list is short

Twenty-one `none` rows carry a `sub` id at LEDGER `defbb568`. Every one has a disposition:

| Rows | Disposition |
| --- | --- |
| `sub-file-paths`, `sub-auto` | **cut this round** as 1ns-237 and 1ns-238 |
| `sub-fix-timing`, `PROP-sub` | gated on 1ns-236's return (the refusal types do not exist at main) |
| `sub-margin-x`, `sub-margin-y`, `sub-spacing` | gated on 1ns-233's typography chain: no margin or letter-spacing field exists in `SubtitleTypography.swift` at main |
| `sub-border-size`, `sub-line-spacing` | not cards: implemented in the chained typography base `afe3a604` at :84 and :116, so the row moves to `source` when the chain lands |
| `sub-blur`, `sub-gray`, `sub-gauss`, `sub-shadow-color`, `sub-shadow-offset`, `sub-font` | one design order, not six cards: the module carries no style/decoration model at main, so the question is whether the product has one and who owns it |
| `sub-fonts-dir` | design order: no `~~` expansion seam in the module |
| `subs-with-matching-audio` | not this lane: track selection, not the subtitle module |
| `PROP-sub-pos`, `PROP-sub-scale`, `PROP-sub-start`, `PROP-sub-end` | already carried by cards 1ns-223/234/235; the LEDGER still says `none` because those are in the lab, not on main |

So the subtitle module cannot supply ten cut-ready cards on its own at this moment, and it will not next round either: two rows are cut, two wait on 236, three wait on 233, and the rest are design orders, other lanes, or already implemented. **The next ten have to come from the playback/render lane** (`gorav-5d90e4a7-playback-render`: GorAVPlaybackCore 99 files, GorAVMetalPresenter 20), which needs the same treatment as the subtitle module just got: a main-bytes snapshot with `FILES.tsv`, then cards cut from it. That is an order for the next round, not a reason to idle: the desk reads that export and cuts from it.

## Order, round 178 (2026-12-11 02:20): what the next ten need from playback and render, by path

The subtitle module is accounted for and cannot supply ten. The next ten come from the playback and render lane, and this is the shape they need, named rather than guessed: the desk holds the 5d90e4a7 export in `packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/` (119 files: GorAVPlaybackCore 99, GorAVMetalPresenter 20), but that is a main tip older than `0c01c0c7`, so it cannot serve as a base for the same reason the per-card archive cannot.

**Directories to snapshot**, both under `Sources/`, at the gorav main sha current when the snapshot is taken:

1. `Sources/GorAVPlaybackCore` - 99 Swift files, the property and state lane: `PROP-hwdec`, `PROP-video-params*`, `PROP-video-out-params*`, `PROP-video-dec-params*`, `PROP-video-format`, `PROP-video-frame-info`, `PROP-video-osd`, `PROP-scale`, `PROP-cscale`, `PROP-current-tracks-video*`, `PROP-current-window-scale`, `PROP-osd-scale-by-window`, `PROP-playback-abort`, `PROP-sub-scale`, `LAUNCH-sub-scale`, `CONF-global-blend-subtitles`.
2. `Sources/GorAVMetalPresenter` - 20 Swift files, the render lane, for the rows whose seam is a present-stage geometry or a surface contract.

**Files the desk would cut from first**, read in the 5d90e4a7 tree this round so these are names and not guesses:

- `GorAVPlaybackCore/HostTransform.swift` - `HostTransform`, `HostTransformOutcome`, `hostTransformQuad`, `VideoRect`, `EffectiveVideoGeometry`, `effectiveVideoRect`, `effectiveVideoGeometry`. This is the geometry seam the `video-params` and `video-out-params` rows land on.
- `GorAVPlaybackCore/FrameUniformABI.swift` - `FrameUniformABI`, `FitID`, `Lane`, `valid(_:)`, `FrameUniformConsumerError`, `PresenterUniformConsumer.Block`. The typed-ABI seam for the frame uniform family.
- `GorAVPlaybackCore/ObservationSurface.swift` - carries `hwdec`, so it is where `PROP-hwdec` starts.
- `GorAVMetalPresenter/core/AspectFit.swift` - `PixelRect`, `AspectFit`, `fit(drawableW:drawableH:frameW:frameH:)`, `isLetterbox`. The letterbox seam for the render-side geometry rows. **Cut only against `snapshots/main-bytes/gorav-1351be55/`, not `0c01c0c7`:** `fit` now returns `Result<AspectFit, AspectFitRefusal>` and the old shape does not compile. `MetalCheck.swift:371` is the only call site in the tree.
- `GorAVMetalPresenter/core/RendererTargetSize.swift` - the target-size seam, 622 bytes, small enough to be a first card.
- `GorAVMetalPresenter/core/SurfaceContract.swift` and `GorAVPlaybackCore/HUDStateModel.swift` - both carry `gamma`, so they are where the colour and gamma rows start.

**What the desk needs to make them cards**: the same treatment the subtitle module got - a sha-named snapshot directory `snapshots/main-bytes/gorav-<sha12>/` with `FILES.tsv` (path, bytes, sha256, git blob sha1), `MAIN-SHA.txt` and a tar, taken at current main. Two directories, or one snapshot containing both; the path matters less than the sha in it and the per-file list beside it. With that, each of the rows above becomes a card against identifiable bytes, and the file-count and seam reads above are the map of where each one lands.

## Order, round 179 (2026-12-11 02:40): the ten are M1 after all, and two are cut

Round 178 asked for the playback/render lane and named the video-params seams. That order was wrong on the milestone, and the ledger says so: of the 57 `none` rows in the video/render families, every one is `M2`, and block C defines a card as one M1 gate row end to end. The two M1 rows in that lane are the subtitle-scale pair, already carried by lab cards.

The same snapshot does hold M1 work, in the audio and launch families. Ten M1 rows, ranked, with the seam read at main:

| Rank | Card | M1 row | Seam read at `0c01c0c7` | Status |
| --- | --- | --- | --- | --- |
| 1 | 1ns-239 | `PROP-mute` + `PROP-ao-mute` | `EmbeddedVolumeState.swift` sha256 `e95c97ab...`: `EmbeddedAudioState`, `EmbeddedVolumeOutcome`, `EmbeddedAOMuteSupport`, `isSealed`; no read path reporting mute beside the remembered level | cut |
| 2 | 1ns-240 | `PROP-audio` | `AudioTrackPlan.swift` sha256 `f8b7d8d1...`: `select(_:from:)` and `AudioTrackRefusal` exist; no record of which selector produced the current track | cut |
| 3 | 1ns-241 | `PROP-secondary-sid` | `SubtitleSidecarPlan.swift` sha256 `8f387a6b...`: `SubtitleSidecarSlot.secondary` exists, and `select` has no secondary read path | next, no blocker |
| 4 | 1ns-242 | `LAUNCH-sub-visibility` | `SubtitleController.swift` sha256 `435ebcf6...` carries visibility; the launch decision is still a literal in the argument list | next, no blocker |
| 5 | 1ns-243 | `LAUNCH-volume` | `EmbeddedVolumeState.swift:191` `LaunchAudioState` already types the launch volume; the card is the read path and its refusal, same file as 239, so it chains on it | after 239 |
| 6 | 1ns-244 | `LAUNCH-pause` | `ChromeStateModel.swift` (sha in `FILES.tsv`), `pauseTransition(now:)` at :293; the launch flag is not typed | no blocker |
| 7 | 1ns-245 | `CONF-global-slang` | `AudioTrackPlan` language matching exists; the ordered preference list (`English,english,en,eng`) does not, and it is the same shape as `SubtitleSidecarPlan.selectPreferred` | no blocker |
| 8 | 1ns-246 | `LAUNCH-sub-scale` | `SubtitleSizePreference` is referenced by the launch option; the typed launch value with its restored fallback is the card | no blocker |
| 9 | `CONF-global-embeddedfonts` | design order | no font-embedding seam in any of the 136 files: fonts are a libass/renderer concern and the module carries no font path at all | needs an owner decision |
| 10 | `PROP-user-data-gor-test-vr-sub-dial` | design order | no user-data surface in the module; a test hook is not product work until someone decides where the dial lives | needs an owner decision |

Rows deliberately outside this list, with the reason: the 57 `M2` video/render rows (`PROP-video-params*`, `-video-out-params*`, `-video-dec-params*`, `PROP-scale`, `PROP-cscale`, `PROP-hwdec`, `PROP-video-format`, `-frame-info`, `-video-osd`, `PROP-current-tracks-video*`, `PROP-current-window-scale`, `PROP-osd-scale-by-window`, `PROP-playback-abort`) are real work and the seams are real (`HostTransform.swift` `VideoRect`/`EffectiveVideoGeometry`/`effectiveVideoRect`, `FrameUniformABI.swift`, `AspectFit.swift`, `RendererTargetSize.swift`), but a card on them is an M2 card. That needs one decision from goreda: either block C's "one M1 gate row" widens to "one gate row, M1 or M2", or those rows wait until the M1 set runs out. The desk's default, if nobody says otherwise, is to leave them as M2 rows and not cut them, because the block's wording is specific and the desk does not widen its own mandate. `ENGINE-E1-fallback` and `ENGINE-E1-heat` are measurement programmes, not module cards. `CONF-global-blend-subtitles` needs a decision on whether the blend lands in `MetalRenderer.swift` (154 KB, too large for a 2-4 hour card) or in a new seam.

## Round 180 (2026-12-11 03:00): M2 is open, three video cards cut, three rows leave the backlog

goreda's four answers, applied.

**M2 rows may be cards** (DESK-RULES 16), with two conditions: the header names the milestone beside the blob sha256, and a row whose meaning is still being argued stays out. M3 and M4 stay out entirely.

Cut from `HostTransform.swift` sha256 `7d9e3f3f...`, all three chained on the same file and each header naming M2:

- **1ns-247 `PROP-video-params-w` + `PROP-video-params-h`**: the presented frame size as a typed reading with `.nonPositiveDimension(field:value:)`, no clamp, no invented maximum. n=7.
- **1ns-248 `PROP-video-params-aspect`**: the ratio with the dimensions it came from, a zero dimension refused rather than becoming `+inf`. n=6, chained on 247.
- **1ns-249 `PROP-video-out-params-w` + `PROP-video-out-params-h`**: the drawable size, refusing with its own field names so a reader is not sent to the wrong parameter. n=6, chained on 247.

**`CONF-global-blend-subtitles` is a design order** (DESK-RULES 17): it needs `MetalRenderer.swift`, 154 KB, which is not a card that is too big but a row with no seam. The smallest seam that could carry it: a blend-mode value and its refusal in the module's existing style surface, with the renderer consuming it, rather than a change inside the renderer. Nothing smaller suggests itself yet because the module carries no blend field at all, so the design order is to decide where that field lives.

**`CONF-global-embeddedfonts` and `PROP-user-data-gor-test-vr-sub-dial` are off this backlog** (DESK-RULES 18): they are gor's UI and config layer, not gorav. Not parked as orders, removed, with the reason kept here so nobody re-adds them without reading it.

Remaining ranked cards after this round: 1ns-241 `PROP-secondary-sid`, 1ns-242 `LAUNCH-sub-visibility`, 1ns-243 `LAUNCH-volume` (chained on 239), 1ns-244 `LAUNCH-pause`, 1ns-245 `CONF-global-slang`, 1ns-246 `LAUNCH-sub-scale`, plus the rest of the M2 video set that `HostTransform`, `FrameUniformABI`, `AspectFit` and `RendererTargetSize` can carry.

## Round 181 (2026-12-11 03:20): two more cut, and LAUNCH-sub-scale demoted on evidence

- **`PROP-secondary-sid` cut as 1ns-250** against `SubtitleSidecarPlan.swift` sha256 `8f387a6b...`, 207 lines, M1. The plan already had `SubtitleSidecarSlot.secondary` for the load ledger but `select` returns a bare candidate, so no reading could say which slot a pick belongs to; the card adds the selection record and resolves through `select` rather than beside it.
- **`LAUNCH-volume` cut as 1ns-251** against `EmbeddedVolumeState.swift` sha256 `e95c97ab...`, M1, chained on 1ns-239. `LaunchAudioState` already types the request at :191 and validates through `isValidLevel`; the missing piece is the reading that says what level is in force at start, with an out-of-range request refused rather than clamped.
- **`LAUNCH-sub-scale` is a design order, not a card**: `SubtitleSizePreference` does not exist in any of the 136 files (grep over the whole snapshot returns nothing), so the reference in the launch option is gor's own literal. Until someone names where the launch scale value lives, a card here would invent a type gor already has somewhere else.

Remaining ranked and unblocked: `LAUNCH-sub-visibility` (`SubtitleController.swift` `435ebcf6...`), `LAUNCH-pause` (`ChromeStateModel.pauseTransition` :293), `CONF-global-slang` (ordered language preference over `AudioTrackPlan`'s matching), plus the M2 video set on `HostTransform.swift` (three cards cut), `FrameUniformABI.swift`, `AspectFit.swift` and `RendererTargetSize.swift`.

## Round 185 04:20: caller cards come first, and what that blocks

Block 0205 B makes the gor caller card a precondition. Measured against the path map, these ranked rows are now **blocked behind 1ns-252** rather than merely unstarted, because their module has no product caller and no log line: `PROP-sub-pos`, `PROP-sub-scale`, `PROP-sub-start`/`PROP-sub-end`, `CONF-global-sub-spacing`, `CONF-global-sub-margin-x`/`-y`, and the colour pair already merged as 1ns-228/229. The ranked list keeps its ten, and the honest count of rows a lab can start today is the list minus these, which is why the caller cards for `GorAVSubtitles` (cut as 1ns-252) and then the `ASSParser` colour pair come before any further subtitle row.

What is still startable without a caller card: nothing in the subtitle family. The video family on `HostTransform`, `FrameUniformABI`, `AspectFit` and `RendererTargetSize` is a different module with a different reach question, and its caller card is not written yet either, so the desk owes that one next.

## Round 186 04:35: the video caller card is issued, and the refill rule that follows

`1ns-253 CALLER-video` is cut, so the video family has its caller card. New video rows on `HostTransform`, `FrameUniformABI`, `AspectFit` and `RendererTargetSize` resume **after 1ns-253 returns**, not before: an issued caller card that has not come back proves no reach, and treating it as reach would put the same "not reached" row back in the count with a card number beside it.

Already cut and still startable: 1ns-247, 248 and 249 (HostTransform video parameters, M2), and the subtitle set 237 to 240, 250, 251, plus the two caller cards 252 and 253. So the queue is not empty tonight in either family, which is the first time that has been true since 13:30.
## Round 224 (2026-12-11 05:07): the last two ranked rows are dropped on evidence, and one video row is cut

**`CONF-global-slang` is implemented at main, not a card.** Read in the closure at `1351be55`: `AudioTrackPlan.preferences(configured:)` at `AudioTrackPlan.swift:101`, returning `Result<[String], LanguagePreferenceRefusal>`, with `LanguagePreferenceRefusal` at `:134`. The ordered preference list this backlog described as missing is what that function is. Dropped on evidence, the way the W2 lesson requires, rather than cut as a card that would order a type the module already carries.

**`LAUNCH-sub-visibility` is implemented at main, not a card.** Read in the same closure: `SubtitleController.LaunchVisibility` at `SubtitleController.swift:83`, `LaunchVisibilityRefusal` at `:78`, `launchVisibility(configured:)` at `:97` with the flag-absent and configured sources, and `applyLaunchVisibility(_:)` at `:112`. The launch decision is typed already.

Both rows therefore move to "implemented in product, awaiting the LEDGER state change", not to `none` and not to a card. `LAUNCH-pause` remains 1ns-244, claimed by gorav's lane.

**One row cut: 1ns-258 `PROP-video-format`**, on `LabCropEngine.swift`'s `LabCropPixelFormat` (`:12`), M2, `n=7`. 1ns-253's return lifted the video-family hold, and this row is the one video row whose seam the desk actually holds: `AspectFit.swift`, `RendererTargetSize.swift` and `MetalRenderer.swift` are in `GorAVMetalPresenter`, which the `1351be55` capture does not carry, and `FrameUniformABI.swift` (117 lines) holds the uniform ABI and no property seam. So the rest of the video set still waits on that module's bytes, and the desk will not cut a card against a file it cannot read.

Open cards after this round: 10 (226, 247, 248, 249, 252, 254, 255, 256, 257, 258), at the target. Backlog ranked cut-ready rows: zero, and the refill needs `GorAVMetalPresenter` at current main.
## Round 229 (2026-12-11 06:03): seven gate rows closed by run today, and the refill list stays empty

Recorded at `bf15146`: seven gate rows closed by run - font size, sub-visibility, slang, launch pause, colour and border colour among them. Those are rows this backlog had already dropped as implemented (`CONF-global-slang`, `LAUNCH-sub-visibility`) or never carried (`LAUNCH-pause` is 1ns-244, claimed by gorav's lane), so the ranked list does not change: it stays at zero cut-ready rows, and the refill still needs `GorAVMetalPresenter` at current main for the video set.

**One desk-side correction from the ops seat, applied here:** 1ns-251 `LAUNCH-volume` was run in round 216 - card `ALL_CHECKS_PASS n=7`, exit 0, base red at runner `:14` on the absent `launchReading` - so the "runs NOT_RUN" cell in its REACH row was quoting the return's own declaration rather than an absent run. The cell now carries the round-216 result and the run-record section it comes from. Nothing on that card is left to run.
## Refill, round 231 (2026-12-11 06:20): the M1 rows read against the closure, five cut-ready seams and nine design orders

The ranked list was at zero. This refill does not invent rows: it reads the 44 M1 rows the LEDGER still shows at `none` against the module the desk holds (`snapshots/main-bytes/gorav-1351be55-modules`, 146 files) and against what cards and runs have already closed, and it says per row which of four states it is in. **Every card below waits on the caller card 1ns-252** - the GorAVSubtitles family has no product caller yet, and round 185 made the caller card a precondition. That is the only thing standing between these five and a cut.

### Cut-ready the moment 1ns-252 returns: five cards, seam read

| Rank | Row(s) | Seam read at `1351be55` | Card |
| --- | --- | --- | --- |
| 1 | `PROP-sub-start` + `PROP-sub-end` | `SubtitleCue.startSeconds` / `endSeconds` at `SubtitleCue.swift:9-10`, `contains(seconds:)` at `:29`; `SubtitleController.CueIdentity` at `:13` | one card for the pair (family rule): the active cue's time pair, refusing when no cue is active, the refusal named rather than a zero |
| 2 | `PROP-sub` | `SubtitleController` at `:7` carries `Slot`, `CueIdentity` and `overridePolicy`; no read path reports the current primary track | the current subtitle track as a typed reading, an empty slot a named case, not nil-shaped silence |
| 3 | `PROP-sub-pos` | `SubtitleTypography.SubtitlePositionBounds` at `:155` and `propose(safe:block:)` at `:168` | the vertical position as a typed reading that orders the existing bounds type, out-of-range refused rather than clamped |
| 4 | `CONF-global-sub-file-paths` | `SubtitleAutoLoad.discover(forVideoPath:)` at `:29`, `extensions` at `:11`; the configured directory list (`sub;Sub;subs;...`) is absent | `directories(configured:)` parsing the semicolon list, empty and blank refused, and the discovery path ordered rather than re-implemented |
| 5 | `CONF-global-subs-with-matching-audio` | `SubtitleSidecarPlan.select(_ selector:)` at `:79` with `SubtitleSidecarCandidate.tag` at `:31` | the matching-audio rule as a selector case that reports the tag it matched on, and a refusal when no candidate matches |

### Design orders, not cards: nine rows with no seam in the module

`CONF-global-sub-blur` (0.2), `-gauss` (0), `-gray` (yes), `-shadow-color`, `-shadow-offset` (0.3), `-spacing` (-0.25), `-font`, `-fonts-dir`, `-fix-timing`: the module carries no blur, shadow, letter-spacing or font field at all. Each is a design order naming where the field should live, the same ruling `CONF-global-blend-subtitles` got in round 180, and none of them is cuttable as a card until that decision exists. `LAUNCH-sub-scale` stays a design order for the reason recorded in round 181.

### Already closed or claimed, so not rows any more

`PROP-mute` and `PROP-ao-mute` (1ns-239), `PROP-audio` (1ns-240), `PROP-secondary-sid` (1ns-250), `CONF-global-sub-ass-override` (1ns-225), `CONF-global-sub-auto` (1ns-202/238), `CONF-global-sub-margin-x`/`-y` (1ns-233), `CONF-global-sub-border-size` and `-line-spacing` (implemented in the chained typography tree), `CONF-global-sub-font-size`, `-color`, `-border-color`, `-slang`, `LAUNCH-sub-visibility`, `LAUNCH-pause`, `LAUNCH-volume` (closed by run today at `bf15146`).

### Out of reach for a card at all

The five `DEF-*-seek0-redecode` rows sit in `GorAVFFmpegAdapter` and `GorAVSeekComposition`, which the `1351be55` closure does not carry, and a card needs a `file:line` the desk has read. `ENGINE-E1-fallback` and `ENGINE-E1-heat` are measurement programmes. `CONF-global-embeddedfonts`, `PROP-user-data-gor-test-vr-sub-dial` and `CONF-global-blend-subtitles` keep their earlier rulings.

So the honest count: **five cut-ready rows behind one caller card, nine design orders, no row that can become a card tonight without 252**. The flow that does not need a lab return is this reading, and it is done.

## Correction 2026-12-11 06:30 (round 232): the LEDGER's `none` is not a to-do list

Round 231 wrote that five rows were cut-ready the moment 1ns-252 returns. That was wrong, and the file is corrected here rather than left standing.

**Four of the five already have a returned card.** `PROP-sub-start` and `PROP-sub-end` are 1ns-236 (`ALL_CHECKS_PASS n=5`, exit 0, product `20add07a`), `PROP-sub-pos` is 1ns-234 (n=7), `CONF-global-sub-file-paths` is 1ns-237 (n=10), `PROP-sub` is 1ns-209. The fifth, `CONF-global-subs-with-matching-audio`, has no seam in the closure at all. Those five rows stand at `none` in the LEDGER because **goreda has not integrated them**, which is a fact about the owner's tree and not about the desk's queue. The same error put three returned rows in round 231's "nine design orders": letter spacing is 1ns-232, font is 1ns-213, fonts dir is 1ns-212.

**The check that was missing:** a row at `none` is read against `REACH.md` before it is called cuttable. Round 231 read the LEDGER and the closure and skipped REACH, which is exactly the check the desk's own rule 9 names.

**The audit, run this round.** The 44 M1 rows at `none` in `snapshots/LATEST/gorav/docs/LEDGER.tsv`, each matched by row id against the first column of `REACH.md`, counting a row as returned when its REACH row says `yes` in the Mirrored column:

- **25 have at least one returned card.** 239 (mute, ao-mute), 240 (audio, and it carries `CONF-global-slang`), 210 and 250 (secondary-sid), 209 (sub), 211, B09 and 236 (sub-end, sub-start), B06 and 234 (sub-pos), B07 and 235 (sub-scale), 225 (ass-override), 238 (sub-auto), 215 and 229 (border-color), B02 (border-size), 214 and 228 (sub-color), 237 (file-paths), 213 (font), B01 and 224 (font-size), 212 (fonts-dir), B03 (line-spacing), B05 and 233 (margin-x, margin-y), B04 and 232 (sub-spacing), B08 (sub-visibility), 216 and 251 (volume).
- **19 have no card at all**, classified below on evidence read this round.

### The 19 rows with no card

| Row | Verdict | Evidence |
| --- | --- | --- |
| `LAUNCH-pause` | **withdrawn, already implemented at main** - see the round-233 correction below | `PlaybackCore.swift:650-653` carries typed, idempotent pause state (`isPaused`, `pauseCount`, `pausedWallSecondsTotal`, `pause()` at `:658`), and the launch `--pause=` value has no typed reading. Same shape as 1ns-B08 `LaunchVisibility` (`SubtitleController.swift:83-108`) and 1ns-251 `LAUNCH-volume`, both returned and closed. Next cut is 1ns-259. |
| `LAUNCH-sub-scale` | **cuttable**, same shape | `SubtitleTypography.renderedFontSize(scale:)` at `:30` and `mpvDefaultFontSize` at `:53` are the arithmetic; what is missing is the launch value as a typed reading with a refusal for a non-positive or non-finite scale. |
| `CONF-global-sub-blur` | design order | no subtitle style field. `grep -rniE 'blur' --include=*.swift` hits 26 lines, all in `LookParameters.swift` and `PhotonSharpShaderGenerator.swift` (the render pipeline), none in `Sources/GorAVSubtitles`. |
| `CONF-global-sub-gauss` | design order | `grep -rniE 'gauss' --include=*.swift` returns one line, Gaussian elimination in `GamutMap2020to709.swift:30`. |
| `CONF-global-sub-gray` | design order | `grep -rniE 'gray\|grayscale' --include=*.swift` returns 0. |
| `CONF-global-sub-shadow-color` | design order | `grep -rniE 'shadow' --include=*.swift` hits 11 lines, all HUD or look parameters; `SubtitlePlan.swift:459` says in so many words that outline and shadow are not parsed. |
| `CONF-global-sub-shadow-offset` | design order | same grep, same 11 lines. |
| `CONF-global-sub-fix-timing` | design order | `grep -rniE 'fixTiming\|fix-timing' --include=*.swift` returns 0. |
| `CONF-global-blend-subtitles` | no seam in the closure | `grep -rniE 'blendSubtitles\|blend-subtitles' --include=*.swift` returns 0. An mpv.conf option with no module to read it; the seam would be the shell, and the desk holds no gor tree. |
| `CONF-global-embeddedfonts` | no seam in the closure | `grep -rniE 'embeddedFonts\|embeddedfonts' --include=*.swift` returns 0, same reason. |
| `CONF-global-subs-with-matching-audio` | no seam in the closure | `grep -rniE 'matchingAudio\|withMatchingAudio' --include=*.swift` returns 0, same reason. |
| `PROP-user-data-gor-test-vr-sub-dial` | no seam in the closure | `grep -rniE 'userData\|user-data' --include=*.swift` returns 0. A test hook, not a product reading. |
| `DEF-aac-seek0-redecode`, `DEF-mp3-seek0-redecode`, `DEF-opus-seek0-redecode`, `DEF-ac3-seek0-redecode`, `DEF-eac3-seek0-redecode` | out of the closure | the rows live in `GorAVFFmpegAdapter` and `GorAVSeekComposition`, which the 146-file closure does not carry. Unchanged from round 231. |
| `ENGINE-E1-fallback`, `ENGINE-E1-heat` | not cards | measurement programmes against a running product, not a module edit. |

### What this does to the ten-row premise

The file was written to hold ten ranked cut-ready cards. **The LEDGER cannot supply ten.** Two rows are genuinely cuttable, six are design orders that need a field invented before a card can order it, and eleven are outside the closure or outside the card shape. A ten-row list here would be six rows of manufacture, so this file carries the two and the reasons for the rest instead. Refill now depends on new rows from the lab or ops, or on the eight held M2 cards moving.

## Correction 2026-12-11 06:30 (round 233): `LAUNCH-pause` is not a card, and the greps behind the table were broken

Two corrections to the round-232 audit above. Both are the desk's own, and both are named here rather than edited away.

**1. `LAUNCH-pause` is already implemented at main.** The row was called cuttable on the strength of `PlaybackCore.swift:650-653` and the belief that no typed reading of the launch value existed. It does: `Sources/GorAVPlaybackCore/ChromeStateModel.swift:354-391` carries `LaunchPauseRefusal` (`:354`), `LaunchPauseState` (`:368`) and `launchPause(configured:)` (`:380`), which reads `--pause=`, refuses an empty value, refuses an unrecognised one carrying the raw string, and defaults the absent flag to "starts playing". That is the card, already written. The row is **dropped on the evidence** under rule 9, not cut, and the eight M2 cards are not affected.

**2. Every `grep -rniE "a\|b"` in the table above was searching for a literal pipe.** Under `-E`, alternation is `|`; `\|` matches the pipe character. So the zeros recorded for `blend-subtitles`, `embeddedfonts`, `subs-with-matching-audio`, `user-data`, `sub-scale`, `gray`, `fix-timing` and `letter-spacing` were the command's zeros, not the closure's. Re-run with real alternation:

| Pattern | Result | Verdict |
| --- | --- | --- |
| `blendSubtitles\|blend-subtitles\|BlendSubtitles` | 0 | no seam, stands |
| `embeddedFonts\|embeddedfonts\|embedded_fonts` | 0 | no seam, stands |
| `matchingAudio\|withMatchingAudio\|MatchingAudio` | 0 | no seam, stands |
| `userData\|user-data\|user_data` | 2, both comments in `HUDStateModel.swift:6` and `:60` | no seam, stands |
| `fixTiming\|fix-timing\|FixTiming` | 0 | design order, stands |
| `gray\|grayscale\|grey\|Gray` | 9, all `LabCropEngine` pixel cases and `ColorMathTests` | design order, stands |
| `launchSubScale\|LaunchSubScale` | 0 | cuttable, and cut below |
| `subScale\|sub-scale\|SubScale` | 2, both comments (`SubtitleTypography.swift:4`, `MPVDefaultKeymap.swift:10`) | cuttable, and cut below |

Six verdicts stand, one did not, and the one that did not is the row the desk was about to spend a lab's hours on. Rule 32 is written into `DESK-RULES.md` for it.

**Where the 19 stand after both corrections:** 1 cut this round (1ns-259 `LAUNCH-sub-scale`), 1 dropped as already implemented (`LAUNCH-pause`), 6 design orders, 4 with no seam the desk holds, 5 in modules outside the closure, 2 measurement programmes. **The cut-ready count behind 1ns-252 is zero**, as round 232 established, and it stays zero until the lab returns a row that needs a card or ops supplies one from outside this closure.

## Refill 2026-12-11 11:41 (round 260): six rows from the observation surface, and the shortfall stated

**Block D measured for both queues this round.** 1ns stood at **zero** cut-ready rows behind the five held M2 cards; in2 stands at **ten** (`in2-191` to `in2-200`, read from the wider export at 01:05, packets not yet cut). So in2 is full and 1ns is short. This section adds what 1ns can honestly carry and names what it cannot.

**Source and family.** `Sources/GorAVPlaybackCore/ObservationSurface.swift` is the product's own observe_property surface: `ObservationProperty` at `:24` carries exactly twenty properties, from `time-pos` `:25` to `sid` `:44`, with `ObservationChange` at `:47` and `observe(_:)` at `:139`. The LEDGER names more mpv properties than that surface carries, and each missing one is a typed reading the product cannot report today. These rows come from that gap, not from invention: every one names the LEDGER row, the anchor line that is missing it, and the grep that shows the symbol absent from the whole export.

Absence checks, run over the 125-file export at `packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/`:

```
$ grep -rn --include="*.swift" -E "speed|Speed" .                                  -> 0 hits
$ grep -rn --include="*.swift" -E "window-scale|windowScale" .                      -> 0 hits
$ grep -rn --include="*.swift" -E "secondary-sid|secondarySid" .                    -> 0 hits
$ grep -rn --include="*.swift" -E "volume-max|volumeMax" .                          -> 0 hits
$ grep -rn --include="*.swift" -E "seeking\"|\"seeking" .                           -> 0 hits as a property (only SeekLandingStateMachine.swift:704 text)
$ grep -rn --include="*.swift" "videoParams" .                                      -> ObservationSurface.swift:32 only
```

| Rank | Row | M1 row | What | Anchor read at cut |
| --- | --- | --- | --- | --- |
| 1 | 1ns-B11 `PROP-speed` | `PROP-speed` (none) | the playback rate as a typed reading on the surface: a rate of zero or below is refused carrying the value, an absent rate is `.none` and never `0.0`, and the change notification carries old and new | `ObservationSurface.swift:24-45` (no `speed` case) and the `speed` grep above |
| 2 | 1ns-B12 `PROP-seeking` | `PROP-seeking` (none) | the seeking flag as a typed state, distinct from `PlayerControlPlane`'s internal phase, reporting the state the seek returns to | `PlayerControlPlane.swift:38` (the state a seek began from) and `:55` (`.beginSeek` transitions), with no observed property anywhere |
| 3 | 1ns-B13 `PROP-volume-max` | `PROP-volume-max` (none) | the maximum volume as a typed reading beside `volume` `:42`: a max of zero or below is refused carrying the value, and a volume above the max is reported as clamped rather than silently accepted | `ObservationSurface.swift:42` (volume present, max absent) and the `volume-max` grep |
| 4 | 1ns-B14 `PROP-current-window-scale` | `PROP-current-window-scale` (none) | the window scale as a typed reading: a non-positive or non-finite scale refused, the fitted frame carried beside it | `WindowModePlan.swift:10-42` (`WindowFrame`, `WindowMode`, refusals; no scale) and the `window-scale` grep |
| 5 | 1ns-B15 `PROP-secondary-sid` | `PROP-secondary-sid` (none) | the secondary subtitle track id as a typed reading distinct from `sid` `:44`, with mpv's `no` refused as a typed case rather than read as a track | `ObservationSurface.swift:44` (sid present, secondary absent) and the `secondary-sid` grep |
| 6 | 1ns-B16 `PROP-chapter` | `PROP-chapter` (none) | the current chapter index as a typed reading over `ChapterNavigation`'s own table, with an index outside the table refused rather than clamped | `ChapterNavigation.swift:17` (navigation and its refusals, no observed index) |

**What is still missing, and why it is not padded.** Six rows, not ten. The four remaining places were re-read this round and none can carry a card: `CONF-global-sub-blur`, `-gauss`, `-gray`, `-shadow-color`, `-shadow-offset`, `-fix-timing` are design orders that need a field invented before a card can order it; `blend-subtitles`, `embeddedfonts`, `subs-with-matching-audio`, `user-data/gor-test-vr-sub-dial` have no seam in the closure; the five `DEF-*-seek0-redecode` rows live in `GorAVFFmpegAdapter` and `GorAVSeekComposition`, which the export does not carry; `ENGINE-E1-fallback` and `ENGINE-E1-heat` are measurement programmes, not module edits. `PROP-mute` and `PROP-ao-mute` were the two most promising rows tonight and both are **already implemented**: `EmbeddedVolumeState.swift:9` names them in its own header and `:179` carries `PROP-ao-mute` as a typed unavailable, so cutting them would have spent a lab's hours on a card the product already answers - the same shape as `LAUNCH-pause` in round 233.

**Count after this refill: 1ns 6 cut-ready (B11-B16), in2 10 (191-200).** The gap is four rows on the 1ns side, and the honest way to close it is a wider export or a lab return that needs a card, not four manufactured rows.

## Refill 2026-12-11 11:48 (round 261): four rows from the architect's field table, and the queue is at ten

**The design-order gap is closed from outside the desk.** `goreda/gorav` branch `lane/gorav/obs-missing-fields` carries `docs/OBS-MISSING-FIELDS-2026-12-11.tsv` (4,994 bytes, sha256 `fbf8cd04e3eba4f55452687258d638a69964dfdf7ee41e05bc19e8b9db884d93`, **12 data rows, 8 columns**) and its `.md` companion (5,734 bytes, sha256 `512899af`, 97 lines). The desk's own "design order" rows carry no id in either repository - `grep` for them returns 0 - so the join is by **`surface_case`**, the column that names the `ObservationProperty` enum case, one row per case.

**The sha check, and the one byte it cost.** The first read of that table hashed to `4b45e6b9` at 4,995 bytes; the file is `fbf8cd04` at 4,994. The extra byte was a trailing newline added by the reading path, not a difference in the file - rule 36's own signature, one byte across one file. Measured on the bytes as served, the hash matches the architect's value exactly.

**Four rows added, ranks 7 to 10.** All four are among the six the architect marks cuttable on Linux; the two left over are recorded below as the next pull rather than padding this list.

| Rank | Card | field_id / surface_case | What | Anchor and returns (from the table) |
| --- | --- | --- | --- | --- |
| 7 | 1ns-B17 `PROP-container-fps` | OBS-F06 / `containerFps` | the container frame rate as a **typed unavailable**: `.none` for every source until the demuxer stream rate is carried, never a fabricated or zero rate, with the reason named in the case | `ObservationSurface.swift:36`; table column `returns`: "typed unavailable (.none) for every source until the demuxer stream frame rate is carried" |
| 8 | 1ns-B18 `PROP-estimated-vf-fps` | OBS-F07 / `estimatedVfFps` | the same shape on the second rate: `.none`, typed, with the absent-source reason named rather than a placeholder number | `ObservationSurface.swift:37`; table: "typed unavailable (.none)" |
| 9 | 1ns-B19 `PROP-decoder-frame-drop-count` | OBS-F09 / `decoderFrameDropCount` | the decoder drop counter as a typed unavailable while the pump-side counters are the only source, with those counters named in the case so a reader knows where the number would come from | `ObservationSurface.swift:38`; table: "typed unavailable (.none), with the pump-side counters named as the reason" |
| 10 | 1ns-B20 `seek-preroll-skipped` | OBS-P01 / product-native | the product's own seek-preroll counter as a typed reading: a value while a decoder exists, `.none` while none does - honest absence, never a zero that reads as "no preroll was skipped" | table row OBS-P01, `returns`: "value while a decoder exists; .none while none does, honest absence not a zero" |

**Reserve, ranks 11 and 12, pulled next round rather than added now:** OBS-P02 `audio-ring-drops` (value once the ring exists for the current generation, `.none` before it) and OBS-P03 `registry-retained` (a `stringDict` at any time the registry exists, the registry being process-wide).

**Two rules from the table that any card cut from it carries verbatim**, because they are the difference between an honest `.none` and a fabricated number:

- **F03/F04 (`dwidth`/`dheight`):** with `pixelAspect` nil the reading returns `.none`. Substituting the coded width would report a display size the product does not carry.
- **F05 (`video-params`):** the dict carries exactly the keys the product carries. A key the product does not carry is **absent from the dict**, not present as an empty string.

The other six rows in the table - F01 to F05 and F08 - return real values but their sources sit behind decoder and presenter counters and need a Mac compile to prove. They are cards, not backlog rows the desk can cut on Linux, and the evidence for them is on the Mac.

**Count after this refill: 1ns 10 cut-ready (B11-B20), in2 10 (191-200). Block D is met on both queues.**

## The hold's scope, one line (round 261)

**The hold covers the M2 cards and nothing else** - the five still-open ones, 1ns-254, 255, 256, 257 and 258 - because the owner's 02:50 widening was the desk's authority to *cut* M2 rows, not an authentication of the lab's *execution* scope for them; M1 rows are the lab's ordinary scope, so M1 cards are cuttable and issuable now, and that is why the ten rows above go out as M1 cards while the M2 five wait.

## State 2026-12-11 13:49 (round 276): B15 is cut, five cut-ready rows remain

Rank 5, `1ns-B15 PROP-secondary-sid`, is cut as **1ns-264** at `packets/dia-20261211-1348/1ns-264/TASK.md` (M1, `n=12`), with the anchor read at cut: `ObservationSurface.swift:44` is `case sid = "sid"`, the surface's twentieth and last case, and `secondary-sid` is absent from the 119-file export at 0 hits. The card adds one enum line and one new file; no exhaustive switch over `ObservationProperty` exists in the export, so no arm is owed.

**Cut-ready after this cut: five (B16 `PROP-chapter`, B17 `PROP-container-fps`, B18 `PROP-estimated-vf-fps`, B19 `PROP-decoder-frame-drop-count`, B20 `seek-preroll-skipped`).** The list is below the ten the block asks for, and this section says so instead of padding it. The next pull is the two reserves already named in the round-261 refill - OBS-P02 `audio-ring-drops` and OBS-P03 `registry-retained` - and each needs its anchor line read before it becomes a row here, so they are pulled with their anchors, not with a description. Three rows stay owed beyond them, and the honest source for those is the architect's field table's remaining cuttable-on-Linux rows or a wider export, not four invented rows.

## Refill 2026-12-11 13:51 (round 277): the two reserves are rows, with their anchors read

**The architect's table re-read, and the same one-byte signature.** `goreda/gorav` `lane/gorav/obs-missing-fields`, `docs/OBS-MISSING-FIELDS-2026-12-11.tsv`: **4,994 bytes, sha256 `fbf8cd04e3eba4f55452687258d638a69964dfdf7ee41e05bc19e8b9db884d93`** - identical to round 261's value, and the read again arrived as 4,995 bytes / `4b45e6b9` until the trailing newline the reading path adds was removed. Two reads, two rounds, the same extra byte: rule 36's signature, measured twice now.

**The table's line numbers have drifted against the export the desk holds, and the desk pins the line it read.** `LifetimeRegistry.debugCounts()` is at `:333` in the export, not the table's `:325`; `state` is at `:344-350`, exactly as the table says; `SPSC.swift` matches at `:306` `snapshotReceipt(generation:)` and the receipt block is `:142-155`, where the table's `:142-156` runs one line long. A card cut from this table carries the line read at cut, never the line the table quotes.

| Rank | Card | M1 row | What | Anchor read at cut |
| --- | --- | --- | --- | --- |
| 11 | 1ns-B21 `audio-ring-drops` | OBS-P02 (none, product-native) | the audio ring's refused frames as a typed reading: `.unavailable` when no receipt exists for the current generation, and the four counts otherwise - `droppedFrames`, `droppedBytes`, `partialTailDrops`, `underrunFrames` - with the partial-tail count never read as frames and a receipt claiming more dropped frames than dropped bytes refused as inconsistent | `SPSC.swift:142-155` (`PCMRingReceipt`, 13 fields, `droppedFrames` `:149`, `droppedBytes` `:146`, `partialTailDrops` `:147`, `underrunFrames` `:151`), producer `:306` `snapshotReceipt(generation:)`, frame width `:163` `bytesPerFrame = 4`, seam `Lane0Contract.swift:97` `stoppedReceipt: PCMRingReceipt?` |
| 12 | 1ns-B22 `registry-retained` | OBS-P03 (none, product-native) | the lifetime registry's five counts as a typed reading - `active`, `pending`, `faults`, `tombstones`, `retainedObjects` - never `.unavailable`, because the registry is process-wide and always exists; the reading is a witness for the release path, not a diagnostic dump | `LifetimeRegistry.swift:344-350` `state` (the five counts, read straight off the packed word and the retained set), `:333` `debugCounts()` (the four-count variant, same numbers), `:39` `RegistryLiability` |

**Count after this refill: 1ns 7 cut-ready (B16-B22), in2 10 (191-200).** Three rows short of ten, and the gap stays named: the table's remaining cuttable-on-Linux rows were already pulled in round 261, so the next honest source is a wider export or a lab return that needs a card. B21 and B22 are diagnostic readings and are Linux-testable, which is why they are rows at all; nothing here is record work or a check of a check.

## Correction 2026-12-11 13:58 (round 281): the table's lines for B17-B19 are off, and the desk pins the ones it read

The architect table's `ObservationSurface.swift` anchors for the three typed-unavailable rows drift by one and by two lines against the export the desk holds. Measured this round on `packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/`:

| Row | Table says | Export says | Line at that address |
| --- | --- | --- | --- |
| B17 `PROP-container-fps` | `:36` | **`:37`** | `case containerFps = "container-fps"` (`:36` is `case dheight = "dheight"`) |
| B18 `PROP-estimated-vf-fps` | `:37` | **`:38`** | `case estimatedVfFps = "estimated-vf-fps"` |
| B19 `PROP-decoder-frame-drop-count` | `:38` | **`:40`** | `case decoderFrameDropCount = "decoder-frame-drop-count"` (`:39` is `frameDropCount`) |

A card cut from this list carries the line read at cut, never the line the table quotes. **B17 is cut as 1ns-266** at `packets/dia-20261211-1357/1ns-266/TASK.md` (M1, `n=13`), and its packet's `SYMBOL-ABSENCE.txt` records the drift and the corrected line.

**Also recorded, because it limits what the desk can claim:** the table's absence line for these rows rests on `FFmpegSoftwareDecoder.swift` (3115 lines) and `MediaInventory.swift` (245), and **neither file is in the 119-file export**. That the demuxer stream rate is not carried is therefore inherited from the architect table; the desk's own check is narrower and says so - no reader for the property exists in the export.

**Cut-ready after this cut: five (B18-B22).**

## State 2026-12-11 14:21 (round 285): B18 and B19 are cut as one card, and the count's zero is pinned as a value

Ranks 8 and 9 (`1ns-B18` `PROP-estimated-vf-fps`, `1ns-B19` `PROP-decoder-frame-drop-count`) are cut as **one card, 1ns-267** at `packets/dia-20261211-1421/1ns-267/TASK.md` (M1, `n=15`). The merge is the C rule applied to rows that land in one reader: both are typed-unavailable surface rows with no source behind them, both read off an `ObservationValue`, and both extend the file 1ns-266 already wrote. Cutting them as two more copy-of-266 cards would have been padding.

**The rule the card pins, and it is the reason the merge is honest rather than convenient:** a rate of zero is refused and a count of zero is a value. A zero drop count is what a healthy decoder reports; a zero rate describes no frames. Treating them alike would report a healthy decoder as an error or a stalled source as measured.

The card also carries the anti-drift assertion (S15: both rate readers agree on ten shapes) and the base rule from rule 39 stated in the form that matters here - **no name that already exists at the base may appear in the base red**, so `ContainerFpsReading`/`ContainerFpsRefusal` appearing missing means the base was built wrong.

**Cut-ready after this cut: three (B20, B21, B22).**

## State 2026-12-11 14:48 (round 287): B21 is cut, B20 is held for a decision, and the reason is written down

Rank 11 (`1ns-B21 audio-ring-drops`, OBS-P02) is cut as **1ns-268** at `packets/dia-20261211-1448/1ns-268/TASK.md` (M1, `n=12`), with its anchors read in the export: `PCMRingReceipt` `SPSC.swift:142` (thirteen public fields, the `droppedBytes`/`partialTailDrops` comments at `:146-147` being the rules), `snapshotReceipt(generation:)` `:306`, `bytesPerFrame = 4` `:163`, and the absence seam `Lane0Contract.swift:97 stoppedReceipt: PCMRingReceipt?`.

**The cut found a real gap and the card carries it:** `PCMRingReceipt` has thirteen public stored properties and **no public initialiser** - the memberwise init is internal - so no test in a separate module can build a receipt. The card adds the additive public init, with no behaviour change, because without it the card's own tests could not exist.

**B20 `seek-preroll-skipped` is held, and this is the decision it waits on:** `ObservationProperty` is documented at `ObservationSurface.swift:21-23` as carrying "raw values equal to the mpv property names gor's scripts already observe", and `seek-preroll-skipped` is **product-native** - the architect table says so itself. Adding it would put a name in that enum that mpv does not have, which changes the enum's stated contract for every reader of it. That is a module-level decision, not a row to cut quietly, so the desk holds the row and states the question rather than inventing an answer: **may `ObservationProperty` carry product-native names, or does a product-native reading live outside that enum?** The row also needs `GorAVEmbeddedSession.swift`, which is not in the 119-file export (`seekPrerollSkipped` is `Int?` at `:221` in the dia-20261210-1150 copy the desk holds, one line off the table's `:222`).

**Cut-ready after this cut: two (B20 held for the decision, B22 `registry-retained` ready).**

## State 2026-12-11 14:50 (round 288): B22 is cut, and B20's decision has come back

**The B20 decision, from the architect through main:** `ObservationProperty` **stays mpv-only.** Its contract at `ObservationSurface.swift:21-23` tells every reader that the raw values are mpv property names, so a product-native name in that enum silently changes what the enum promises to all of its readers. **A product-native reading does not go in there; it gets its own typed surface outside the enum.** So `seek-preroll-skipped` is re-cut as a product-native reading on its own path - and it is **held until the export carries `GorAVEmbeddedSession.swift`**, which the architect has asked the push seat to add to the next export set. The row is not lost, it is waiting on a file, and the desk will not cut it against a session file it does not hold.

Rank 12 (`1ns-B22 registry-retained`, OBS-P03) is cut as **1ns-269** at `packets/dia-20261211-1450/1ns-269/TASK.md` (M1, `n=12`), anchors read: `state` `LifetimeRegistry.swift:344-350`, `debugCounts()` `:333` (the table's `:325` is the drift recorded since round 277), and `init(testSeedNextID:)` `:144` - which is why this card needs no visibility change, unlike 268.

**The rule it pins is the first of its kind on this surface: no absence case.** The registry is process-wide and always exists, so the reading has no `.unavailable` and a fresh process is `.success` with five zeros. An `.unavailable` here would be a branch no caller can take, and would cost the reading its ability to say "the registry exists and everything is zero".

**Cut-ready after this cut: one (B20, held on a file).**

## State 2026-12-11 14:52 (round 289): B20 is cut against the ruling, and the anchor path was wrong in the message that carried it

`1ns-B20 seek-preroll-skipped` is cut as **1ns-270** at `packets/dia-20261211-1452/1ns-270/TASK.md` (M1, `n=12`), implementing the architect's ruling literally: **`ObservationProperty` stays mpv-only**, and the product-native reading lives on its own surface (`ProductSurfaceProperty`, one case so far). The card's two real assertions are S8 (the two namespaces are disjoint) and S9 (the mpv surface stays at twenty cases) - they are what stops a later card from quietly putting a product name into the mpv enum.

**A one-minute race on the anchor path, recorded rather than smoothed over.** At 14:51 the session file was not yet in the `0040` export - that export carried only `GorAVPlaybackCore` and `GorAVMetalPresenter` - and at 14:52 it was: it landed at `1d2a6579`, 2,789 lines, sha256 `813693cc...`, **byte-identical to the three `dia-20261210-1150` copies the desk had already read**. So the architect's figure and the desk's read agree, and the card pins `seekPrerollSkipped: Int?` at `:221` in both copies, one line off the table's `:222`. The session file is not part of the card's build: it is `GorAVEmbeddedShell`, outside the `GorAVPlaybackCore` closure, so it is referenced by path and sha rather than carried.

**Cut-ready after this cut: none.** All ten 1ns backlog rows are now consumed or dropped, and the honest next source is the wider export, not a row invented to keep the count.

## Refill 2026-12-11 15:11 (round 290): ten ranked rows, every one a reader the surface does not have

**The queue is refilled to ten in the same round it was reported empty, and the rows are real: each one is an `ObservationProperty` case that exists at `ObservationSurface.swift:25-44` and that nothing reads.** The family is the one 1ns-266, 267, 268, 269 and 270 each took one member of; the export carries twenty cases and the readers cover five of them, so the gap is fifteen and this list takes ten.

| Rank | Card | Case and line | The one behaviour it pins | File |
| --- | --- | --- | --- | --- |
| 1 | 1ns-B23 `PROP-time-pos` | `timePos` `:25` | a negative or non-finite position is refused and a never-published one is `.unavailable`; a position of exactly zero is a **value** (the file is at its start), never an absence | `ObservationSurface.swift` |
| 2 | 1ns-B24 `PROP-duration` | `duration` `:26` | a duration of zero is a value (a zero-length stream), a negative or non-finite one is refused, and "not yet known" is `.unavailable` - the three are different answers | same |
| 3 | 1ns-B25 `PROP-pause` | `pause` `:27` | a bool is the only accepted shape and `false` is a value, not an absence; a string, int or dict is refused as the wrong shape rather than coerced | same |
| 4 | 1ns-B26 `PROP-eof-reached` | `eofReached` `:28` | the same bool rule on the end-of-file flag, with `false` distinguished from `.unavailable` so a reader cannot confuse "not at EOF" with "no answer" | same |
| 5 | 1ns-B27 `PROP-idle-active` | `idleActive` `:29` | the same bool rule on the idle flag, and the case is named for the state it reports, not for the player's lifecycle | same |
| 6 | 1ns-B28 `PROP-metadata` | `metadata` `:30` | a `stringDict` is carried key for key; **an absent key is absent, never an empty string**, and an empty dict is a value (no metadata), not an absence | same |
| 7 | 1ns-B29 `PROP-media-title` | `mediaTitle` `:31` | an empty title is a value and not `.unavailable`, because a file can carry an empty title and that is a fact about the file | same |
| 8 | 1ns-B30 `PROP-width` | `width` `:33` | a coded width of zero or below is refused rather than reported, and `.unavailable` means "no video stream yet", never "width unknown, assume zero" | same |
| 9 | 1ns-B31 `PROP-height` | `height` `:34` | the same rule on the coded height, kept as its own card so the two cannot be collapsed into one reader that reports one and guesses the other | same |
| 10 | 1ns-B32 `PROP-hwdec-current` | `hwdecCurrent` `:41` | mpv's `no` means hardware decoding is **off**, which is a fact and not an absence, and it must not be read as `.unavailable` or as a decoder name | same |

**Every row is the same 2-4 hour shape** the last five cards ran: one new file, one typed reading, one refusal set, a counting runner of ten to thirteen checks, base pristine `1351be55`, the gor call-site NOT_RUN on macOS. **No row needs a visibility change and no row needs a file outside the export** - the anchors are all in `ObservationSurface.swift`, which the desk holds at sha256 `0c7a3bec`.

**Count after this refill: 1ns 10 cut-ready (B23-B32), in2 9 cut-ready (192-200).** Block D is met on the 1ns queue again, and the next five rows beyond these ten are the surface's remaining unread cases (`videoParams`, `dwidth`, `dheight`, `frameDropCount`, `volume`), so the list can be refilled a second time without leaving the export.

## Verification 2026-12-11 18:33 (round 304): the ten rows still stand, checked rather than assumed

Before a later round cuts B23-B32, the desk re-read the rows' premise against the snapshot it holds (`snapshots/LATEST/gorav`, `ObservationSurface.swift` sha256 `206cbc0e...`): **no `ObservationProperty` case is read anywhere outside `ObservationSurface.swift` and its own test.** The only references in the whole snapshot are `observation-tests/main.swift:66-74`, which checks `allCases.count == 17` and four raw values. So none of `timePos`, `duration`, `pause`, `eofReached`, `idleActive`, `metadata`, `mediaTitle`, `width`, `height` or `hwdecCurrent` has a typed reading behind it, and **no row is dropped as already implemented**.

Two honest limits on that check:

- The snapshot the desk holds carries **17** cases (`206cbc0e`), while the 1ns cards pin the **20-case** surface `0c7a3bec`. The count difference is the three cases added by 264 (`secondarySid`) and 270 (`seekPrerollSkipped`, product-native), which do not touch these ten. The finding is a lead about the pinned base, not proof of it: the row is cut from the export the card names, and the absence is re-checked there at cut time.
- A zero is only evidence if the command finds something known present. Here it does: the same grep returns the four raw-value references in the surface's own test, so the search is reaching the file that carries them.

## Refill 2026-12-11 19:35 (round 307): B23 and B25 cut, B24 held, two rows written back

**B23 `time-pos` is cut as 1ns-271** and **B25 `pause` as 1ns-272** at `packets/dia-20261211-1735/`, each with its anchors read in the pinned closure the desk holds (`snapshots/main-bytes/gorav-1351be55-modules`, 143 `.swift` files): `PlayheadPosition.swift` `0376f99f` with `PlayheadTracker` `:22`, `generation` `:23`, `read` `:75`, and `PlaybackCore.swift` `bf5e709b` with `isPaused` `:651`, `pauseCount` `:652`, `pausedWallSecondsTotal` `:653`.

**B24 `duration` is held, not cut.** The only durations in the closure are a **frame** duration (`PlaybackCore.swift:77` `SourceFrame.durationSeconds`) and the HLS prepare duration (`HLSVODSource.swift:15`); neither is the media duration the surface case means. Cutting it now would pin a card against a carrier that does not exist, so it is held and named rather than filled.

**Two rows written back**, both anchored in the same closure:

| Rank | Card | What | Anchor read at cut |
| --- | --- | --- | --- |
| 11 | 1ns-273 | `eof-reached` becomes a typed reading of the pump's **end reason**, not a bare boolean: `endOfStream` reads true, `cancelled`, `sourceEnded` and `failed` read false **with the reason carried**, and `.none` before finalization is unavailable rather than false | `PlaybackCore.swift:221-226` (`PumpEndReason`, five cases), `:516` (`PumpStats.endReason`), surface case `ObservationSurface.swift:28` |
| 12 | 1ns-274 | the resume anchor becomes a typed product-native reading: `currentPaceAnchor`'s pair of media and wall seconds, refused unless both are finite, and never published as a position - the anchor is where a resume binds, not where the playhead is | `PlaybackCore.swift:24-29` (`MediaWallAnchor`), `:645-648` (`currentPaceAnchor`); no surface case exists, so it is product-native like 270 |

waiting on: the desk's packets for B26-B32 plus ranks 11 and 12, 2026-12-11 19:35. The family still has no carrier for `duration` (B24, held) and `metadata`/`media-title` are unchecked.

## Cut 2026-12-11 20:08 (round 311): rank 11 cut, and the row prefixes corrected

**Rank 11 `eof-reached` is cut as 1ns-273** at `packets/dia-20261211-1808/` (`n=12`), **with its implementation carried** per rule 40: `files/EndOfStreamReading.swift` `377f3af0...`. Anchors read in the pinned closure: `PumpEndReason` `PlaybackCore.swift:221-226`, `PumpStats.endReason` `:516`, surface case `ObservationSurface.swift:28`.

**Two row prefixes were wrong and are corrected**: ranks 11 and 12 were written as `in2-273` and `in2-274` in the round-307 refill. They are 1ns rows and now read `1ns-273` and `1ns-274`. Rank 11 is consumed by this cut; rank 12 (the pace anchor, product-native) is still cut-ready.

**Cut-ready after this cut: nine** - B27 `metadata`, B28 `media-title`, B29 `width`, B30 `height`, B31 `hwdec-current`, B32, plus rank 12 (pace anchor), and the two rows written back at round 307 counted in that set. One row is written back next round; B24 `duration` stays held on a carrier.

## Cut 2026-12-11 20:26 (round 312): rank 12 cut with its implementation, one row written back

**Rank 12 `pace anchor` is cut as 1ns-274** at `packets/dia-20261211-1826/` (`n=11`), implementation carried (`files/PaceAnchorReading.swift` `bbccecbbe157abe5ec02633ae93b0e748546de19bda66b74478543be5750e023`). Anchors: `MediaWallAnchor` `PlaybackCore.swift:24-29`, `currentPaceAnchor` `:645-648`, and **no surface case** - the closure's `ObservationProperty` has twenty cases and none is an anchor, so this is product-native on its own surface like 270.

**One row written back (rank 13):** the pump's **two refusal counters** as one typed report - `PumpStats.fencedShows` (`PlaybackCore.swift:492`, shows refused by the sink at the close fence) and `PumpStats.seekStalePulls` (`:495`, pulls fenced by the post-await and after-wait provenance checks), with `starveWaits` (`:504`) named as the third. The rule the row carries: **a fenced show is not a dropped frame and a stale pull is not a starve** - three counters, three names, one report, and none of them may be summed into a single "failures" number.

**Cut-ready after this cut: ten** - B27 `metadata`, B28 `media-title`, B29 `width`, B30 `height`, B31 `hwdec-current`, B32, rank 13 (refusal counters), and the rows counted from the round-307 refill. B24 `duration` stays held on a carrier that does not exist.

## Cut 2026-12-11 20:44 (round 313): ranks 8 and 9 merged and cut, one row written back

**B29 `width` and B30 `height` are cut as 1ns-275** at `packets/dia-20261211-1843/` (`n=11`), merged because they are one seam: `EffectiveVideoGeometry` (`HostTransform.swift:56-60`) holds `frameWidth` and `frameHeight` side by side with the drawable size, and the surface cases are `ObservationSurface.swift:33-34`. Implementation carried (`PresentedSizeReading.swift` `2452e736...`).

**The rule it pins:** the presented size is **not** the coded size and not the drawable size beside it; absent before the first presented frame is `.unavailable`; half a geometry is refused rather than half-published, and a non-positive member is refused because a zero-sized frame is a frame nobody drew.

**A card defect caught before sending, recorded because it is the class we keep hitting:** the first draft of `SIZE-tests.swift` built its fixture with `HostTransform()`, and `HostTransform` has a **failable** initialiser plus `static let identity` - so the test would not have compiled. It was caught by reading the type before the packet was sent, and the test now uses `.identity`.

**One row written back (rank 14):** `metadata` and `media-title` are **not** written back, because neither has a carrier in the closure; the row written back instead is the **presented rect** - `EffectiveVideoGeometry.rect` (`HostTransform.swift:59`) with `effectiveVideoRect` (`:67-68`) returning `nil` on a degenerate input. The rule it carries: **a degenerate geometry input is a named refusal, not `nil`** - the caller today cannot tell which of the four inputs was zero.

**Cut-ready after this cut: ten** - B27 `metadata`, B28 `media-title`, B31 `hwdec-current`, B32, rank 13 (refusal counters), rank 14 (presented rect), and the rest of the round-307 refill. B24 `duration` stays held, and `metadata`/`media-title` are flagged as having no carrier found.

## Cut 2026-12-11 21:02 (round 315): rank 14 cut with its implementation

**Rank 14 `presented rect` is cut as 1ns-276** at `packets/dia-20261211-1901/` (`n=11`), implementation carried (`PresentedRectReading.swift` `d835ade7...`). Anchors: `effectiveVideoRect` `HostTransform.swift:67-68` (the four-input guard returning `nil`), `effectiveVideoGeometry` `:77` propagating it.

**The rule it pins:** a degenerate geometry input is a **named refusal listing every bad input in declaration order**, not `nil` - `nil` says "no rect" and nothing else, and the caller debugging an empty frame needs to know which of four inputs was zero. The rect itself is not recomputed: a valid geometry delegates to `effectiveVideoRect`, so the reading cannot drift from the function the presenter uses.

**Two calling conventions pinned at cut because both cost a compile:** `HostTransform` has a failable initialiser plus `static let identity` (so `HostTransform()` does not exist), and `effectiveVideoRect`'s transform parameter is unlabelled. The first draft of the test got both wrong and was fixed before sending; both facts are in the packet's `SYMBOL-ABSENCE.txt`.

**One row written back (rank 15):** the **surface value's own shape** - `ObservationValue`'s six cases (`ObservationSurface.swift`) against the four readers this lane has now written, with the rule that **a reader may not invent a case the enum does not have and may not return `.string` where the product carries a number**. It is the join the lane keeps re-deriving per card.

**Cut-ready after this cut: ten** - B27 `metadata`, B28 `media-title`, B31 `hwdec-current`, B32, rank 13 (refusal counters), rank 15 (value shape), and the rest of the round-307 refill. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Cut 2026-12-11 21:15 (round 316): rank 15 cut with its implementation

**Rank 15 `surface value's own shape` is cut as 1ns-277** at `packets/dia-20261211-2113/` (`n=11`), implementation carried (`SurfaceValueReading.swift` `fa919111...`). Anchor: `ObservationValue` `ObservationSurface.swift:12` (`0c7a3bec`), exactly six cases, and `ObservationStore.read` `:103` returning `.none` for both "never published" and "published as none".

**The rule it pins:** a numeric property is read as a number and a value of the wrong shape is a **named refusal, never a coercion** - `.string("3.5")` is refused rather than parsed, because the product carries a number in that slot and a string there is a producer bug worth naming. `.none` is **unavailable, not zero**. The kind vocabulary is **closed**: six cases and a `switch` with no `default`, so a seventh case in the enum breaks the reader at compile time instead of becoming a silently unreadable value.

**One row written back (rank 16):** `ObservationStore.read` cannot distinguish **never published** from **published `.none`** - both come back as `.none`, and 277's own reader reports both as `unavailable`. The next row is a read that says which: `.absent` versus `.value(.none)`, with the rule that a caller who needs "the store never had this" must not have to guess it from a value that means "it has no value".

**Cut-ready after this cut: ten** - B27 `metadata`, B28 `media-title`, B31 `hwdec-current`, B32, rank 13 (refusal counters), rank 16 (store absence), and the rest of the round-307 refill. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Cut 2026-12-11 21:26 (round 318): rank 16 cut with its implementation

**Rank 16 `store absence` is cut as 1ns-278** at `packets/dia-20261211-2124/` (`n=11`), implementation carried (`TrackedObservationStore.swift` `d7ecdf87...`). Anchor: `ObservationStore.read` `ObservationSurface.swift:103` returning `values[property] ?? .none`, and the storage itself `:88` being `private`.

**The rule it pins:** absence is recorded **at publish time**, never inferred from a value - publishing `.none` is a publish, so the property is `.present(.none)` and never `.absent`; a dedup skip is still a publish for this purpose; and absence is not a value (`.absent != .present(.none)`). Because the store's storage is `private`, the distinction cannot be added from outside the type, so the card is a wrapper that records it where it exists.

**One row written back (rank 17):** 1ns-277's `readNumber` reports both cases as `unavailable`; with 278 the distinction exists, so the next row is **the numeric reading that uses it** - a refusal `.notPublished(property:)` separate from `.unavailable(property:)`, with the rule that a caller must never get the same refusal for "never published" and "published unavailable", and that the two readers must agree rather than each inventing its own vocabulary.

**Cut-ready after this cut: ten** - B27 `metadata`, B28 `media-title`, B31 `hwdec-current`, B32, rank 13 (refusal counters), rank 17 (numeric reading uses absence), and the rest of the round-307 refill. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Cut 2026-12-11 21:41 (round 319): row B32 cut with its implementation

**B32 `PROP-hwdec-current` is cut as 1ns-279** at `packets/dia-20261211-2140/` (`n=11`), implementation carried (`HardwareDecodeReading.swift` `77233afd...`). Anchor: `ObservationProperty.hwdecCurrent` `ObservationSurface.swift:41` (`0c7a3bec`), and the whole closure's only `hwdec` reference is that declaration, so the row was not already implemented.

**The rule it pins:** **`no` is off, and off is a fact** - a successful reading, never a refusal and never an absence. "No value yet" is `.unavailable`, a different answer to a different question. The off token is exactly `no`, lower case, so any other non-empty string is a decoder name including `No`; an **empty string is neither** and is a named refusal. The reading carries **no shape vocabulary of its own** - it needs one thing from a value, whether it is a string, so its refusal says that and nothing more.

**One row written back (rank 17):** `volume` (`ObservationSurface.swift:42`) - a volume of **zero is a value** (silence chosen), not an absence, and a volume outside mpv's 0 to 100 is **refused rather than clamped**, because a clamp hides a producer that is computing the wrong scale.

**Cut-ready after this cut: ten** - B27 `idle-active`, B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), and the rest of the round-307 refill. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Cut 2026-12-11 21:59 (round 320): row B27 cut with its implementation

**B27 `PROP-idle-active` is cut as 1ns-280** at `packets/dia-20261211-2158/` (`n=11`), implementation carried (`IdleReading.swift` `1e8ee787...`). Anchor: `ObservationProperty.idleActive` `ObservationSurface.swift:29` (`0c7a3bec`); inside the closure the only `idleActive` reference is the declaration and no typed reader exists there.

**The rule it pins:** **the case is named for the state the flag reports.** `true` is `.idle`, `false` is `.loaded` - a value, not an absence - and an unpublished flag is `.unavailable`: three different answers, and the middle one must not be folded into either neighbour. It is **not** the claim "playing", because a paused file is loaded and not playing; a case named `playing` would assert something the flag never said. An int, a string or a double in that slot is refused rather than read as truthy.

**Row written back (rank 18):** `width` (`ObservationSurface.swift:33`) - a coded width of **zero or below is refused rather than reported**, and `.unavailable` means "no video stream yet", never "width unknown, assume zero"; the card states why it is not merged with `height` (`:34`) rather than cutting them as one reader that reports one and guesses the other.

**Cut-ready after this cut: ten** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 18 (width, once B30 is cut), and the rest of the round-307 refill. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Cut 2026-12-11 22:10 (round 321): the first call-site card, and the finding behind it

**The finding, measured:** the six readers cut tonight (275 to 280) have **no call site anywhere in the closure**. `effectiveVideoRect`/`effectiveVideoGeometry` return zero hits outside their own file, and `hwdec`/`idleActive` appear only as declarations. Six green cards, zero product change: a reader that nothing calls is a file, not a fix.

**So 1ns-281 is cut as a call site, not a reader** (`packets/dia-20261211-2209/`, `n=11`). It modifies the product file `Sources/GorAVPlaybackCore/HUDStateModel.swift` (base `56cab7c3...`): the peak cell at **:165** stops fabricating a zero for an unmeasured peak, and the HUD's HDR line at **:449** prints `peak: n/a nit` instead of `peak: 0 nit`. The model already carries the right cell (`.optNum`, used at :197 for `hint_value`), so nothing new is invented. Acceptance is the call site: `call site: HUDStateModel.swift:165 (producer) and :449 (consumer)`, not `NOT_RUN (macOS)`.

**LEDGER wording changed from this round:** `NOT_RUN (macOS)` becomes **`no call site yet (reader not in product tree)`** for a reader with no caller, and a card that changes a product line carries `call site: <file>:<line> (producer) and :<line> (consumer)`. "Did not run" and "does not exist" are not the same sentence.

**Row written back (rank 19):** the rest of the photon section - every field in `applyPhoton` still passes `fallback: 0` and the display reads them through `n(...)` with a default of zero, so the whole panel reports measured zeros for unmeasured fields. One card, one field family, same pattern as 281.

**Cut-ready after this cut: ten** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 19 (the photon panel), and the rest. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Close 2026-12-11 22:17 (round 321b): 1ns-281 is RUN-PROVEN as a call site

`1ns-281` closed green with `call site: HUDStateModel.swift:165 (producer) and :454/:459 (consumer)`: the HUD's photon peak now renders `n/a` when nothing measured it instead of `0 nit`. Ops compiled the patched product file before the round was cut (module rc 0, test compile rc 0, `ALL_CHECKS_PASS n=11`).

**This is the shape the next cards take.** Rank 19 (the rest of the photon panel) is the top candidate because it is the same file, the same pattern and the same call site family; the rows that add a reader with no caller stay on the list but are not cut until a caller exists.

## Cut 2026-12-11 22:38 (round 323): rank 19 cut, compile-checked before the cut

**1ns-282 is cut** at `packets/dia-20261211-2233/` (`n=11`), the same call-site family as 281: ten cells in `applyPhoton` stop fabricating zeros and the HDR zone stops being guessed from missing numbers. Base is gorav `1351be55` **with 1ns-281 applied** (`3cf3fec2…`), because 282 sits on top of it.

**Ops compiled it green before the cut** - `GorAVCore` rc 0, `GorAVNativeProbeKit` rc 0, `GorAVPlaybackCore` rc 0, test compile rc 0, `ALL_CHECKS_PASS n=11`, patched `d3328a0d…` confirmed. That check earned its place twice tonight: it caught an optional that was not unwrapped in 321, and the desk caught a doubled backslash in a format string here before it ever shipped.

**The rule it pins:** a number the model does not have is not zero, and a zone guessed from a missing number is not a zone - absent renders `n/a`, the zone is `unknown` unless the value and both thresholds are there, and a measured zero still renders `0.00`.

**Row written back (rank 20):** the same pattern in the **grain** section (`applyGrain`), where `size_base`, `amount`, `fps`, `hue` and `source_h` still pass `fallback: 0` and the grain line prints `base size: 0.00` for a panel that measured nothing.

**Cut-ready after this cut: ten** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 20 (grain panel), and the rest. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Cut 2026-12-11 22:54 (round 324): rank 20 cut, compile-checked before the cut

**1ns-283 is cut** at `packets/dia-20261211-2252/` (`n=11`), the third card in the call-site family: eight `applyGrain` cells stop fabricating zeros and the grain size line stops printing `base size: manual (0.00)` for a panel that measured nothing. Base = gorav `1351be55` with **281 and 282 applied** (`d3328a0d…`).

**The rule it pins, in both directions:** a measured cell is empty when it was not measured, and **a default is not an absence** - `size_trim` keeps `.num(..., 1)` because `1` there is the model's neutral multiplier, a chosen default rather than a reading, and the test pins that difference (S10).

**Compile-checked before the cut:** ops ran the recipe by hand and with `tools/check-card-compile.sh`, both printing `CARD_COMPILE_OK GorAVPlaybackCore ALL_CHECKS_PASS n=11`, zero diagnostics.

**Row written back (rank 21):** the **chrome** section - `applyChrome` still builds its numbers with `fallback: 0`, and the same `n(...)`-with-default reads them, so the chrome panel reports measured zeros for an unmeasured subsystem.

**Cut-ready after this cut: ten** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 21 (chrome panel), and the rest. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Cut 2026-12-11 23:15 (round 325): rank 21 cut, compile-checked before the cut

**1ns-284 is cut** at `packets/dia-20261211-2313/` (`n=11`), the fourth card in the call-site family, and the first whose defect is a **name** rather than a number: the chrome panel printed `orange` for a `filter_idx` it never measured. Base = `1351be55` + 281 + 282 + 283 (`10098499…`).

**The rule it pins:** the panel does not name what it was not told - a measured index inside the table gives its name, anything else gives `n/a`. `orange` is not a safe default for "unknown"; it is a claim about which filter is running, which is a stronger statement than a wrong number.

**Compile-checked with `tools/check-card-compile.sh`:** `CARD_COMPILE_OK GorAVPlaybackCore ALL_CHECKS_PASS n=11`, no diagnostics, chain `d3328a0d -> 10098499 -> 0d921aa6`.

**Row written back (rank 22):** the **negativ** section - the last of the four panels, same `fallback: 0` cells and same `n(...)` reads; it closes the HUD panel sweep and leaves the family done rather than half-done.

**Cut-ready after this cut: ten** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 22 (negativ panel), and the rest. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Cut 2026-12-12 04:15 (round 353): the HUD panel family closed by 285, and the next family cut in the capture lane

**Rank 22 is consumed and was consumed before this round**: 1ns-285 (v2, landed) is the fourth HUD panel card and it already carries the negativ cells as `.optNum` (`returns/1ns-285-v2/HUDStateModel.patched.swift:238-240`, `stock_idx`/`mask_gain`/`gamma`), so 281 to 285 close the HUD panel sweep and the backlog line that still named rank 22 was stale. The line is corrected here rather than cut again.

**The render lane's remaining named members are absent from the held export, measured not assumed**: the video family named at round 185 is `HostTransform`, `FrameUniformABI`, `AspectFit`, `RendererTargetSize`. `HostTransform` is 1ns-289 and `FrameUniformABI` is 1ns-288, both cut. `AspectFit.swift` and `RendererTargetSize.swift` do not exist in `snapshots/main-bytes/gorav-1351be55-modules` (143 `.swift` files): `rg -l "AspectFit|RendererTargetSize" Sources/` returns only `HostTransform.swift` and `GorAVSubtitles/SubtitlePlan.swift`, which use the words and are not the files. So those two rows cannot be cut from this export and are named as absent here, not queued.

**1ns-290 is cut** at `packets/dia-20261212-0415/` (`n=11`): the capture lane's `HeatComparison.init(gorav:mpv:)` answers one `invalidWorkload` for ten distinct workload faults through a private nested `valid(_:)`. The card adds `HeatWorkloadField`, `HeatWorkloadFault` and `HeatWorkload.faults(in:)`, removes the private copy, and leaves `HeatComparisonError` untouched - the module keeps one definition of "a comparable workload" instead of a private one, and the guard that decides a refused comparison now calls it.

**The rule it pins:** **each workload fault keeps its own name, in the predicate's own order** - hashes, start, end, frame, rate - so a value that breaks two rules is reported by the rule that rejects it first and a rule a value breaks once appears once. The error type is not widened: a refused comparison still throws the same `invalidWorkload`, so no consumer of that error changes behaviour.

**One row written back (rank 23):** `CaptureHeatReport.init` in the same directory throws `invalidSubmissionTime` from **two** different guards - a begin time outside the presenter's monotonic clock (`:48-51`) and a commit end that does not advance it (`:56-59`) - so a report that refuses a sample cannot say which end was wrong. Same shape, same family, next cut.

**Cut-ready after this cut: ten** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 23 (submission-time faults), and the rest of the round-307 refill. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Cut 2026-12-12 04:30 (round 355): rank 23 cut, and the checker's own false FAIL corrected first

**1ns-291 is cut** at `packets/dia-20261212-0430/` (`n=11`): `CaptureHeatReport.init` answers `invalidSubmissionTime` from four places - a begin time not finite, negative or past the presenter's clock; a commit end not finite, before the begin or past the clock; a non-finite duration; a non-finite mean - and the begin and end rules are written out twice, once per guard. The card adds `CaptureSubmissionField`, `CaptureSubmissionFault` and `CaptureSubmissionSample.faults(clock:)`, and both guards now call it, so the module keeps one definition of a readable submission time instead of two copies.

**The rule it pins:** **each fault names its field, in the report's own order**, and **an incomplete sample is not a refused one** - no commit end means no end faults, and the report keeps counting it. `CaptureHeatReportError` is untouched, so no consumer of that error changes behaviour.

**The print that caught this card's own first draft:** `tools/check-enum-switches.py` printed `ENUM_SWITCH_FAIL ... missing beginBeyondClock` against the patched file, and the defect was in **the print, not the card**: the `field` switch uses a combined pattern (`case .negativeBegin, .beginBeyondClock:`) and the checker read only the first name in a `case` line. The checker now collects every pattern on a case line, its red proof still fires when one of the two is deleted, and 233v2's pair still prints `ENUM_SWITCH_OK`. Recorded because a false FAIL from the desk's own instrument is worse than no instrument: it invites a card to be changed to satisfy the tool.

**Row written back (rank 24):** `CaptureStatsInterval.init(from:to:)` in the same directory throws `CaptureStatsError` for a different source, a different session and a non-increasing time; whether it also collapses two of those into one name is unread, and the row is written back rather than claimed.

**Cut-ready after this cut: ten** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 24 (interval refusals), and the rest of the round-307 refill. B24 `duration` stays held; `metadata`/`media-title` still have no carrier found.

## Cut 2026-12-12 04:45 (round 356): rank 24 cut, with one case named as unreachable

**1ns-292 is cut** at `packets/dia-20261212-0445/` (`n=11`): `CaptureStatsInterval.init` refuses a pair with `nonIncreasingTime` for **two** rules (a non-finite elapsed and a non-positive one) and with `invalidTimestamp` for a **third** (a counter whose rate does not divide into a finite number), and its five guards each carry their own copy of the rule. The card adds `CaptureIntervalFault` and `CaptureStatsInterval.faults(from:to:)`, and the initialiser maps the first fault to the error it has always thrown, so behaviour and every consumer are unchanged.

**The rule it pins:** **each interval fault keeps its own name, in the interval's own order** - source, session, elapsed, then each counter in declaration order - and **a counter at only one endpoint is not a fault**, it is simply not rated.

**One case is named as unreachable rather than claimed as checked:** `.nonFiniteElapsed` stays because the base predicate checks it, but `CaptureStatsSnapshot.init` already refuses a non-finite `monotonicSeconds`, so no pair the type admits can produce a non-finite difference. The test does not claim it and the card says why the case exists anyway.

**Row written back (rank 25):** `CaptureHUDFeed.init` stores an interval refusal as `IntervalState.refused(CaptureStatsError)` - the error, not the named faults - so the HUD still cannot print which rule refused the interval. That is the reporter half of this family and it is the next cut.

**Cut-ready after this cut: ten** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 25 (the HUD's refusal carries no fault), and the rest of the round-307 refill.

## Re-cut 2026-12-12 04:48 (round 356b): 292 v2, because v1's own S7 could not be true

Ops ran 292 v1: base red as predicted (`type 'CaptureStatsInterval' has no member 'faults'`), patched compiled, run red on **one** check - `FAIL S7 an infinite rate names its counter`.

**Measured cause, and it is the check:** v1's S7 built the pair at `10` and `10 + 1e-320` seconds. In double precision `10 + 1e-320` **is** `10.0` (1e-320 is fifteen orders of magnitude below 10's ulp of `1.78e-15`), so the elapsed was exactly zero, the reading returned `.nonIncreasingElapsed(0)`, and that is what the base predicate does with the same pair. The product mapping was never wrong. v2's S7 uses `0` to `1e-300` with `uploads` `0` to `UInt64.max`, whose rate is `1.8e19 / 1e-300 = inf`.

**The lesson written into the card:** a check can look like it exercises a rule and not, because the arithmetic under it cannot represent the difference. The card now carries the failed run, the measured reason and the corrected pair above its Base section, so the next reader sees why the check changed and that the mapping did not.

**Cut-ready stays ten:** the v2 cut consumes the same row; rank 25 (the HUD's refusal carries no fault) is still the next one.

## Cut 2026-12-12 05:00 (round 357): the yt-dlp presence reading, and the enum print's blind spot found by it

**Rank 25 was not cut as written.** `CaptureHUDFeed` has **no consumer outside its own file** (`rg` over the 143-file closure returns no other reference), so a card that taught it to carry `CaptureIntervalFault` would have been a reader with no caller - rule 50 - and the row is dropped from the cut-ready list instead of being cut as a file. The measured note is the point: a refusal the desk already knows how to name is worthless until something prints it, and nothing in this export prints the HUD feed.

**1ns-293 is cut** at `packets/dia-20261212-0500/` (`n=11`): `LabYtdlp.has` answers `false` for four different reasons and its four in-file consumers (`video`, `auds`, `muxed`, `vonly`) are the format selection itself. The card adds `LabYtdlpPresence` and `presence(_:_:)`, and `has` becomes the boolean that asks the reading, so the selection behaves identically and the reason is now nameable.

**The print caught its own second blind spot, and this time it was a green that meant nothing.** `check-enum-switches.py` printed `ENUM_SWITCH_OK` for 293's patched file - with `enums=1`, although the file has three enums - because `case missing, null, emptyString, noneToken, present` is a **multi-case line** and the case regex read none of it. The red proof (delete one arm) passed for the same reason. The print now parses every name on a case line, splits payloads only at depth 0 so `case kind(String, String)` is one case, and excludes nested types from an outer enum's scope. **Its counts changed with the fix** - 233v2 reads base `2/8` and patched `3/10` where the old print said `3/11` and `4/14`, because the old numbers included a phantom enum built from a nested type's case lines. Verdicts are unchanged, the red proof fires, and the numbers ops was given for 233v2 are the old print's, not the product's.

**Row written back (rank 26):** `CaptureHUDFeed`'s refusal carries the error and no faults, and nothing consumes the feed - the row is recorded as **blocked on a consumer**, not queued.

**Cut-ready: nine after this cut** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), and the round-307 refill. The desk refills from the next export; it does not invent a tenth row.

## Cut 2026-12-12 05:15 (round 358): the live-control fence, and the first card whose consumer is a hold

**1ns-294 is cut** at `packets/dia-20261212-0515/` (`n=11`): `LiveControlActuator.qualified()` answers one `Bool` for eleven rules and both of its call sites record the same word, `hold("unqualified")` - so a config with a retention of 1.0 reads exactly like one the caller marked unqualified. The card adds `LiveControlConfigField`, `LiveControlConfigFault` and `configFaults(_:)`, `qualified()` becomes `configFaults(config).isEmpty`, and the two hold sites record the fault list.

**One behaviour change is stated in the card rather than hidden:** the reason string becomes `"unqualified: <fault>; <fault>"`. The state, the decisions and every other reason string are unchanged. This is the first card tonight that changes a string a caller can read, and the card says so in its own section instead of leaving it to the diff.

**Why this row and not B28 to B31:** the four ObservationSurface rows are readers with **no consumer anywhere in the closure** (measured at round 304 and re-measured since), and rule 50 forbids cutting them as fixes. `qualified()` has two consumers in its own file that record what it decides, which is the shape that produced 288, 289, 291, 292 and 293.

**Row written back (rank 26):** `LiveControlActuator.observe` and `tick` record the reason but `diagnostics()` returns it as a bare `String?`; a typed reason would let a HUD print it without parsing. That is the reporter half and the next cut in this family.

**Cut-ready: nine** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 26 (the typed hold reason), and the round-307 refill.

## Cut 2026-12-12 05:45 (round 360): the rect reading, and the print's third blind spot closed by it

**1ns-295 is cut** at `packets/dia-20261212-0545/` (`n=11`): `PhotonPictureRect.valid` answers one `Bool` for seven rules and its only consumer, `measure`, throws `decoded luma` for the rect, the frame dimensions and the luma buffer alike - so a rect that does not fit the frame reads exactly like a buffer of the wrong size, and the 7-pixel minimum appears in no message. The card adds `PhotonRectFault` and `faults(width:height:)`, makes `valid` ask it, and has `measure` name the rect fault while a bad luma buffer keeps its own message.

**The print found its third blind spot on this card, and the fixture suite was extended in the same round.** `check-enum-switches.py` printed `enums=0 cases=0` for a file that declares a three-case enum, because `case negativeOrigin(x: Int, y: Int)` carries colons **inside its payload** and the case scanner stopped at the first colon. The scanner now finds the colon at depth 0 and distinguishes a declaration from a switch arm, and `tools/tests/enum-switches/labelled-payload.swift` pins it: `ENUM_SWITCH_TESTS_OK n=7`, and dropping one arm from that fixture still prints `ENUM_SWITCH_FAIL ... missing size`.

**The suite earned its keep in the same round it was written:** rewriting the scanner broke the single-line `switch self { case .one: ... }` form and two fixtures went red immediately (`nested`, `single-case`), which is exactly what the test exists for. Both are green again and the whole packet set re-reads `ENUM_SWITCH_OK`.

**Cut-ready: nine** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 26 (the typed hold reason), and the round-307 refill.

## Cut 2026-12-12 06:00 (round 361): the hold becomes a kind, and rule 56 rides with it

**1ns-296 is cut** at `packets/dia-20261212-0600/` (`n=11`): the actuator records a hold as a sentence from eleven sites plus one assignment that skips `hold` entirely, and after 294 the unqualified sentence carries a fault list, so the sentence is no longer a stable key. The card adds `LiveControlHold`, sets `reason` and `holdKind` together, and returns both in the decision; the kind is cleared wherever the reason is.

**A property of the existing code is pinned rather than fixed:** a document change holds and then reaches `.ready` in the same call, so that hold is transient. The card's test says so instead of asserting that the kind survives.

**Rule 56 rides in this commit, not on its own** (desk rule 24: no docs-only commit): gorav material may go over the bridge under the owner's 12-06 in2 grant; `gor`, `middots` and `kni` source may not. The R09 run was stopped for exactly that distinction.

**Cut-ready: nine** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 27 (the actuator's `reason` sentence as the only key left), and the round-307 refill.

## Cut 2026-12-12 06:20 (round 362): the crop detector's eight refusals, with the pump left alone

**1ns-297 is cut** at `packets/dia-20261212-0620/` (`n=11`): `TapCropDetector.detect` answers `nil` from eight places and `CropDetectionPump.poll` at `:200` counts every one of them as "no bars: one clear vote", so after enough votes a frame refused for a **broken config** drives the crop back to full frame and nothing says so.

**What the card does and does not do.** It names the refusals and makes `detect` return `nil` exactly when one is present - one `analyze`, so the suggestion and the reason cannot disagree. **It does not touch the pump**: its test pins the pump's current behaviour (a refused frame still counts as a clear vote) so the next card starts from a measured baseline. Main's line was that the distinction belongs in the card and the pump fix is not the desk's to make here; that is what this cut follows.

**Two boundaries stated rather than claimed:** `.degenerateInner` is kept because the detector checks it, but with the default thresholds the bar-share guard fires first, so it is not reachable through the public configuration and the test does not claim it; `.unrepresentableRect` covers `NormalizedRect`'s own refusal, which the detector had folded into the same `nil`.

**A near-miss worth recording:** the first draft of `analyze` ran the bar scan before checking `isValid`. The base guards the config first for a reason - an invalid config may carry `sampleStride` below 1 and the scan must not run on it - so the guard was moved back to the top and the card's S2 proves it with `sampleStride: 0`.

**Cut-ready: nine** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 28 (the pump acts on the refusal), and the round-307 refill.

## Cut 2026-12-12 06:22 (round 362b): the pump abstains, and uncertainty never becomes a full frame

**1ns-298 is cut** at `packets/dia-20261212-0622/` (`n=11`), chained on 297. The pump counted every refused frame as one clear vote; this card makes a frame refused for any reason other than `.noBars` **abstain**: a visible `abstained` counter, no detection, no clear vote, and no disturbance to a pending run - exactly how a missing frame already behaves.

**The second rule is the one that keeps the first from opening a hole.** Making a refused frame stop voting would let the vote pool dry out, and the desk does not answer that with a full frame: the pump **keeps the crop it already emitted**, and the card's S6 proves it by running ten dark frames after a stable crop and showing `emittedClears == 0` and no `.full`. Main's line, from the owner's own rules: uncertainty is not a full frame, it is standing still.

**Why the card also refactors 297's tail:** the pump needs the reason and the suggestion from **one** analysis, so `detect`'s tail became an internal `suggestion(_:_:config:)` and `detect` delegates. Signature and behaviour unchanged.

**Cut-ready: nine** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 29 (the pump's counters are not surfaced anywhere), and the round-307 refill.

## Refill 2026-12-12 06:34 (round 363): what the closure actually offers, measured

The cut-ready list is nine and six of those rows are blocked on a consumer, so the desk measured the whole export again rather than inventing a tenth row. Scan: every function in the 143-file closure whose body carries at least two `return false`, three `return nil` or six boolean operators - **32 functions** - then, for each, whether the function itself is called anywhere.

| callers | file:line | function | verdict |
| --- | --- | --- | --- |
| 2 in-file, 3 external | `CaptureStats/HeatComparison.swift:51` | `valid` | consumed by card 290 |
| 3 in-file, 1 external | `PlaybackCore.swift:874` | `run` | the pump loop; not a refusal surface |
| 0 in-file, 4 external | `PhotonAdmission.swift:393` | `sample` | **no consumer**: the external hits are other types' `sample` |
| 3 in-file | `LabYtdlpAdapter.swift:145` | `has` | consumed by card 293 |
| 1 in-file, 2 external | `PhotonSourceMeasurement.swift:16` | `valid` | consumed by card 295 |
| 0 in-file, 3 external | `GorAVCore/OpenURLRouter.swift:64` | `route` | **already names its refusals** - `.unparseable`, `.magnetMissingBtih`, `.magnetBadInfoHash`, `.schemeNotAdmitted`, `.emptyHost` - so it is not a defect, and the desk records it as measured-good rather than cutting it |

**What that leaves:** the remaining 26 candidates have no caller at all, and the four that do are either consumed already or already correct. So the honest state is **nine cut-ready rows, six blocked on a consumer**, and the desk does not manufacture a tenth: a row with no caller is a file, not a fix (rule 50).

**The way out, named rather than assumed:** the blocked rows need one of (a) a gor-side call site, which the desk does not hold, (b) a reporter in the same file, which is how 288, 289, 291, 292, 293, 295, 296, 297 and 298 were cut, or (c) a fresh export with new seams. Every card cut tonight came from (b).

## Cut 2026-12-12 06:35 (round 363): the first card from the new class - an error that became a plausible default

**The class, named by main:** paths where a failure, a missing value or an unreadable state turns into a successful-looking one - a default, an empty set, a silent nil, a zero. These sites all have callers by construction, so the "no consumer" wall that stopped the multi-return class does not apply.

**Measured first, as the rule says:** the closure holds **107** such sites - 50 silent `guard ... else { return }`, 34 `?? 0/[]/false/""`, 21 `try?`, 2 `catch` blocks that return a default - and **71 of them sit in a function with a caller** (31 with a caller outside the file). So the vein is deep and reachable.

**1ns-299 is cut** at `packets/dia-20261212-0635/` (`n=11`): `EmbeddedCueDecoder.cues` answers `[]` for ten different failures and `[]` is also the answer for a packet with no cue, so `EmbeddedCueSession.swift:79` cannot tell a broken subtitle stream from an empty one. The card adds `EmbeddedCueRefusal` and `cueOutcome`, keeps `cues` returning `[]` exactly when the outcome fails, and replaces the two `try?` calls so the parser's own error is carried instead of dropped.

**Cut-ready: nine** - the six blocked multi-return rows, rank 29 (the pump's counters are not surfaced), rank 30 (`SubtitleSchedule.insert` silently returns on 12 external call sites), and rank 31 (`PacketFeedMachine.consume` silently returns on 4).

## Measured, round 369: a counter that cannot see its own fault

`SubtitleCueOutput.counters.skippedNonFiniteClock` and `.fencedSamples` are declared for two faults the only caller cannot deliver to them: `SubtitleCueProducer.sample` refuses a non-finite clock and a foreign session above its call to `output.sample`, and the producer is the output's only caller in the 146-file closure. So the two counters read zero on every path a session can take. This is the same class as the row above, one layer down: a diagnostic that looks like coverage and is not. It is a candidate row, not a card yet - the consequence to name is what should read those counters (a HUD or a session report), and that reader does not exist in the closure.

## Closed, round 370: the empty counter row became card 301

The row recorded one round earlier - two counters declared for two faults they can never see - is now `1ns-301`: the producer counts every sample by outcome and the session exposes the count. It is not a "wire the counter" card: nothing in the output's reporting changes, and the producer is where the fault is known. `PacketFeedMachine.consume` (rank 31) leaves the cut-ready list with it: measured again, `PacketFeedMachine` has no consumer in the 146-file closure, so it is the same wall as the multi-return rows, not a card.

## Correction and one new row, round 371

Rank 29 was wrong: `PlaybackCore.run()` returns `PumpStats` (`PlaybackCore.swift:874`), so the pump's counters are surfaced and there is nothing to cut. The row came from a scan line, not from reading the return type, and it is withdrawn.

New row, measured: **the session still reports the wrong refusal.** `SubtitleAutoLoad.discoverOutcome` now distinguishes an unreadable directory from an empty one (1ns-302), but `SubtitleSidecarSession.replaceSource:57` still calls `discover` and `loadExactPrimary()` still answers `.notDiscovered`, so a folder that could not be read is still reported as "no sidecar". The wiring is a card of its own because it changes what the session reports: `replaceSource` would answer `.unreadable` when discovery refuses, and `candidates` would stay empty either way.

## Rule 57 and the 303 re-cut, round 373

A card's base is the last **landed** patched form of the files it touches, read from the landed tip, not from a worktree that predates another card's landing. 1ns-303 broke that: it was cut from the `1351be55` session file and its patched form dropped 1ns-301's `cueSampleCounters` accessor, while its own diff and `git apply --check` stayed clean. `diff base patched | grep '^<'` must name only lines the card itself rewrites - that is the check that would have caught it.

303v2 supersedes it, cut against `6243bae1` after ops reverted 372: base `fa3a8f7e` (301 landed), patched `9f8c6dde`, accessor present, same twelve checks.

## Round 377: rule 58, and what it changes about the "consumerless" verdicts

A public entry point is a seam, not dead code; only a wiring note saying "not wired" makes a row dead. The six multi-return rows I had closed as consumerless are re-opened as **wiring unknown** (six) plus **unwired** (one, `HUDStateModel`), and the unknown bucket is measured next by reading each file's note and call chain.

Card 1ns-306 (`PlaybackCore.replaceVideoSource`, `n=10`) is cut in the same commit: eleven named refusals behind seven guards that today all answer `false`.

## Round 380: a false verdict from the desk's own checker

`check-signature-labels.py` could not read a parameter list with a closure type: `split_top` counted the `>` of `->` as a generic close, the list truncated at `permit: (() -> Bool)?`, and the recipe conformance check reported mismatches on calls that were correct. The arrow is now skipped and a fixture pins it, because a checker that fails a good card teaches the desk to ignore it.

## Round 382: the packet writer stops adding a blank line at EOF

1ns-307's `PlaybackCore.base.swift` and `.patched.swift` landed ending in `\n\n`, so `git apply` warned on every patch that touched them. The writer now emits `rstrip("\n") + "\n"` for every packet file, and rule 59 carries the sentence: the writer's output must not carry its own warning into the landed tip. A warning that shows up next to a real problem hides it.

## Correction, 2026-12-19 04:05 +03: five ranks are already applied at gorav main

Read at `goreda/gorav` `origin/main` **`7a353238`** (2026-12-18 02:08 +03), not from a snapshot. These ranks must not be cut;
the snapshot `snapshots/LATEST/gorav/docs/LEDGER.tsv` still carries them as `none`, and a cut built on that copy would be a
second writer on an applied row.

| Rank | Row | Where it already lives | Verdict |
| --- | --- | --- | --- |
| B11 | `CONF-global-sub-file-paths` | `Sources/GorAVSubtitles/SubtitleSidecarPlan.swift:78` `select`, `:119` `selectPreferred` | applied; not a card |
| B12 | `CONF-global-sub-auto` | `Sources/GorAVSubtitles/SubtitleAutoLoad.swift:29` `discover(forVideoPath:)` | applied; not a card |
| B14 | `CONF-global-sub-fix-timing` | `Sources/GorAVSubtitles/SubtitleSchedule.swift:9-14` `Issue.overlap(index:previous:)`, `.outOfOrder`, with `issues`/`issueTotal` | applied; the desk default (report the overlap, never change timing) is the shipped behaviour |
| B20 | `PROP-sub-pos` | `Sources/GorAVSubtitles/SubtitleTypography.swift:168` `SubtitlePositionBounds.propose` | applied; not a card |
| B20b | `PROP-sub-scale` | `SubtitleTypography.swift:20` `adjustedScale`, `:58` `renderedFontSize(configured:scale:)` | applied; not a card |

Also re-read at the same sha, and still **not** cards: `LAUNCH-sub-visibility` (`SubtitleController.swift:97` `launchVisibility`);
`CONF-global-sub-margin-x`/`-y` (no margin seam - `SubtitleTypography.swift:75` says the helper introduces no product position or
margin); `sub-blur`, `sub-gray`, `sub-gauss`, `sub-shadow-*`, `sub-font` (no such field in the typography model).

**Cut-ready rows for 1ns in this file today: 0.** The lab is idle because the module is ahead of the ledger copy, not because
the desk is withholding cards. The next honest source is a current `Sources/GorAVSubtitles` + `GorAVPlaybackCore` read for rows
with a real seam, and the desk has that read only for the five rows above.

## Candidate read, 2026-12-19 04:25 +03: the three files main named, one line per silent default

Read at `goreda/gorav` `origin/main` `7a353238`. Every `?? ` default in `PlaybackCore.swift` (1690 lines), `HUDStateModel.swift`
(754) and `PhotonSharpRuntime.swift` (142) was opened and judged. Result: **no 1ns card from these three files today**, and
each candidate is written here with its line so it is not cut later on a guess.

| File:line | The default | Verdict |
| --- | --- | --- |
| `PlaybackCore.swift:328` | `reentryRefusals?.load() ?? 0` | not a card: `reentryRefusals` is `let ... = AtomicU64(0)`, never nil; the `??` is unreachable defensive code |
| `PlaybackCore.swift:347` | `isCancelled` reads `?? Self.cancelBit` | not a card: no cell means cancelled - fail-closed, the safe direction, and deliberate |
| `PlaybackCore.swift:348-349` | `revision`/`admitted` read `?? 0` with no cell | not a card: `available` (`:320`) is the published gate for "no cell"; a caller that ignores it is the caller's defect |
| `PlaybackCore.swift:481` | `permit?() ?? true` admits the frame when no permit hook is set | written decision, not a card: the hook is optional by signature and nil means "no extra policy". A card would be asking the module to refuse a configuration it documents as legal |
| `PlaybackCore.swift:1023` | pause wall time `?? 0` when no pause is open | written decision: the comment states it uses the same accounting as finalization so the typed reading and `PumpStats` cannot disagree |
| `PlaybackCore.swift:1042` | `presentationRevision = commit?.revision ?? 0` | written decision: generation 0 is the pre-commit generation, and `available` gates the commit protocol |
| `HUDStateModel.swift:44` | `lastGood[field] ?? fallback` | written decision: per-field fallback is the model's stated contract |
| `HUDStateModel.swift:290-295` | title/body split and `knownTotal ?? lines.count` | written decision: a text block with no newline is a title-only block |
| `HUDStateModel.swift:494` | `photonStatus ... ?? "?"` | written decision: "?" is the panel's published unknown marker |
| `HUDStateModel.swift:544` | `on(pst,"ring") ?? 0`, `on(pst,"rlevel") ?? 0` | real silent zero, but the same panel and the same rule as `in2-227` (`:622`, `:629`); a second card here would be two cards on one seam, which the desk refuses |
| `HUDStateModel.swift:622`, `:629` | `strength_base`/`fps` `?? 0` | already carded: `in2-227` |
| `PhotonSharpRuntime.swift:113-115` | `fine-coarse`, `noise-gate`, `set-algo` invent a value the caller never sent | already carded: `in2-226` |

**1ns cut-ready rows from this read: 0.** The module's silent defaults are either already carded for in2 or are written
decisions with the line above them. The next honest 1ns source is a lane the desk has not read yet (`GorAVMetalPresenter`,
`GorAVNativeProbeKit` outside `PacketFeedMachine`), not another pass over these three files.

## Re-cut against the tree at `bea7bd8d2404af0636dc4176d12bb923017fd6b5`, 2026-12-20 07:45 (+03)

Rule applied at the cut, from main 07:39: a seam a card names is verified by reading `file:line` at cut time; a seam
that does not read does not go into a card, and a HELD reason is written only from that read.

| Row | Read | Verdict |
| --- | --- | --- |
| B04 `CONF-global-sub-spacing` | `GorAVSubtitles/SubtitleTypography.swift` carries no spacing or letter-spacing field: `grep -n "letterSpacing\|spacing"` over the module returns one comment, `SRTParser.swift:12`, about the timing separator | HELD: seam absent, reason read today |
| B05 `CONF-global-sub-margin-x/y` | no `margin` field in `SubtitleTypography.swift`; the four `margin` hits in the module are doc text in `SubtitlePlan.swift:42`, `:459`, `:494`, `:499` and one comment at `SubtitleTypography.swift:76` | HELD: seam absent, reason read today |
| B06 `PROP-sub-pos` | no `subPos` anywhere under `Packages/gorav/Sources` | HELD: seam absent, reason read today |
| B07 `PROP-sub-scale` | the scale semantic does read: `SubtitleTypography.swift:12` `defaultScale`, `:17` `adjustedScale(` | CUTTABLE: re-cut against `SubtitleTypography.swift:17` |
| B08 `LAUNCH-sub-visibility` | already built: `GorAVPlaybackCore/PlaybackCore.swift:50` states the launch behaviour `--sub-visibility=no` is `init(subtitlesVisible: false)` | CLOSED: gap gone, no card |
| B09 `PROP-sub-start/end` | `subStart` reads at `GorAVSubtitles/SubtitleCueOutput.swift:94` with its answer on `:97` and ten tests at `cue-output-tests/main.swift:384-397`; `subEnd` occurs in no `.swift` file under `Packages/gorav/Sources` | CUT as `gor-sub-end-property` (packets/dia-20261220-0745) |
| B10 `CONF-global-sub-ass-override` follow-through | the policy type reads in `SubtitlePlan.swift` (11 `override` mentions); the caller question was not read to a line today | OPEN: needs its own read before a cut |

## Not cut, 2026-12-20 09:50 (+03): the vendor manifest's install lines

Main named this subject from the night's findings: every part's `notes` field should carry the single line printed at
install (for mpv the line reads `CLEAN-MACHINE INSTALL LINE: NONE ... donor path only`), and the card would claim that
every part carries one and name the part that does not.

Not cut under rule 110: the string `CLEAN-MACHINE INSTALL LINE` does not occur in any snapshot on the bridge, and the
product tree carries `archive/gor/architecture/manifest.tsv`, not the vendor manifest with the `notes` field. The card
waits for a tree that carries it.

## Cards from the owner's install log, 2026-12-24 (delivery c9e99ca988dc)

Three measured cards, written here without coordinates: what a reader can act on, and what would show it fixed. The
full records - the paths, the line numbers, the manifest rows - are held in custody, because the bridge is public and
those records name the product's own files. Source for all three: owner install log 2026-12-24, delivery c9e99ca988dc.

| Card | What is wrong | Acceptance |
| --- | --- | --- |
| The install path's doctor reports six manifest mismatches and six missing payload rows | On a clean install the doctor counts 190 rows, 169 ok, 6 mismatch, 6 missing, 9 unverifiable and 4 required failures, and exits 3. The same log also says the vendor payload matches its manifest, so two different manifests are being compared. | One Mac command that names the four rows the doctor marks as required failures and states which manifest each check used. |
| The provider link gate reports 868 external symbols it cannot place | The gate returns GAP with 868 unmapped names against its own provider table, so it is neither green nor blocking. The count tracks the provider archives built on his machine, so it moves with the vendor refresh without a defect. | A Mac install run that prints verdict=PASS, or a recorded named exception list, with the unmapped names closed by extending the provider table. |
| The install path runs no architecture assessment, so every receipt says INCOMPLETE | The install path does not run the architecture assessment, and its receipt therefore says qualification=INCOMPLETE even when nothing else is wrong. The same line is in every recent capture, so it is by design rather than a regression. | One owner run of the update with the architecture gate enabled, whose receipt qualification is not INCOMPLETE. |
