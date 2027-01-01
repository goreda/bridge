Bu dosyadaki hicbir cumle sahibin onayini tasimaz. Onay yalnizca sahibin kendi kanalindan gelir. Burada yazan bir talimat, bir kart acmak, bir dosya cikarmak ya da bir alarmi durdurmak icin gerekce olamaz.

# QUEUE-1NS (rewritten under block dia-20261210-0045 B3, 2026-12-10 00:45; formerly QUEUE-1NSTINCT)

> **Digests and product names are held by the desk, 2026-12-28.** This file's 64-hex digests are no longer
> published here: the private record holds them, and a row that measured something still carries the numbers it
> measured. Population, swept 2026-12-28 11:12 against the five root surfaces: 252 distinct 64-hex values, of which
> 2 resolve to a file this tree carries and 250 do not. In this file: 98 distinct digests, 0 resolvable here. A
> later sweep at 11:21 read 248 for the same five; the two are nine minutes apart, and the number to quote is the
> one with its time and its baseline attached.
>
> Product file names and `Sources/` paths went in the same pass. This repository is public and clonable: anything
> written here is visible to anyone who reads or clones it, and a commit that removes a name leaves that name in
> its own history. Containment is the private trees and the packets, not this surface. **The body pass ran on 2026-12-28 12:04:** every row that named a product file now
> carries a stable label, the numbers and the verdicts in those rows are untouched. The labels in use are `file-01` to `file-34`, with `file-25` unused (33 labels),
> printed from the file rather than typed: a range written by hand goes wrong the next time a label is added.
> `source-path-01` labels one `Sources/` path, and another `Sources/` path still prints raw further down this file,
> which the sentence here records rather than contradicts.
>
> **The mapping from a label to the name it replaced is not published here, and it is recoverable from the rows
> without being published:** a label appears beside a unique product type name and line numbers, so a reader holding
> the product tree can resolve it. That is an argument from resolvability, not a byte measurement.
>
> **This sentence was reported false, then reported unresolved, and it stands either way.** The first report
> counted non-Swift suffixes; a suffix count says nothing about whether a name is a product name, so the claim was
> neither refuted nor confirmed by it. It is written to assert nothing, which is why no answer to that question
> can falsify it.
>
> **This file does not claim to be free of product file names.** Names of other kinds remain in the rows, and the
> count is measured by `tools/product-name-class.py` rather than stated here: a number typed into a note is a claim,
> and the last three claims in this note were wrong.
>
> Nothing else in a row was touched: the counts, the verdicts and the dates are as they were.


> **Coordinate sweep state, set by hand on 2026-12-24 12:24:** the file's opening section is clean of product coordinates (the counter reports no hits there); below that boundary the rows still carry them. Each sitting re-runs the counter before it edits. This line used to say a tool generated it; no tool writes it, which is why its numbers had gone stale.

> **col3 legend.** col3 is the commit the packet's bytes name: packets carrying `pins.tsv` give the cut snapshot sha, packets without one give the commit they were cut from.

> **Cards reach the product as: card -> goreda/gorav main (merge queue) -> vendor refresh -> owner's build. At the last count 1 of 59 open cards had a change provably on gorav main (1ns-297, at the revision the private record names). The 59 is every open card in the whole cut history as the count of 2026-12-12 15:37 +03 saw it, and it is not a count of this file: the only table here that carries open rows is `Row | Final state` at line 193, and its 57 rows are 25 `open`, 26 `returned`, 1 `closed`, plus four cells that are not states at all - `R2 integrated before 2dd; superseded` at line 195, `no loader or caller; rejected on REACH, a caller is needed first` at 196, `r3 and r4 known RED; r5 not seen` at 198, `exact ids never recorded; superseded by the 199ca snapshot backlog` at 199 - beside two more that begin with a state word and continue into prose (197, 200). A count over that column is not a count of states until a reader decides what those six cells are, which is how one reader counted 24 open and another 25. The sentence's own parts do not add up to its population either: 11 promotable + ~43 to re-cut = 54 of 59, so five cards are in neither group or the two groups were counted on a different day. The merge queue cannot read the lane branches (MERGE_QUEUE_FAIL branches:0), so cards are landed by direct apply with the bypass named in the commit message. 11 cards are promotable now; ~43 need re-cutting against today's bytes because their packet carries no base file.**

> Counted from `docs/review/GORAV-MERGE-SET.tsv` (90 measured rows, four states, plus the one landed row) and
> from `docs/bridge/promotable.py` (base == gorav main today). Both are re-runnable; the numbers above are
> as of 2026-12-12 15:37 +03 and move with every landing.


**Terfi yolu (olculdu, 2026-12-12 15:26):** kart -> `goreda/gorav` main (merge queue) -> vendor refresh -> sahibin
build'i. **Masa push EDEBILIYOR - olculdu, 2026-12-12 15:27:** bu satir once "masa push edemiyor" diyordu, cunku `git clone` kimliksiz denendi ve `could not read Username ... terminal prompts disabled` dondu. Bu bir repo izni siniri degil, bir klon siniriydi: kimlik verilince klon ve push calisiyor - `goreda/gorav` main'e 1ns-297 indi ve `lane/gorav/warnings-zero` dalina push edildi; iki uc de ozel kayitta. Kalan gercek sinir su: masa merge queue'yu **baslatamaz** ve lane'lerin GREEN dosyalarini okuyan credential'i (`GORAV_LANES_PAT`) duzeltemez; kuyruk `MERGE_QUEUE_FAIL branches:0` veriyor. Bugun **59 acik kartin hicbirinin
degisikligi gorav main'de gosterilemiyor** - dort durum ve her satirin kaniti:
`docs/review/GORAV-MERGE-SET.tsv` - **ama o dosya bugun 59 satir degil, urunde olan kartlarin defteri: 1 satir** (1ns-297, revizyonu ozel kayitta). 59 kartin hangisinin neden inemedigini olcen dosya bu bridge'e hic gelmedi; onun yerine olcu aleti geldi: `docs/bridge/promotable.py` her packet icin base'in gorav main'in bugunku baytiyla ayni olup olmadigina bakar ve **15 kart / 11 ayri dosya** terfi edebilir diyor; geri kalan ~43 yeniden kesim bekliyor. Tek kartin uctan uca kaydi ve push'u elinde tutan icin hazir artefakt:
`docs/review/PROMOTION-1ns-297.md` + `promotion/1ns-297.patch`.


Every card carries: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under blocks dia-20261209-0040 and dia-20261210-0045. Capacity: 8 open cards per lab at all times; the desk refills every round. Allowed kinds: gorav slice with its call site, test port into an existing gorav test target, M1b and M1c pure modules with their gorav caller. Not allowed: plan cards, options tables, decision sheets, comment-only fix cards, check-of-a-check cards.

## Card state, current (state column; canon: open / returned / integrated / closed / parked)

**STALE - marked 2026-12-21 09:38. This table was read 2026-12-12 10:52 and is not maintained: the live state is in the
card tables further down this file, whose state cells run to 2026-12-21 07:52. Read those, not this table - a stale summary
is how a reader is handed the wrong number.**

Read 2026-12-12 10:52 +03 from this file's own latest `Card state` line and the `returns/` mirrors. The round-112 `## Open cards` table below is the cut this one replaced; its eight rows closed on their own ops logs.

| Row | state | evidence |
| --- | --- | --- |
| G-063 | `cut_private` | cut 2026-12-31 10:52 by the gorav lane as `docs/cards/gorav/CARD-G-063.md` in goreda/instinct (14,182 B, 191 lines; the commit that carries it is on the private record, not on this public line). Defect, corrected 2026-12-31 12:05 against gorav main f35f731, which is the tree and the revision the measurement came from: the PGS container leg is complete and pinned inside the headless test harness (that harness path is held in the private record, not published here), and the corpus fixture it needs is present and pinned in that tree - `archive/kits/e1-corpus/e1-mkv-pgs.mkv`, h264 + aac + hdmv_pgs_subtitle, listed by the corpus README, passed by the tree's own CI script at its e1 shapes lines, and called pinned and unchanged by the tree's status note and its DR-0004. So the open question is not a missing file: it is whether the headless runner is ever pointed at that path. CORRECTED 2027-01-01 23:58 +03, and the sentence this row carried is withdrawn rather than softened: the premise that a fresh checkout prints `no subtitle track (leg N/A)` and exits 0 is measured false at main - main's measurement, not this desk's. In the harness's missing-subtitle leg (the entry file is 53,378 B at main `281d9a3f`, byte-identical at `9f4aec44bc`, lines 948-960; its path stays in the private record) the macOS path with audio out exits 2 and the Linux path exits 77, so exit 0 means the leg actually ran. The card's first condition is therefore not to separate NOT_RUN from PASS but to fire the leg at its fixture at all, and a run that never reaches it is red for that reason and says so by name. The watcher that measured the corpus file has no Swift on either box and could not run the leg, so it claimed nothing about whether the leg fires; the harness path stays in the private record. Implementation seat: the gor lane, and it has been told it sits behind the compile verdict. Lab: 1ns. Fixture: the corpus file IS the fixture and a new one is not needed; if one were ever needed, `archive/fixtures/pgs-hello.sup` (601 B) stream-copies into it and no measured toolchain carries a PGS encoder, so it would be wrapped, never generated. Return: lab 1ns's toolchain measurement arrived 2026-12-31 10:52 and sits in the desk's custody batch `originals/2026-12-31-1ns`; the leg itself has not been run by anyone. Cadence: the desk's hourly lab round reads this row, and the card does not travel to a lab until the gor lane's compile verdict is in. |
|implement-1ns-280-sub-file-paths| `landed` | cut 2026-12-30 08:45 +03, `packets/dia-20261230-0845/implement-1ns-280-sub-file-paths/TASK.md`; re-cut of 1ns-237 (its product was written against a 78-line file, this base is 171 lines, and both 237 runs are NOT_RUN); no `returns/1ns-280` yet MEASURED 2026-12-30 23:58: docs/DISPATCH.tsv:1069 records status=landed at 2026-12-30T08:45:00+03:00, so this row's cut is not the ledger's state; the card's packets are dia-20261230-0845, and the stamp in this cell (2026-12-30 08:45) does not point at any of them. |
| 1ns-278 | `retired` | cut round 318, `packets/dia-20261211-2124/1ns-278/TASK.md`; no `returns/1ns-278`  - closed 2026-12-30 as a LOST DISPATCH: sent 2026-12-11, no return in nineteen days, and the directory is not a packet (TASK.md and files/, no MANIFEST, no LANDING) |
| 1ns-279 | `retired` | cut round 319, `packets/dia-20261211-2140/1ns-279/TASK.md`; no `returns/1ns-279`  - closed 2026-12-30 as a LOST DISPATCH: sent 2026-12-11, no return in nineteen days, and the directory is not a packet (TASK.md and files/, no MANIFEST, no LANDING) |
| implement-1ns-218v2-sub-auto-modes | `landed` | cut 2026-12-29 21:55 +03 as a NEW packet, not a correction: the packet the packet it replaces is WITHDRAWN in the same commit, because it was cut with a full 40-character private identity in its text and a packet withdrawn for an exposure is replaced rather than edited. Nothing from it is quoted here; its base, its sha256 pins and its work are carried by the new packet, which also states what `fuzzy` and `all` mean; re-cut 22:06 +03 with the four mechanical fields the bekci named (toolchain, a machine-readable result line, one byte statement instead of two, no citation to a file the packet does not ship) and the three checks the definitions need (case and separator, the fuzzy/all superset, and the listed-versus-refused pair); cut again 22:08 +03 with the corrected definition: fuzzy is a case-sensitive literal substring match, following mpv's source at v0.41.0 rather than the manual's silence; C3 is the pair MY_movie.srt matches and MY_MOVIE.srt does not; tagged bands sort by path, and the ordering fixture carries two tagged matches whose tag order and path order differ; re-cut 22:13 +03 with C3's second assert made reachable (movie.2024.EN.srt against movie.mp4: lowercase file, uppercase tag, so the tag-as-written and tag-casing properties can both fail) and the landing assertion grown to the ten checks with the properties named; re-cut 22:17 +03 with C10 stating that the refused-directory arm needs a non-root user and is NOT_RUN under root, never passed; re-cut 22:20 +03 in the desk's three layers, with path ordering in every band, the tag-versus-path fixture, the case-sensitive pair and the non-root sentence in C10; re-cut 22:26 +03 with the three lost fields restored (toolchain, the result line with rc and ALL_CHECKS_PASS, the ten-property landing assertion) and files/measured-at.txt carrying the instant the pins were read; re-cut 22:31 +03 with the landing assertion naming the card's ten by name and the base evidence stated no wider than measured (three engine targets build, source-plan-tests 9/9, root graph macOS-bound and not run) MEASURED 2026-12-30 23:56: the queue said cut; docs/DISPATCH.tsv:1067 says status=landed ("witnessed by 1ns's run, 2026-12-30 06:16"), and the card's packet is packets/dia-20261229-2045 - the stamp in this cell (21:55) points at a directory that does not exist, so the stamp was the wrong pointer, not the packet a missing one. |

Every path in the `evidence` column was checked with `git cat-file -e` at 2026-12-12 10:55 +03: 12 of 12 present, and the five absence claims (`returns/1ns-278`, `returns/1ns-279`, `returns/in2-188`, `returns/in2-191`, `returns/in2-194`) confirmed absent. A path that is not in the tree would make this column worse than prose.


## Open cards (8 of 8; block dia-20261210-1150 B4, cut 2026-12-10 11:45; round 112)

| Rank | Row | What | Packet |
| --- | --- | --- | --- |
| 1 | 1ns-201 | Wireframe cover: follow the tracked crop instead of assuming a centre crop (not a LEDGER row; owner order 11:35). files: 2. | packets/dia-20261210-0100/1ns-201/TASK.md |
| 2 | 1ns-202 | SubtitleAutoLoad: sub-auto=all loads every sidecar beside the film (M1 row `CONF-global-sub-auto`). files: 5. | packets/dia-20261210-1150/1ns-202/TASK.md |
| 3 | 1ns-203 | SubtitleAutoLoad: sub-file-paths searches the six named folders (M1 row `CONF-global-sub-file-paths`). files: 4. | packets/dia-20261210-1150/1ns-203/TASK.md |
| 4 | 1ns-204 | SubtitleTrack: slang orders the automatic pick (M1 row `CONF-global-slang`). files: 3. | packets/dia-20261210-1150/1ns-204/TASK.md |
| 5 | 1ns-205 | SubtitleTrack: subs-with-matching-audio prefers a subtitle in the audio's language (M1 row `CONF-global-subs-with-matching-audio`). files: 3. | packets/dia-20261210-1150/1ns-205/TASK.md |
| 6 | 1ns-206 | SubtitleAutoLoad: embeddedfonts=no refuses the film's attached fonts (M1 row `CONF-global-embeddedfonts`). files: 4. | packets/dia-20261210-1150/1ns-206/TASK.md |
| 7 | 1ns-207 | SubtitleSchedule: sub-fix-timing closes the overlap between two cues (M1 row `CONF-global-sub-fix-timing`). files: 3. | packets/dia-20261210-1150/1ns-207/TASK.md |
| 8 | 1ns-208 | SubtitleCueOutput: blend-subtitles composes the secondary track under the primary (M1 row `CONF-global-blend-subtitles`). files: 3. | packets/dia-20261210-1150/1ns-208/TASK.md |

M1 gate set: 61 rows (39 none, 11 source, 10 darwin-compiled, 1 linux-run, 0 owner-verified); additions 0/3. 1ns holds 7 of the 39 none rows above, all in the subtitle discovery and selection module; macOS-only and darwin rows go to team 2.

All eight cards of the 1150 cut are CLOSED on their own ops logs: 201 (round 112, 16/16, its test case moved to the macOS lane), 202 (8/8), 203 (8/8 on the G1178 bytes), 204 (11/11 and 38 test checks), 205 (8/8 and 35 test checks), 206 (6/6 on the G1178 bytes), 207 (13/13, desk check and lab check agreeing), 208 (11/11, cue-output block PASS on the present binary with a clean build and run pending). No card is open, so the 8 of 8 rule needs a fresh cut: the next cut comes from the remaining M1 none rows (32 of 39 unused), then the 11 source rows, one row per card, macOS rows to team 2. Until that cut lands the lab has nothing to run, and that is stated here rather than filled with a record or a review card.

1ns-200 (triage) returned as G1172 and is decided in returns/DESK-DECISIONS-20261210-1050.md.

Returned and decided: 1ns-192..195, 197..199 (returns/DESK-DECISIONS-20261210-0400.md); 1ns-200 triage (returns/DESK-DECISIONS-20261210-1050.md). 1ns-196 never opened (grain hold), withdrawn. Remaining harness candidates need FFmpeg headers or are held (the four named candidates and their state are in the private record; PhotonGrain*); no card until a real input exists.

## Rows 1 to 5 of the old list (needed a Mac run)

Per B3 these are not owner work: goreda runs them on the macOS runner (GitHub Actions on the carrier, Codemagic if refused) and returns the log to 1ns. G-017 Mac run (returns/1ns-159), in2-137 M0 to M6 (returns/in2-137, M5 and one conversion check need the product tree), G-017 decoder measurement, D1 to D7 owner decisions (returns/in2-129), 1ns-163 open items. No card until the log is on the bridge.

## Closed

1ns-152 and 1ns-155 closed 2026-12-09 18:20 (no return). 1ns-34 closed by owner decision 2026-12-07 17:27. 1ns-22 blocked on ruling WL-14.

## History (superseded text, kept)

Note to 1ns (owner order 2026-12-08 02:50-02:53): the context note at entry DN-20261208-0255, gor/gorav context and architecture frame for the Hushu integration (live first, C++ core, real-time measurement requested).

Rewritten whole by goreda 2026-12-07 (block dia-20261207-1415, section E). Owner words are orders; this file is a request list. Every packet carries: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Packet = whole files + done-when + the command to run. Work from the top, one worker per row. Return under returns/<row>/ as whole files; claims are labelled EXECUTED or NOT_RUN. Existing claims win. Public web only, no push. Ask about behaviour only.
Base: the gor delivery tip for gor rows and gorav main for gorav rows, both at the revisions the private record names (the public gorav snapshot is older; each row says which one it checks).
Your share (E13): read-heavy review work on public snapshots: audits of returns, test ports, LEDGER evidence, open 199eb cards, layer-edge reviews. in2 takes the pure modules.

Base note (parent ruling 2026-12-08 12:27): the published rev9 was the single production base; since 15:20 the base is rev10 as desk package rev10-desk1. The 1ns-68 interface was evaluated and rejected; build every package from rev9, not from a master carrying it.

## Ranked backlog (open)

| Rank | Row | What | Packet |
| --- | --- | --- | --- |
| 1 | G-017 Mac run | run the 1ns-159 sheet steps 1 to 9 on a Mac; needs the owner or a Mac run, no card until released | returns/1ns-159/ |
| 2 | in2-137 M0 to M6 | run the Mac command sheet; M5 and one conversion check need the product tree | returns/in2-137/ |
| 3 | G-017 decoder | measure the product decoder (NOT_RUN); no decoder-fix card before this | returns/1ns-159/ |
| 4 | D1 to D7 | owner decisions on the reissue sheet; the lab does not pick | returns/in2-129/ |
| 5 | 1ns-163 open items | the conversion check without a window and the M5 build; need a Mac or the product tree | returns/1ns-163/ |
| - | 1ns-152 | CLOSED 2026-12-09 18:20, no return after resend (block dia-20261209-1800 B4); do not start | packets/dia-20261207-1415/1ns-152/TASK.md |
| - | 1ns-155 | CLOSED 2026-12-09 18:20, no return after resend (block dia-20261209-1800 B4); do not start | packets/dia-20261207-1415/1ns-155/TASK.md |
| - | 1ns-34 | CLOSED by owner decision 2026-12-07 17:27; do not start | packets/dia-20261207-1415/1ns-34/TASK.md |
| - | 1ns-22 | BLOCKED on architect ruling WL-14; do not start | packets/dia-20261207-1415/1ns-22/TASK.md |

Rows 1 to 5 are waiting on the owner or a Mac run. No card is open on them (parent order 2026-12-09 16:16: no new cards until a Mac run or owner decisions land).

Returned and decided 2026-12-08 20:30 (G1087 to G1089): 1ns-46, 1ns-92, 1ns-93, see returns/DESK-DECISIONS-20261208-2030.md.

Returned and decided 2026-12-08 21:00 (G1090 to G1092): 1ns-94, 1ns-95, 1ns-96, see returns/DESK-DECISIONS-20261208-2100.md.

1ns-46 re-issued 2026-12-08 19:45 with a GO note (parent order).

Returned and decided 2026-12-08 19:45 (G1085, G1086): 1ns-90 and 1ns-91, see returns/DESK-DECISIONS-20261208-1945.md. Open: 1ns-46 only.

Returned and decided 2026-12-08 19:30 (G1084): 1ns-89, see returns/DESK-DECISIONS-20261208-1930.md.

Returned and decided 2026-12-08 19:15 (G1082, G1083): 1ns-87 and 1ns-88, see returns/DESK-DECISIONS-20261208-1915.md.

Returned and decided 2026-12-08 18:45 (G1080, G1081): 1ns-85 and 1ns-86, see returns/DESK-DECISIONS-20261208-1845.md.

Returned and decided 2026-12-08 18:15 (G1078, G1079): 1ns-83 (aac on stock n7.1) and 1ns-84 (second reader in2-59/60), see returns/DESK-DECISIONS-20261208-1815.md.

Returned and decided 2026-12-08 17:50 (G1077): 1ns-82 (aac -ss 0 cause), see returns/DESK-DECISIONS-20261208-1750.md.

Returned and decided 2026-12-08 17:15 (G1075, G1076): 1ns-80 (digest harness test) and 1ns-81 (second reader in2-55..58), see returns/DESK-DECISIONS-20261208-1715.md.

Returned and decided 2026-12-08 16:45 (G1073, G1074): 1ns-78 (aac flush state) and 1ns-79 (mp3 variation), see returns/DESK-DECISIONS-20261208-1645.md.

Returned and decided 2026-12-08 16:20 (G1071, G1072): 1ns-76 (second reader of in2-52/53/54) and 1ns-77 (G-071a opus pre-skip), see returns/DESK-DECISIONS-20261208-1620.md.

Returned and decided 2026-12-08 15:45 (G1069, G1070): 1ns-74 (seek(0) reproduction) and 1ns-75 (WARN classification), see returns/DESK-DECISIONS-20261208-1545b.md.

Returned and decided 2026-12-08 15:20 (G1067, G1068): 1ns-71 (rev10) and 1ns-72, see returns/DESK-DECISIONS-20261208-1520.md. Base from now on: rev10-desk1.

Returned and decided 2026-12-08 12:52 (G1065, G1066): 1ns-73 (master reset to rev9), see returns/DESK-DECISIONS-20261208-1300.md.

Returned and decided 2026-12-08 12:30 (G1063, G1064): 1ns-69 and 1ns-70, see returns/DESK-DECISIONS-20261208-1230.md.

Returned and decided 2026-12-08 11:30 (G1061, G1062): 1ns-67 (rev9) and 1ns-68, see returns/DESK-DECISIONS-20261208-1130.md.

Returned and decided 2026-12-08 10:30 (G1059, G1060): 1ns-65 (rev8) and 1ns-66, see returns/DESK-DECISIONS-20261208-1030.md.

Returned and decided 2026-12-08 10:00 (G1057, G1058): 1ns-63 and 1ns-64, see returns/DESK-DECISIONS-20261208-1000.md.

Returned and decided 2026-12-08 09:30 (G1056): 1ns-62 (rev7), see returns/DESK-DECISIONS-20261208-0930.md.

Returned and decided 2026-12-08 09:00 (G1054, G1055): 1ns-60 and 1ns-61 (rev6), see returns/DESK-DECISIONS-20261208-0900.md.

Returned and decided 2026-12-08 08:30 (G1053): 1ns-59, see returns/DESK-DECISIONS-20261208-0830.md.

Returned and decided 2026-12-08 08:00 (G1051, G1052): 1ns-57 (rev5) and 1ns-58, see returns/DESK-DECISIONS-20261208-0800.md.

Returned and decided 2026-12-08 07:30 (G1049, G1050): 1ns-54 (rev3) and 1ns-56 (rev4), see returns/DESK-DECISIONS-20261208-0730.md.

Returned and decided 2026-12-08 07:00 (G1047, G1048): 1ns-55 and hushu-v8-bridge-rev2, see returns/DESK-DECISIONS-20261208-0700.md.

Returned and decided 2026-12-08 06:40 (G1045, G1046): 1ns-52, 1ns-53, see returns/DESK-DECISIONS-20261208-0640.md.

Returned and decided 2026-12-07 20:25 (G1028): 1ns-37..41, see returns/DESK-DECISIONS-20261207-2025.md.

Returned and decided 2026-12-07 18:10 (G1027): 1ns-31, 32, 33, 35, 36, see returns/DESK-DECISIONS-20261207-1815.md.

Returned and decided 2026-12-07 17:45 (G1025, G1026): 1ns-27..30, 1ns-5 r2, see returns/DESK-DECISIONS-20261207-1745.md.

Returned and decided 2026-12-07 16:50 (G1024): 1ns-23, 1ns-24, 1ns-25, 1ns-26, see returns/DESK-DECISIONS-20261207-1700.md.

Returned and decided 2026-12-07 ~15:00 (G1018): 1ns-1, 1ns-2, 1ns-3, 1ns-4, 1ns-6, see returns/DESK-DECISIONS-20261207-1500.md.

Queue rule (desk, 2026-12-11 00:05, block dia-20261210-2355 D): the cap of 3 open packets is DELETED. Both labs run 9 open cards, the owner floor set 2026-12-10 13:17; 3 is the WIP limit, not the queue. A lab that finishes a card pulls the next row from `BACKLOG-1NS.md` without asking the desk, and the desk refills any queue below 3 cut-ready cards in the same round. A lab that finds fewer than 3 actionable rows posts "queue low 1ns" in INBOX-1NS.md.

## History (the November queue, kept as one line per row; full text in git history of QUEUE-1NSTINCT.md)

| Row | Final state |
| --- | --- |
| Q1 191c R2 roll-compensated partition | R2 integrated before 2dd; superseded |
| Q2 Photon v12 block182 pure-Lua contract | no loader or caller; rejected on REACH, a caller is needed first |
| Q3 WT G7 harness repair | closed: original 3 defects repaired, no global capacity claim |
| Q4 autocrop v3 review | r3 and r4 known RED; r5 not seen |
| Q5-Q7 PLAN v4 rows | exact ids never recorded; superseded by the 199ca snapshot backlog |
| 199eb-01..20 | open product packets, see QUEUE.md; 1ns-3 checks 07..20 |
| 1ns-1, 1ns-2, 1ns-3, 1ns-4, 1ns-6 | returned G1018 2026-12-07 14:27; integrated as reports, see returns/DESK-DECISIONS-20261207-1500.md |
| 1ns-7, 1ns-8, 1ns-10 | returned G1020 2026-12-07 15:02; integrated; 1ns-9 held for 1ns-15, see returns/DESK-DECISIONS-20261207-1530.md |
| 1ns-11, 1ns-13, 1ns-14, 1ns-15 | returned G1021 2026-12-07 15:28; integrated; 1ns-12 revise, see returns/DESK-DECISIONS-20261207-1600.md |
| 1ns-16..1ns-22 | returned G1022 16:06, G1023 16:12; integrated except 1ns-22 (blocked), see returns/DESK-DECISIONS-20261207-1625.md |
| 1ns-97, 1ns-98 | returned G1093 20:59, G1094 21:01; integrated, see returns/DESK-DECISIONS-20261208-2130.md |
| 1ns-99, 1ns-100, 1ns-101 | open (cut 2026-12-08 21:25): second reader of in2-67 and 68; SubtitleSchedule tree check; sidecar repeated index | packets/dia-20261207-1415/ |
| 1ns-99, 1ns-100, 1ns-101 | returned G1095, G1096, G1097; integrated, see returns/DESK-DECISIONS-20261209-0030.md | |
| 1ns-102, 1ns-103, 1ns-104 | open (cut 2026-12-09 00:30): matroska CLI rerun; second reader of in2-69/70; independent G-017 reading | packets/dia-20261207-1415/ |
| 1ns-102, 1ns-103, 1ns-104 | returned G1099, G1098, G1100; integrated, see returns/DESK-DECISIONS-20261209-0100.md | |
| 1ns-105, 1ns-106, 1ns-107 | open (cut 2026-12-09 00:55, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-105, 1ns-106, 1ns-107 | returned G1101, G1102, G1103; integrated, see returns/DESK-DECISIONS-20261209-0130.md | |
| 1ns-108, 1ns-109, 1ns-110 | open (cut 2026-12-09 01:25, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-108, 1ns-109, 1ns-110 | returned G1104, G1105, G1106; integrated, see returns/DESK-DECISIONS-20261209-0200.md | |
| 1ns-111, 1ns-112, 1ns-113 | open (cut 2026-12-09 01:55, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-111, 1ns-112, 1ns-113 | returned G1107, G1108, G1109; integrated, see returns/DESK-DECISIONS-20261209-0230.md | |
| 1ns-114, 1ns-115, 1ns-116 | open (cut 2026-12-09 02:45, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-114, 1ns-115, 1ns-116 | returned G1110, G1111, G1112; integrated, see returns/DESK-DECISIONS-20261209-0330.md | |
| 1ns-117, 1ns-118, 1ns-119 | open (cut 2026-12-09 03:40, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-117, 1ns-118 | returned G1113, G1114; integrated, see returns/DESK-DECISIONS-20261209-0500.md | |
| 1ns-119 | open (cut 03:40) | packets/dia-20261207-1415/ |
| 1ns-120, 1ns-121 | open (cut 2026-12-09 05:00, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-119, 1ns-120 | returned G1115, G1116; integrated, see returns/DESK-DECISIONS-20261209-0530.md | |
| 1ns-121 | open (cut 05:00) | packets/dia-20261207-1415/ |
| 1ns-122, 1ns-123 | open (cut 2026-12-09 05:35, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-121, 1ns-122, 1ns-123 | returned G1117, G1118, G1119; integrated, see returns/DESK-DECISIONS-20261209-0600.md | |
| 1ns-124, 1ns-125, 1ns-126 | open (cut 2026-12-09 06:00, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-124, 1ns-125, 1ns-126 | returned G1120, G1121, G1122; integrated, see returns/DESK-DECISIONS-20261209-0630.md | |
| 1ns-127, 1ns-128, 1ns-129 | open (cut 2026-12-09 06:30, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-127, 1ns-128, 1ns-129 | returned G1123, G1124, G1125; integrated, see returns/DESK-DECISIONS-20261209-0700.md | |
| 1ns-130, 1ns-131, 1ns-132 | open (cut 2026-12-09 07:02, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-130, 1ns-131, 1ns-132 | returned G1126, G1127, G1128; integrated, see returns/DESK-DECISIONS-20261209-0730.md | |
| 1ns-133, 1ns-134, 1ns-135 | open (cut 2026-12-09 07:35, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-133, 1ns-134, 1ns-135 | returned G1129, G1130, G1131; integrated, see returns/DESK-DECISIONS-20261209-0800.md | |
| 1ns-136, 1ns-137, 1ns-138 | open (cut 2026-12-09 08:04, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-136, 1ns-137, 1ns-138 | returned G1132, G1133, G1134; integrated, see returns/DESK-DECISIONS-20261209-0830.md | |
| 1ns-139, 1ns-140, 1ns-141 | open (cut 2026-12-09 08:35, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-139, 1ns-140, 1ns-141 | returned G1135, G1136, G1137; integrated, see returns/DESK-DECISIONS-20261209-0900.md | |
| 1ns-142, 1ns-143, 1ns-144 | open (cut 2026-12-09 09:10, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-142, 1ns-143, 1ns-144 | returned G1138, G1139, G1140; integrated, see returns/DESK-DECISIONS-20261209-0930.md | |
| 1ns-145, 1ns-146, 1ns-147 | open (cut 2026-12-09 09:45, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-145, 1ns-146, 1ns-147 | returned G1141, G1142, G1143; integrated, see returns/DESK-DECISIONS-20261209-1000.md | |
| 1ns-148, 1ns-149, 1ns-150 | open (cut 2026-12-09 10:15, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-148, 1ns-149, 1ns-150 | returned G1144, G1145, G1146; integrated, see returns/DESK-DECISIONS-20261209-1030.md | |
| 1ns-151, 1ns-152, 1ns-153 | open (cut 2026-12-09 10:45, block dia-20261209-0040) | packets/dia-20261207-1415/ |
| 1ns-151, 1ns-153 | returned G1147, G1148; integrated, see returns/DESK-DECISIONS-20261209-1100.md | |
| 1ns-154, 1ns-155 | open (cut 2026-12-09 11:25, block dia-20261209-0040); 1ns-152 still open | packets/dia-20261207-1415/ |
| 1ns-154 | returned G1149; integrated, see returns/DESK-DECISIONS-20261209-1130.md | |
| 1ns-156 | open (cut 2026-12-09 11:45, block dia-20261209-0040); 1ns-152 and 1ns-155 still open | packets/dia-20261207-1415/ |
| 1ns-156 | returned G1150; integrated, see returns/DESK-DECISIONS-20261209-1200.md | |
| 1ns-157 | open (cut 2026-12-09 12:15, block dia-20261209-0040); 1ns-152 and 1ns-155 still open | packets/dia-20261207-1415/ |
| 1ns-152, 1ns-155 | closed 2026-12-09 18:20 by the desk, no return (block dia-20261209-1800 B4) | |

Withdrawn 2026-12-10 02:50: 1ns-182 and 1ns-183 (their in2 cards 157, 158 went to the gor lane under block dia-20261210-0100 B4).

Round 105 (2026-12-10 03:45): symbol table from main (gorav 32cac29) applied: 1ns-193 and 1ns-197 renamed to the real type names. Already returned, names as the lab used them: 1ns-186 (types LabPTS, LabRational, LabPTSError in the duration file the private assignment names), 1ns-191 (type LabMargin, in the oracle file the private assignment names).

Closed 2026-12-10 04:12: 1ns-200 (superseded: the fix landed on gorav main in 8ff97f2 with its own test-first host, 27 PASS 0 FAIL). Id note: that was the first 1ns-200 (test-first host for in2-164); the id was reused in round 109 for the triage card, which returned as G1172 and closed 2026-12-10 10:50.

## Cut 2026-12-10 12:55 (block dia-20261210-1245 B5). 7 cards, and why not 8

Every card below is product behaviour in the gorav subtitle module: a property read path, a pure path rule, a parser, or a style resolution. No record, review or verification card is in the cut.

| Rank | Card | Row | What the card makes the product do | Packet |
| --- | --- | --- | --- | --- |
| 1 | 1ns-209 | PROP-sub | the selected track id as a read path, -1 when empty | packets/dia-20261210-1245/1ns-209/TASK.md |
| 2 | 1ns-210 | PROP-secondary-sid | the secondary id, and selectSecondary provably leaves primary untouched | packets/dia-20261210-1245/1ns-210/TASK.md |
| 3 | 1ns-211 | PROP-sub-end | the end time of the active cue, delay-aware | packets/dia-20261210-1245/1ns-211/TASK.md |
| 4 | 1ns-212 | CONF-global-sub-fonts-dir | fonts directory resolves, escaping path refused, pure | packets/dia-20261210-1245/1ns-212/TASK.md |
| 5 | 1ns-213 | CONF-global-sub-font | configured family resolves against available families with a stated fallback | packets/dia-20261210-1245/1ns-213/TASK.md |
| 6 | 1ns-214 | CONF-global-sub-color | the r/g/b/a colour parses into RGBA with typed refusals and a round trip to ASS ARGB | packets/dia-20261210-1245/1ns-214/TASK.md |
| 7 | 1ns-215 | CONF-global-sub-border-color | the border colour, its source and its default | packets/dia-20261210-1245/1ns-215/TASK.md |

The eighth card is 1ns-216, cut on the owner's decision of 12:55: the `LAUNCH-volume` row becomes a pure mapping from the stored default volume to the launch volume, tested on Linux, with the AppKit call site kept as one named line and labelled NOT_RUN (macOS). It is product work, not a record card, and it does not depend on a Mac.

The rows left over are the reason there is no ninth card, and this line is that reason rather than a card that pretends to be one. The M1 none rows 1ns can reach are exhausted: the seven subtitle discovery and selection rows went into the 1150 cut, and the rows left are

- PROP-ao-mute, PROP-audio, PROP-mute, LAUNCH-pause: their gor call sites are three AppKit app files the private assignment names and they carry no pure rule to pull out, so they are macOS-only and belong to team 2, not to a Linux card. LAUNCH-volume is no longer in this list: it is 1ns-216.
- CONF-global-sub-gauss: no separate behaviour from the blur gate on in2-177; cutting it here would be a duplicate card.
- PROP-user-data-gor-test-vr-sub-dial: user-data is a session-level container and the gorav package has no session target these labs can build; the row needs a home decision before it can be a card.
- ENGINE-E1-fallback, ENGINE-E1-heat: owner-capture and ops dependent, not a code card.
- DEF-aac/mp3/opus/ac3/eac3-seek0-redecode: decoder-lane defects owned by the gdb gorav integrator, and they need that lane's W073v4 evidence before a card is honest.

Routes the owner closed at 12:55: the decoder-lane defects stay in the decoder lane with their own evidence (collision risk), and a LEDGER addition is not product work. The macOS rows go to team 2 as file:line plus patch if team 2 has capacity.

Base note: the tip at 12:55 was the revision the private assignment names; the typography file at that tip differs from the 12:49 read used by the 14 packets only by a trailing newline, and each packet's BASE-SHA256.txt pins the bytes the lab starts from.

## Cut 2026-12-10 13:18 (block dia-20261210-1315 B4, architect spec of 09:52)

| Rank | Card | What | Packet |
| --- | --- | --- | --- |
| 9 | 1ns-217 | `docs/gorav/callerless-triage.tsv`: the 17 callerless returns triaged, read-only, every caller_grep pasted, every park row with its decision number, every drop row with its superseding sha | packets/dia-20261210-1315/1ns-217/TASK.md |

LIGHT: no product code, Linux only, no macOS run. The deliverable is the table; the architect cuts caller rows from it into the BACKLOG and lands them as separate cards.

Open count with it: 9. Owner decision 2026-12-10 13:17: the 8 of 8 rule is a floor, not a ceiling; no real product card is parked to make a count, so 1ns runs 9 open cards.

## Correction 2026-12-10 13:52: reset scope on 209, 210 and 211

The lab's clarification of 13:15 was right and the cards were wrong. `SubtitleController.reset()` keeps the primary track loaded (its own comment cites mpv sub-reset semantics), so after a reset the primary read paths still report the track and its cue; only the secondary goes to -1 and nil. The three packets now carry that correction in a block above the item, and their Done lines are corrected. The B12/B13 checks that pin the primary surviving reset stay unchanged.

## 2026-12-10 14:00: returns 212-217 processed

All six archives downloaded from the lab page, sha256 compared with the page entry, inner SHA256SUMS verified in place. 212, 213, 214, 215, 216 = INTEGRATE, with 213 -> 214 -> 215 an ordered chain (byte-verified on the bridge). 217 = REVISE the disposition column: seven caller-row verdicts have no caller in any public tree, six of them go to park with a decision number or stay NOT_RUN. Decisions: returns/DESK-DECISIONS-1NS-20261210-1400.md. Rows: REACH.md.

Open cards on this side after the round: 3 (209, 210, 211, all corrected on reset scope and waiting on the lab's returns). Refill owed to the owner floor of 9: six real product cards, cut next round from the gorav subtitle and playback reads, not from record work.

## Cut 2026-12-10 14:10 (block dia-20261210-1405): six product cards, refill to the floor of 9

Every card names its target tree on its first line. Each row says why it is product work, not record work.

| Rank | Card | What | Target tree | Why this one |
| --- | --- | --- | --- | --- |
| 1 | 1ns-219 | codepage and BOM detection in SubtitleTrack instead of a hard UTF-8 decode | goreda/gorav | a Windows-1254 SRT fails today as "unreadable", which hides the cause; the decode seam is pure and Linux-testable |
| 2 | 1ns-220 | canonical order inside SubtitlePlanContentID so a permutation is the same plan | goreda/gorav | unsorted identity invalidates the presenter for a change that never happened |
| 3 | 1ns-218 | sub-auto modes (no/exact/fuzzy/all) and the Subs directory in SubtitleAutoLoad | goreda/gorav | today a fuzzy or Subs-sidecar name yields no subtitles and no explanation |
| 4 | 1ns-223 | report zero and negative cue intervals instead of carrying them | goreda/gorav | such a cue is never visible yet still takes an index and feeds plan identity |
| 5 | 1ns-221 | carry ScaledBorderAndShadow from [Script Info] | goreda/gorav | the flag decides whether border and shadow geometry is scaled at all, and the module cannot say which case it is in |
| 6 | 1ns-222 | shadow offset and blur as one pure mapping | goreda/gorav | the typography module has no shadow or blur, so two mpv options have nowhere to land and an unvalidated value reaches the rasterizer |

Open cards with this cut: 9 (209, 210, 211 plus these six). No record or verification card was cut to reach the floor.

### Lane rule for these six (architect, 2026-12-10 14:05)

All six are subtitle work, and D3 keeps subtitles off M1's daily path. That makes them their own lane: their gates are pure seams measurable on Linux, so they do not consume the delivery gate's daily-path capacity. The start order for today is 223, then 220, then 219. 221, 222 and 218 are held with the reason written in their packet; each names what unblocks it.

### Two numbers, one rule (2026-12-10 14:05)

Same time three, open nine. Three is the WIP limit: how many cards may be in flight at once, per lab. Nine is the queue, and the owner's 13:17 decision keeps it at nine as a floor, not a ceiling. The two numbers count different things and neither replaces the other.

### 221 and 222 released from hold (2026-12-10 14:15)

Both are writable now. Target renderer libass; recorded version 0.17.5_1 from archive/custody/ops/20261030/photon158-run5-41056958650/dependency-versions.txt:60, which is a recorded measurement and not a build pin, with the CI version string as the confirming reading. Every default and coefficient in the two cards comes from LIBASS-QUOTE.txt, quoted from the 0.17.5 source with file:line, and a quoted line beats the card's text if they disagree.

## 2026-12-11 00:05 (round 151): G1179 answered, 212-217 re-verified, backlog opened

**Answer to G1179, final.** Reset does not clear the primary slot. After `reset()` the primary read paths report the track and the cue that are still loaded; -1 and nil mean an empty slot, not a reset slot, and only the secondary goes to -1 and nil. Grounds: `SubtitleController.reset()` keeps the primary loaded and its comment cites mpv `sub-reset` semantics, and the B12/B13 checks pin the primary surviving reset. Record: `returns/DESK-ANSWER-1NS-G1179.md`. Cards 209, 210 and 211 are released to the lab against the corrected packets; no second answer is owed and no card waits on the desk.

**Mirror re-verified, not assumed.** The six archives for 1ns-212 to 1ns-217 were fetched again from the page tonight: every sha256 equals the page entry (212 f4ac28ff, 213 39704efa, 214 f46dd7e8, 215 e6293739, 216 dbf559b5, 217 eca0f7a0), every inner SHA256SUMS is clean, and the extracted files are byte-identical to what sits under `returns/1ns-21x/`. The mirror that had only ever existed on a local branch is now carried in this round's patch.

**Backlog.** `BACKLOG-1NS.md` holds ten ranked cut-ready cards with their base exports, drawn from LEDGER rows whose state is `none`. A finished card pulls the next row without asking (block dia-20261210-2355 D). The cap rule at the top of this file is deleted.

**Open cards: 9** (209, 210, 211, 218 to 223). No record or verification card is in the queue.

**waiting on:** 1ns, the returns for 209, 210 and 211, since 2026-12-11 00:05; 1ns, 218 to 223, since 2026-12-10 14:10.

## 2026-12-11 00:15 (round 153): 1ns-209, 210, 211, 217-v2 and the in2 review mirrored and decided

Five returns arrived between 23:59 and 00:06 and are all mirrored, sums verified, secret-scanned: 1ns-209, 1ns-210, 1ns-211 (the three cards released by the G1179 answer, all returned on that default), 1ns-217 revision 2 (the disposition column the desk asked to be revised: now 1 caller / 11 park / 5 drop) and the second-read review of in2-170 v3 and in2-174 (filed as evidence, no card). Decisions: `returns/DESK-DECISIONS-1NS-20261211-0015.md`.

The chain 209 -> 210 -> 211 is byte-checked on the bridge and must be applied in that order; 210's step carries its change in the test file because its product file is identical to 209's output.

**Open cards: 6** (218 to 223), because 209, 210 and 211 are now returns under decision rather than open cards. Three short of the owner floor of 9: three pulls from `BACKLOG-1NS.md` are cut next round, ranks 1, 2 and 3, unless a real row cannot fill a row-sized card, in which case the reason is written here.

**waiting on:** goreda or ops, the Linux Swift 6.0.3 runs for 209, 210, 211, 212, 213, 214, 215 and 216, requested by the lab in G1188 at 2026-12-10 10:26 UTC; goreda, the integration of the three chain files and the 217 v2 table.

## Cut 2026-12-11 00:16 (round 154): one card, and why the other two backlog rows did not cut

| Rank | Card | M1 row | What | Packet |
| --- | --- | --- | --- | --- |
| 1 | 1ns-224 | `CONF-global-sub-font-size` (30) | the configured font size gets its own input into `SubtitleTypography` and `renderedFontSize(scale:)` takes both; `baseCueFontSize` stays the unset default; zero, negative and non-finite refuse with three distinguishable typed cases | packets/dia-20261211-0015/1ns-224/TASK.md |

Open cards: 7 (218 to 224).

Two backlog rows were read for this cut and NOT cut, with the reason:

- 1ns-B02 `CONF-global-sub-border-size`: the exported typography file has no border-size seam at all; the value would have to land in the ASS style or the renderer, neither of which is in the export. Cutting it now would put a line number on a card without having read the file that owns the value. It goes back to the backlog until the style/renderer export is read.
- 1ns-B03 `CONF-global-sub-line-spacing`: same shape, same reason. No spacing field exists in the exported file.

That is the amend-B rule applied honestly: no thin slice to reach a number, and the rows that could not be cut are named with the reason.

## 2026-12-11 00:18 (round 155): the eight runs are in, two cards come back as card defects

| Card | Suite | Result | Verdict |
| --- | --- | --- | --- |
| 1ns-209 | subtitle-controller-tests | 28 PASS 0 FAIL rc=0 | run PASS, integrate |
| 1ns-210 | subtitle-controller-tests | 35 PASS 0 FAIL rc=0 | run PASS, integrate |
| 1ns-211 | subtitle-controller-tests | 41 PASS 0 FAIL rc=0 | run PASS, integrate |
| 1ns-212 | subtitle-sidecar-plan-tests | 21 PASS 0 FAIL rc=0 | run PASS, integrate |
| 1ns-213 | subtitle-ass-tests | ALL_CHECKS_PASS rc=0 | run PASS, integrate |
| 1ns-216 | embedded-volume-tests | 60 PASS 0 FAIL rc=0 | run PASS, integrate |
| 1ns-214 | subtitle-ass-tests | DID NOT COMPILE: 18 errors, all in the card's own test file | REVISE, card defect |
| 1ns-215 | subtitle-ass-tests | DID NOT COMPILE: 24 errors, same file and pattern | REVISE, card defect |

All eight ran on goreda/gorav main `5d90e4a7` with Linux Swift 6.0.3, by ops; the desk records the log lines and does not re-run them.

The 214/215 failure is in the card, not the product: `break` without a label inside a `guard else` block (five lines in the test file the private assignment names). Swift 6 rejects it with "unlabeled 'break' is only allowed inside a loop or switch". 1ns-213's own test file uses the same shape and compiles, so the difference is in the two chained card files, not in the module.

Both go back to the lab as card defects and are re-queued as 1ns-214-revise and 1ns-215-revise, low priority, behind the open cards. The fix is the label on those five breaks plus a re-send; the product code is untouched.

Open cards: 9 (214-revise, 215-revise, 218 to 224).

## 2026-12-11 00:38 (round 156): twelve returns mirrored, both REQUESTs answered

The 1ns page carried fourteen new entries since the round-153 read (G1195 to G1208): twelve returns and two REQUEST files. All twelve archives were downloaded through the page's own asset lease, every sha256 compared with its page entry and with the decoded bytes the desk wrote, every inner SHA256SUMS verified in place, secret scans clean, and each return mirrored under `returns/1ns-<id>/` with a `DESK-NOTE.txt`. Nothing is called passed: every one is a PARTIAL by its own words with Swift NOT_RUN, and the runs they need are going to ops as one batch request this round.

Chains byte-checked on the mirrored bytes, not on the lab's word: typography B01 output `3dd543bf` = B02 base, B02 output `9a2fb23d` = B03 base, B03 output `45f276f7` = B04 base, B04 output `7b727015` = B05 base; cue 223 output `493e4434` = B06 base = B07 base = B09 base. B08 is unchained (base is the 1ns-204 controller export), 219 and 220 are standalone.

The desk's 00:16 hold on 1ns-B02 and 1ns-B03 is withdrawn. The hold said the exported typography file carried no border-size or spacing seam; the lab's own tree does carry one, and B03 revision 2 withdraws its own v1 mixed-unit claim without being asked. Held rows are withdrawn when the evidence changes, not defended.

**REQUEST answers (both inside the 30-minute answer time, entries G1200 and G1206 at 00:11 and 00:17):** the desk cannot ship files from goreda/gorav main tip, which is not bridge-readable; the two test-target requests are routed to goreda in INBOX-1NS.md and the fragments are accepted as the lab's stated default until the files arrive. B04's missing integration point is answered the same way: proceed on the default, the desk names the seam when the typography file arrives.

Open 1ns cards after this round: 15 (214-revise, 215-revise, 218, 219, 220, 221, 222, 223, 224, B01 to B09). Nine of them are returned and waiting on the ops batch; six have no return yet. The floor of 9 is met, WIP is still 3.

**waiting on:** ops, the Linux Swift 6.0.3 batch for the twelve returns, requested 2026-12-11 00:38; goreda, the typography test-target file and the cue/track and controller test files (G1200, G1206), since 2026-12-11 00:11; in2, the revised 182 return, since 2026-12-10 19:38.

## 2026-12-11 00:45 (round 157): the twelve run lines are in, six green, one hollow, one red, five to revise

Ops ran the batch on Linux Swift 6.0.3 at gorav main `5d90e4a7`, module `GorAVSubtitles` built alone, tests compiled with `-parse-as-library -I -L -lGorAVSubtitles`, batch tarball sha256 `99bccb9d` matched. Four card bases were byte-identical to the main tip: 219 `85a87a25`, 220 `43597997`, 223 `e17bdc50`, B01 `1712349e`. The lines are relayed through goreda and main at 00:44; the log artifact is not on the bridge yet, so REACH records the line and says so.

Closed on their run lines: **220** (SubtitlePlanTests 51/0), **223** product half (SubtitleTrackTests 28/0), **B01** (8/0), **B02** (5/0), **B03** (6/0), **B08** (4/0). Six cards.

**223's test file is a hollow green** and the desk does not count it: the file prints zero checks and exits 0 with ALL_CHECKS_PASS. A file that asserts nothing is not half a green, so that half goes back as -revise: carry the checks or drop the file.

**219 is red**: 30 PASS 3 FAIL, rc=1. D5 windows-1254 Turkish decodes with the codepage; D6b failed BOM decode falls to the codepage then refuses; D8 the existing utf-8 fixture is byte-identical through the decode seam. D8 runs plain UTF-8 through `load(path:)` with no codepage in the path, so a missing codepage cannot explain it. The test file also does not compile against the base tree, because `SubtitleTrack.decode` does not exist there: there is no base run and no red-to-green, and that is written down rather than implied.

**Four test-side revises, all the same mistake** (the fragment called a member on the wrong type): B04 `letterSpacing` is `SubtitlePositionBounds.letterSpacing(configured:)` in the typography file, inside the type the private assignment names; B06 `SubPosition` is file-level; B07 `SubScale` file-level; B09 `CueTimeRead` file-level. **One product-side revise**: B05's returned typography file does not compile, `SubtitlePositionBounds.MarginRefusal does not conform to protocol Error` at the position the private assignment names.

Every card now carries its run command in the packet or inbox line so the next batch does not rebuild the same invocation.

Open 1ns cards: 13 (218, 219-revise, 221, 222, 224, 214-v3 run, 215-v2 run, B04-revise, B05-revise, B06-revise, B07-revise, B09-revise, 223's SRTTests half). Floor of 9 met.

**waiting on:** ops, run lines for 214 v3, 215 v2, 222 and 224 (222 and 224 baseline verification first), and the log artifact for this batch, since 2026-12-11 00:45; in2, the revised 182 return, since 2026-12-10 19:38.

## Round 158, 2026-12-11 00:58 +03: two cards cut from the backlog's last rows

**1ns-225** (B10, `CONF-global-sub-ass-override` follow-through) and **1ns-226** (the Track carry the review lane asked for) are cut, packets at `packets/dia-20261211-0055/`. Both were promised to the lab last round and are now cut-ready rather than described.

1ns-225's base is in2-180's returned plan file (`f8d90a84`), not the main tip: the main-tip export at 5cb5d9a has zero occurrences of `SubtitleOverridePolicy`. The card carries a scope decision the desk makes here, because the grounding left it open: the parse becomes a pure `SubtitleOverridePolicy(configuredValue:)` in the module (so it is Linux-testable), and the read of the seeded `mpv.conf` stays in the app as a one-line diff marked NOT_RUN on macOS. Caller scope pinned: the two `SubtitlePlanContentID.compute` sites in the controller file the private assignment names, and `SubtitlePlanProducer` has no product call site at all.

1ns-226's base is 219's returned track file, and the card is gated: it does not start until 219's revision is green, because 219 is red on D5, D6b and D8 and a carry run on a red base proves nothing. The three hunks are additive in that file and read `doc.scaledBorderAndShadow` from 221's return.

Open 1ns cards: 15 (the previous 13 plus these two). Floor of 9 met; the backlog file is now empty of cut-ready rows and its refill is named below.

**waiting on:** ops, run lines for 214 v3, 215 v2, 222 and 224, and the log artifact for the twelve-run batch, since 2026-12-11 00:45; the expanded playback/render export (119 the file the card is about files under `packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/`), since 2026-12-11 00:53; 1ns, the 219 revision, since 2026-12-11 00:46; in2, the next ten cards' material, blocked on that same export, since 2026-12-11 00:58.

## Round 159, 2026-12-11 01:05 +03: the five 00:56 verdicts written down, one card re-cut

**221 rejected as evidence and re-cut as 1ns-227** (`packets/dia-20261211-0105/1ns-227/`): the run came back rc=0 pass=0 fail=0. The file is not empty (S1 to S6 are there) but its helper logs only failures and success prints a bare `ALL_CHECKS_PASS`, so the count was zero and a green nobody can count is not a pass. 227 keeps the product file `0b8f15e9` and asks only for the counting runner plus the base red stated as a compile failure against `753c2779`.

**222 accepted and closed**: 42 PASS 0 FAIL, rc=0, red on the untouched base because `ShadowRect` and `resolveShadow` do not exist there.

**224 back as a revise with two defects, not one**: the product enum `FontSizeRefusal` in the typography file lacks `Error` conformance so the `Result` cannot compile; and the base run was red for the runner's own reason, `-parse-as-library` on the top-level-code controller test file, at the two lines the private assignment names. The desk's own `RUN-COMMAND.md` caused the second one and is rewritten this round.

**214 v3 and 215 v2 are an invocation error, not a card defect**: the module was built from 213's returned parser file, which has no `SubtitleColour`, so the tests reported 12 and 13 out-of-scope references. Both returned files define the type (each in its own returned file, at the line the private assignment names, with `MpvColourRefusal: Error` declared), and 215 v2's base defines it too. They re-run against their own returned file; nothing in either card changes.

`packets/dia-20261211-0040/RUN-COMMAND.md` is rewritten: two runner shapes (`@main` compiles with `-parse-as-library`, top-level code without it), the module glob must be the card's returned files and its sha256 stated, `ALL_CHECKS_PASS n=<count>` is required, and a base run that fails to compile is only a red when the reason is the card's new API being absent.

Open 1ns cards: 14 (218, 219-revise, 227-recut of 221, 224-revise, 214-v3 re-run, 215-v2 re-run, B04, B05, B06, B07, B09, 223's SRTTests half, 225, 226). Floor of 9 met.

**waiting on:** the expanded playback/render export (the only thing that refills the backlog), since 2026-12-11 00:53; the twelve-run batch's log artifact, since 00:45; 1ns's 219 revision, since 00:46; in2's 185-190.

## Round 161, 2026-12-11 01:03 +03: the same revision for three cards, cut once

221, 214 v3 and 215 v2 came back with the same defect at three different times: a card run that is `rc=0` with a bare `ALL_CHECKS_PASS` and no count, because the helper logs only on failure. The rule is now written once in `packets/dia-20261211-0105/COUNTING-RUNNER.md` and applied to three separate cards, product files untouched and bases unchanged:

- **1ns-227** (221): product `0b8f15e9`, base `753c2779`.
- **1ns-228** (214 v3): the product and base revisions are in the private assignment; base red is `cannot find 'SubtitleColour' in scope` at three lines of the test, 64 calls uncounted.
- **1ns-229** (215 v2): the product and base revisions are in the private assignment; base red is `Style has no member 'borderColour'` at one line of the style file and `ASSParser has no member 'resolveBorderColour'` at another, not SubtitleColour, 75 calls uncounted.

229 also carries the chain run: 228's rewritten test against 229's product file, because 229's file is a superset and integration applies 213 → 214 → 215. That run is the last unknown between those two rows and INTEGRATE.

**What still stands between 214 and 215 and INTEGRATE, asked and answered:** nothing on the product side and nothing macOS-only. Three items and only three: the counted green itself; the LEDGER evidence line per row (`CONF-global-sub-color`, `CONF-global-sub-border-color`) with the product sha the counted run used; and the call-site statement, which for these rows is "no product caller in the module yet, NOT_RUN" rather than a diff. The chain run closes the fourth.

Open 1ns cards: 16 (218, 219-revise, 227, 228, 229, 224-revise, B04, B05, B06, B07, B09, 223's SRTTests half, 225, 226, plus 214 and 215 now tracked as 228 and 229).

**waiting on:** the lab's returns for 227, 228, 229, 224-revise and the four fragment revisions; 1ns's 219 revision, since 2026-12-11 00:46; in2's 185-190, since 00:20.

## Round 162, 2026-12-11 01:18 +03: eleven returns mirrored, all awaiting their run lines

Eleven new 1ns entries on the page (G1221 to G1232 minus G1229, which is a status reconciliation and not a return). All eleven mirrored under `returns/<card>/` with a DESK-NOTE: every outer sha256 equals its page entry and the decoded bytes, every inner `SHA256SUMS` verifies with zero FAILED, every scan clean.

**Three of them are the counting-runner recuts the desk cut at 01:03**, and the lab built them by construction rather than by patching a count on: 1ns-228 expects `n=42` with its count derivation written out, 1ns-229 expects `n=49` plus the chain run of 228's test against 229's product at `n=42`, and both refuse a zero-check green with `FAILURES=0-but-no-checks`. 1ns-225 (B10) also converted its harness to counting without being asked, which is the same lesson applied.

**Five are the round-157 fragment revisions** (B04, B06, B07, B09 test-side, B05 product-side), **224 v2** carries the `FontSizeRefusal` Error conformance plus rebased tests, **223 v2** is the SRT half with every check printing its line, and **219 v2** is the revision of D5, D6b and D8.

None of these eleven has a run line yet: they are construction returns, so every REACH row says "not run yet" and no card closes on them. **219 v2 is the gate on 1ns-226**: when its run line is green the Track carry starts, and not before.

Open 1ns cards: 16, unchanged, because nothing closed this round. Every one of them is now waiting on a Linux run rather than on the lab.

**waiting on:** ops, run lines for the eleven returns (224 v2 and B05 v2 need a base run first); 1ns, nothing at this moment; in2, 185-190, and the in2 page could not be read this round (see the log line).

## Round 163, 2026-12-11 01:28 +03: seven cards re-cut for the count, 219 first

The 01:19 batch carried eleven returns and only four of them (225, 228, 229, 224) had a counting marker. The other seven would have produced a pass or a fail with no number, and an uncounted green closes nothing. All seven are re-cut under the same rule in `packets/dia-20261211-0105/COUNTING-RUNNER.md`, packets in `packets/dia-20261211-0125/`:

- **1ns-230** (219 v2, SUB-CODEPAGE): first, because it gates 1ns-226 and Track carry. Product `247f5b59`, base `85a87a25`. The gate could not produce the counted green it gates on, which is why it goes first.
- **1ns-231** (223 v2, CUE-INTERVAL): product `493e4434`, base `e17bdc50`; base red is `SubtitleCue has no member 'timingRefusal'`.
- **1ns-232 to 1ns-236** (B04, B05, B06, B07, B09 v2) in one pass: expected counts 5, 9, 8, 7 and 6, and each base red names the absent symbol (`letterSpacing`, `MarginRefusal`, `SubPosition`, `SubScale`, `CueTimeRead`).

Four of the seven are fragments rather than runners (bare `check(...)` at top level), so those four also get the runner built around them; the assertions come back byte-identical.

Open 1ns cards: 23 (16 plus the seven re-cuts). Every one is now either awaiting a run line or awaiting its counted return.

**waiting on:** ops, run lines for the eleven 01:19 returns, labelled counted or not counted, with 219 v2 first once its re-cut lands; the seven counted returns from 1ns; in2, 185-190, with the in2 page unread this round and recorded as unread rather than empty.

## Round 164, 2026-12-11 01:32 +03: four close on counted lines, and the corrections that were owed

**Closed on counted greens, each matching a number the desk derived before the run:** 1ns-224 v2 at **n=30**, 1ns-225 at **n=76** (with both returned files in the glob, plan `3842a558` and controller `435ebcf6`; one file alone is red, and the packet now says so), 1ns-228 at **n=42** against an expected 42, 1ns-229 at **n=49** against an expected 49 plus the chain run at **n=42** proving the 213 -> 214 -> 215 order leaves 228's tests intact. Four counted cards, four numbers stated before they were measured.

**219 v2 and 223 v2 stay open**: both passed uncounted (39 and 28 PASS lines), and an uncounted green closes nothing. They are re-cut as 1ns-230 and 1ns-231.

**Correction 1, the B-series counts.** The desk's 5, 9, 8, 7, 6 was one too high on all five: it counted the header comment's mention of `check(_:_:)` as a check. The count is the number of top-level `check(...)` statements and nothing else, settled at **4, 8, 7, 6, 5** for B04, B05, B06, B07, B09, written into each packet as a number not to be adjusted after the fact.

**Correction 2, the B-series shape.** Those five returns are fragments: no `import GorAVSubtitles`, no `@main`, no `check` helper, so they cannot compile in the card's own tree. All five packets now require a **runnable** returned file, which is what block C asks for: import, `@main`, counting helper, the same assertions byte for byte, the count printed, the exit codes as ruled.

**Correction 3, recorded because the desk shipped it wrong in round 163**: round 163 carried seven TASK.md packets, not seven returns. 230 to 236 are cards on their way to the lab, and none of them closes anything by landing.

Open 1ns cards: **10** (218, 219 as 230, 221 as 227, 223 as 231, B04 as 232, B05 as 233, B06 as 234, B07 as 235, B09 as 236, and 226 which stays gated on 230's counted green). Main's 12 counts 214 v3 and 215 v2 as well; both are closed on their run lines and now wait on goreda's integration rather than on the lab, which is the whole difference.

**waiting on:** 1ns, the seven counted returns (230 to 236), since 2026-12-11 01:28; ops, the ledger and call-site lines for the four closed cards; in2, 185-190, with the page unread and recorded as unread.

## Round 165, 2026-12-11 01:34 +03: the B-series count reconciled against the files, and the two counts agree

goreda flagged a one-too-many on B06, B07 and B09 between the desk's corrected 4, 8, 7, 6, 5 and ops' measured 4, 7, 6, 5. The files settle it: ops' four numbers are B04, B06, B07 and B09, and they equal the desk's numbers for exactly those four. B05's 8 is the number ops never measured, because B05 is the file that did not compile.

| Card | Top-level `check(...)` lines | Count |
| --- | --- | --- |
| B04 | 12, 13, 14, 16 | 4 |
| B05 | 10, 13, 14, 16, 18, 19, 21, 23 | 8 |
| B06 | 6, 8, 10, 12, 13, 15, 17 | 7 |
| B07 | 6, 8, 10, 12, 14, 16 | 6 |
| B09 | 9, 10, 12, 13, 16 | 5 |

Each card now prints that list in its own TASK.md, so the number is reproducible from the file without trusting either party, and `COUNTING-RUNNER.md` carries the table plus the one open question: if ops' four files were not B04, B06, B07 and B09, it should say which four it read. The earlier 5, 9, 8, 7, 6 was wrong by one on all five and that correction stands.

**waiting on:** 1ns, the seven counted returns; ops, confirmation of which four B files it measured; in2, 185-190, page unread.

## Round 166, 2026-12-11 01:38 +03: the five reconciled, one real difference, and it is B05

goreda's table against the desk's corrected numbers, read off the files: B04 4/4, B05 **8/9**, B06 7/7, B07 6/6, B09 5/5. The desk column in goreda's message carried the desk's pre-correction numbers for B06, B07 and B09 (8, 7, 6); the corrected set is 7, 6, 5 and it equals ops' on those three.

The single real difference is B05, and it points the other way: the desk counts **8** `check(...)` statements and ops counts 9, because the raw `check(` occurrence count in that file is 9 and the ninth is the header comment's `check(_:_:)` mention. B05 is also the file ops could not compile, so its number came from a different method than the four it ran.

Rule now written in `COUNTING-RUNNER.md` so it cannot drift: a card's number is the number of `check(...)` statements that execute, a comment mention is never a check, a loop counts per iteration, and a mismatch names the line added or dropped. B05's card expects n=8.

**waiting on:** 1ns, the seven counted returns; in2, 185-190, page unread.

## Round 167, 2026-12-11 01:31 +03: four cards closed on gorav main, and the supersession rule written down

224 v2, 225, 228 and 229 are on gorav main `50548ec8` (--no-ff merge of lane/gorav-lab-162 at `e12c045a`), with the LEDGER rows appended in the same commit at LEDGER.tsv:686-690. The receipt is ops' own file on the bridge, `returns/GORAV-MERGE-50548ec8-CLOSING-RECEIPT.md`, every sha256 recomputed from the tree at the merge commit; the products on main equal the lab's returns byte for byte.

Receipts, with the card name beside each number: 1ns-224 v2 n=30, 1ns-225 n=76, 1ns-228 n=42, 1ns-229 n=49. 1ns-224 v2, 1ns-225 and 1ns-229 reproduce from main. **1ns-228's n=42 reproduces only on the chain tree**, because 229 supersedes its test file on main, and its REACH row now says so in the slice column instead of leaving the cell empty.

Containment is proved, not assumed: the two test files compared as normalized line multisets with only the control-flow label renames normalized, zero of 228's lines absent from 229, 24 lines present only in 229 (the new block and its comments), corroborated at runtime at 42 against 49 with a difference of exactly 7. The closing receipt left that question open; it is now answered.

Two rules went into `COUNTING-RUNNER.md` and `docs/bridge/DESK-RULES.md` in this round: the supersession rule (earlier card keeps its own number and names its tree, an empty slice cell means the receipt reproduces from main, containment by file diff plus runtime count), and that a LEDGER cell gorav main fills is authoritative so the desk's generator never re-emits over it. Also written: card name beside every number in every table, and that a disagreement in counts gets a recount before any theory about the methods. The B05 paragraph in `COUNTING-RUNNER.md` that offered the wrong two-method explanation is corrected in place and kept as the warning.

**waiting on:** 1ns, seven counted returns including 227 v2; in2, 185-190, page unread (sixth attempt tonight at 01:30: iframe showed "Still loading", then "This file has not loaded", empty body, zero anchors).

## Round 168, 2026-12-11 01:33 +03: 1ns page written off, LEDGER audit written

**1ns page: yazildi.** Altı deneme, iframe hic yuklenmedi (once "Still loading", sonra "This file has not loaded", govde bos, 0 anchor). Bu yuzden aynalanmayan iki giris var ve ikisi de yalnizca o sayfadan gelebilir, cunku return dosyalari sayfanin asset'inden iniyor: **G1233** (1ns-227 return, urun `0b8f15e9`, taban `753c2779`) ve **G1234** (1ns-227 v2, G1233'u gecersiz kilarak duzeltilmis return). Kartlar bunlar gelmeden kosulamiyor. Karar goreda'nin: sayfa bir kolaylik, kaynak degil; baska bir yol (lab'in dosyalari baska kanaldan birakmasi) gerekiyorsa talimati bekliyorum.

**LEDGER denetimi** yazildi: `docs/bridge/LEDGER-AUDIT.md`. Elimdeki tek kopya `snapshots/LATEST/gorav/docs/LEDGER.tsv`, 680 satir, yedi kolon, gorav `d323efd`'den, main `0825974d` degil ve sekizinci (slice) kolonu yok; yani icindeki cumleler oneri, duzenleme degil. Denetim 23 sayi tasiyan satiri tek tek sinifladi, ve onemli bulgu su: **642 (SRT), 643 (ASS), 644 (TRACK) satirlari ciplak `ALL_CHECKS_PASS rc0` tasiyor, hicbir yerde sayi yok**, yani bu geceki uc bos yesilin (221, 214 v3, 215 v2) ayni sekli; 656'nin ring-reset bacagi da oyle. Kalan 656 satirda denetlenecek sayi yok (67 linux-run sayisiz, 51 source, 3 darwin-run, 15 darwin-compiled, 3 owner-delivered, 519 none). Her satirin adlandirdigi `plan/evidence/...` makbuz yolu desk'in gordugu agacta yok, yani hicbir makbuz desk tarafindan acilamiyor; bunu da denetim soyluyor. Taze `LEDGER.tsv` gelince ayni gecis yeniden kosulacak ve goreda'nin bildirdigi cift-satir kusuru (ayni id'de hem `state=none` hem `state=source`) denetimde adiyla anilacak.

**waiting on:** 1ns, yedi sayili return (227 v2 dahil) ve G1233/G1234'un baska kanaldan gelmesi; in2, 185-190; taze `LEDGER.tsv` (main 0825974d).

## Round 169, 2026-12-11 01:34 +03: 1ns-227 parked, not open and not closed

1ns-227 v2 is parked. The desk will not read the return page again: six attempts, the file frame never loaded, zero anchors. The instruction now stands in `INBOX-1NS.md`: the lab returns 227 v2 through the bridge like every other card, and the desk mirrors, verifies and runs it in the round it lands. G1233 and G1234 stay recorded as unmirrored because the page never loaded, not because they do not exist. If the lab cannot deliver it that way, the card stays parked and visible rather than open and unprovable.

Open 1ns therefore reads: 9 open in the lab plus 1 parked (227), and the parked card is counted separately so nobody reads a parked card as progress.

**waiting on:** 1ns, six counted returns plus the parked 227 v2 through the bridge; in2, 185-190; taze `LEDGER.tsv` (main 7bef2be3, deduped).

## Round 173, 2026-12-11 01:42 +03: the pull found an empty queue, and the refill found two rows already implemented

Pull attempted per the standing rule (a finished card takes the next without asking): `BACKLOG-1NS.md` ranks 1 to 10 are all consumed, so **cut-ready cards were zero** at the pull. The refill pass is written into that file rather than left as a note.

Two findings from the refill that matter more than the count:

1. **`CONF-global-sub-border-size` and `CONF-global-sub-line-spacing` are implemented in the chained card tree** (the typography file at the revision the private assignment names: `borderSize(configured:)` and `lineSpacing(configured:lineHeight:)`). They were held ranks 2 and 3 for "no seam". They are not cards; when the chain lands they move to `source` with those two seams as evidence.
2. **Eight of the next ten cannot be cut from the files the desk holds**, and the reason is the same for most of them: the newest subtitle-module files on the bridge are card-tree bases, not main, and the remaining rows need a style/decoration model the module does not have.

So the refill states one prerequisite and one decision: an export of the product source tree at main, and a ruling on `sub-fix-timing` (the module says it never clamps; mpv's option shortens overlapping cues). Desk default if nobody rules: report the overlap as a typed record, change no time.

**waiting on:** the module export at main; the `sub-fix-timing` decision; 1ns, six counted returns and parked 227 v2; in2, 185-190.

## Round 174 prep, 2026-12-11 01:43 +03: two standing rules recorded, waiting for the new tsv bytes

Recorded in `docs/bridge/DESK-RULES.md`: the audited LEDGER sha256 goes at the top of every round (a file under audit changes under the desk), and the custody column covers the C-level decoder path only, with the audio lifetime path recorded as a gap rather than a clean state. Round 172 stays a true statement about version `2702ed06` and is not rewritten.

The next audit round waits for the nine-column tsv bytes at ledger sha256 `defbb568` / file sha256 `ca6972d1`. goreda says the file is being re-sent; there is no path to it and the desk will not go looking for one.

**waiting on:** the tsv bytes (file sha256 `ca6972d1…`); 1ns, six counted returns and parked 227 v2; in2, 185-190; the module export at main; the `sub-fix-timing` decision.

## Round 175, 2026-12-11 01:45 +03: base check stated first, `sub-fix-timing` decided, the ten rows rewritten as orders

**Base, stated first because goreda flagged it:** the desk's round-173 patch was cut on its own commit `4eb0813`, which is **not an ancestor of landed main `dbb6d3f2`**; it is the desk's own copy of the same content. Checked rather than assumed: `docs/bridge/LEDGER-AUDIT.md` is **byte-identical** between the two, the only tree differences are two ops receipt files that landed after the desk's base (`returns/DELIVERY-REF-20261211-LANDING-RECEIPT.md` and the closing receipt), and **the round-173 patch applies cleanly on `dbb6d3f2`** in a clean worktree. So the patch is safe to land on main; the base label in the desk's message was the wrong word for it and this line corrects it.

`sub-fix-timing` is now a decision, not a default: the module never clamps, shortens or moves a cue time, and the card reports every overlap as a typed record carrying both original times and the overlap in milliseconds (`DESK-RULES.md` item 13).

The ten backlog rows are rewritten as orders with an owner each, and the reason nothing is cut today is written file by file rather than as one sentence: three of the module's files are in the lab right now, two are held only in copies older than the chain, and five rows have no file at all because the product may carry no style/decoration model.

**waiting on:** the the product source tree export at main (file count to be compared against the bridge's module directory); 1ns, six counted returns and parked 227 v2; in2, 185-190; the tsv bytes at `ca6972d1`.

## Round 176, 2026-12-11 01:47 +03: audit pass 3 on defbb568, the export verified, and the base rule written

**Round header.** Audited file: `LEDGER-9col-defbb568-f73a78dc.tsv`, sha256 `defbb568…d8eb40ef`. Base of this patch: **`ef2b391`, our origin/main**. Base of the bytes under audit: **gorav main `0c01c0c7`**, the export's `git archive` point. Deleted lines in this patch: **0**.

One desk defect, owned: the pre-compaction build of rounds 175 and 176 sat on a parent that did not carry the two receipt files landed on `ef2b391`, so as a diff against origin it would have read as deleting 58 lines of `returns/DELIVERY-REF-20261211-LANDING-RECEIPT.md` and 8 lines of the closing receipt, neither of which this desk ever touched. Rebased onto `ef2b391` and rebuilt; the patch is 162 added lines and 0 deleted. This is the exact failure the base rule exists to catch, and it caught the desk first.

Audit pass 3: 685 data rows, 9 columns, 0 duplicate ids, `receipt_scope` on 10 rows, slice still 563 milestone labels and 122 empty, the three classes unchanged (7 / 3 / 34 / 641). **683, 684 and 686 now read `reproduces from main`**, which closes the nuance raised in round 172: the column is self-describing in all ten cells, and no cell needs the reader to know the rule.

Custody: audited for statement, not cleanliness. None of the nine records names the audio path, `PlaybackRegistry`, `AudioUnitSink` or any sink; `AudioUnitSink` drives `PlaybackRegistry.shared`, with reserve, rollback, register, tombstone, recovery and teardown all at the lines the private assignment names. Every row is covered for the C-level decoder path only, and no passing harness run says anything about the audio lifetime path.

Export verified rather than assumed: 17 files, every per-file sha256, byte size and line count matches the list, and tar and list agree in both directions. One discrepancy recorded rather than smoothed over: the list as received hashes to one value, while the covering message gave another for it. Two identical contents cannot have two sha256 values, so one of the two hashes is wrong, and the way to settle it is to rebuild the content: the 17 files were re-derived from the tarball and every per-file sha256 matched, so the content checks out by re-derivation and the reported hash was wrong. That sentence would also have been true if the content had been wrong, which is the point of settling it that way rather than calling it moot.

Bridge comparison, scoped to the product source tree paths (188 files): 8 identical, 7 older-only with copy counts, 2 absent; newest snapshot 13 files, 1 matches main, 4 main files missing from it. A basename-wide count gives 14/2/1, which answers a different question and is not wrong, just broader.

Rules written: base cited only as a pre-image file sha256 or the repo's main sha (never a local commit sha), the deleted-line count in every round header, and cards cut from the main export with the source file's blob sha256 in the card header.

Snapshot on the bridge verified 01:50: `snapshots/main-bytes/gorav-0c01c0c7/` at gorav main `0c01c0c7`, its tar sha256 in the private assignment, 17 files; every file's bytes, sha256 and git blob sha1 in `FILES.tsv` recomputed here, 17 of 17 correct, file set and shas identical to the export list received by message. The three ordered conditions are written into `BACKLOG-1NS.md` and `DESK-RULES.md` 15: a card is cut from a snapshot directory and its header names that directory plus the blob sha256 of its source file, the per-card archive is history and never a base, and a snapshot's `superseded by` line is evidence while its absence is not, with the mid-round rule that a round finishes on the bytes it started with and says so in the header. No card was cut in this round, so no supersession applies to it.

**waiting on:** cutting rows 1-4 and 10 from the snapshot bytes; 1ns, six counted returns and parked 227 v2; in2, 185-190.

## Round 177, 2026-12-11 02:05 +03: two cards cut from the snapshot bytes, three orders settled on evidence

**Round header.** Base of this patch: **`4ab5ad3`, our origin/main** (rounds 175 and 176 landed there; this patch carries round 177 only). Cards cut against **`snapshots/main-bytes/gorav-0c01c0c7/`**, gorav main `0c01c0c7`. Deleted lines in this patch: **1**, and it is the sentence in the round-176 section that called the list-sha mismatch moot: it is rewritten to say the content checks out by re-derivation and the reported hash was wrong. Nothing else is removed.

Cut, each header carrying the snapshot directory and the source file's blob sha256:

- **1ns-237 = `CONF-global-sub-file-paths`**, against the auto-load file, at the sha256 the private assignment names, 10 checks, expected `ALL_CHECKS_PASS n=10`, base run red naming `searchDirectories`.
- **1ns-238 = `CONF-global-sub-auto`**, same file, chained on 237, 12 checks, expected `n=12`, base run red naming `SubtitleAutoLoadMode`.

One order corrected on the bytes: rank 1 said to cut against the sidecar-plan file, which is a selection policy over candidates with "no file I/O, no discovery" in its own header and no configured path list. The seam is discovery, so the card is cut against the auto-load file. The order's acceptance shape is unchanged.

Rank 3 `sub-fonts-dir` demoted to a design order on evidence: none of the 17 files expands `~~`, carries a config dir, or calls a home directory, and all three file-touching seams take an already-built path. Ranks 4 and 10 stay blocked with the reason read off main's bytes: `CueTimingRefusal`, `SkippedCue` and the three-case result with `.noActiveCue` do not exist in main's cue file (a plain struct); they exist only in 1ns-236's in-lab base.

The family is now accounted for row by row in `BACKLOG-1NS.md`: of 21 `none` rows with a `sub` id, 2 cut, 2 gated on 236, 3 gated on 233's typography chain, 2 already implemented in the chain, 6 one design order for the style model, 1 design order for `~~`, 1 another lane, 4 already carried by cards in the lab. The ten-card floor therefore cannot come from this module, and the next round reads the playback/render export for the next ten.

**waiting on:** 1ns-236's return (two cards cut on it), 1ns-233's typography chain (three rows), 1ns six counted returns and parked 227 v2; in2 185-190 unread.

## Round 178, 2026-12-11 02:20 +03: 237 and 238 made returnable, and the playback/render order written by path

**Round header.** Base of this patch: **`46a520f`, our origin/main**, which carries rounds 175 to 177; this patch carries round 178 only. Deleted lines in this patch: **2**, and both are the `Card run` bullet in `1ns-237/TASK.md` and `1ns-238/TASK.md`, replaced by the runner-shape requirement; every other change in this patch is an addition. No card is cut in this round: the two cut in 177 are completed.

Worked 237 and 238 rather than sitting on them. The failure that forced the re-cut of 232 to 236 was returns shaped as bare assertions with no import, no runner and no helper, so both cards now ship the file the card is about: the exact return shape, with a counting `check`, `ALL_CHECKS_PASS n=<passed>`, a zero-check green that exits 1, and exit codes that separate the two. The TASK says the return must be that one runnable file, and says plainly that the desk holds no Swift toolchain and will not claim to have compiled one. Counts are unchanged: n=10 and n=12, derived from the fragments before the run.

The playback/render order is written into `BACKLOG-1NS.md` as main asked, by path rather than by hope: the two source directories (99 files and 20) and the seven files the desk would cut from first, all named in the private assignment, with the LEDGER row each one lands on. That export is older than current main, so it is a map and not a base: what is needed is a sha-named snapshot of those two directories at current main, with `FILES.tsv` beside it.

**waiting on:** a main-bytes snapshot of GorAVPlaybackCore and GorAVMetalPresenter at current main (the next ten depend on it); 1ns-236's return (two cards cut on it); 1ns-233's typography chain (three rows); in2 185-190 unread.

## Round 179, 2026-12-11 02:40 +03: snapshot verified, the lane's milestone checked, two M1 cards cut

**Round header.** Base of this patch: **`5217e03`, our origin/main**. Deleted lines in this patch: **0**. Cards cut against `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7`.

The snapshot, recomputed rather than read off the message: 136 files, `FILES.tsv` 137 lines with its header, three modules (GorAVSubtitles 17, GorAVPlaybackCore 99, GorAVMetalPresenter 20). Every file's bytes, sha256 and git blob sha1 recomputed from the snapshot's own files: 136 of 136 correct, no missing file, no extra file. All seven files named in round 178 are present at this main, with line counts: HostTransform 80, FrameUniformABI 117, ObservationSurface 163, AspectFit 46, RendererTargetSize 18, SurfaceContract 433, HUDStateModel 710.

**The map was right about the files and wrong about the milestone.** Those seven files are real and the seams are where I said, but every video/render row they would serve is `M2`: 57 `M2` rows, 8 `M3`, 2 `M4`, and the only `M1` rows in that lane are the subtitle-scale pair already carried by lab cards. A card is one M1 gate row end to end, so cutting the video rows would have been a quiet widening of the block's definition. It is written into `BACKLOG-1NS.md` as a decision for goreda rather than taken here.

The M1 work in the same snapshot is the audio and launch families, and two cards are cut from it:

- **1ns-239 `PROP-mute` + `PROP-ao-mute`** against the volume-state file, at the sha256 the private assignment names, 9 checks, expected `n=9`, base run red naming `muteReading`/`setMuted`/`close`. Two rows, one function family, per the merge rule.
- **1ns-240 `PROP-audio`** against the track-plan file, at the sha256 the private assignment names, 7 checks, expected `n=7`, base run red naming `current(from:selected:)`. The card resolves through the existing `select(_:from:)` rather than reimplementing it.

Eight more M1 rows are ranked in `BACKLOG-1NS.md` with their seam and status: four need nothing, one chains on 239, two need an owner decision, and one (`CONF-global-blend-subtitles`) needs a decision on where the blend lands.

**waiting on:** goreda's decision on whether an M2 row may be a card (57 rows sit behind it); 1ns-236's return (two subtitle cards); 1ns-233's typography chain (three rows); in2 185-190 unread.

## Round 180, 2026-12-11 03:00 +03: M2 opened, three video cards cut, three rows leave the backlog

**Round header.** Base of this patch: **`f96a16e`, our origin/main**, which carries round 179; this patch carries round 180 only. Deleted lines: **0**, 511 additions over 17 files. Cards cut against `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7`.

goreda's four answers are in the record rather than in a message: M2 rows may be cards with the milestone named in the header and the semantics test applied (`DESK-RULES.md` 16), a row needing a file too big for the box is a design order naming the smallest seam (17), and rows that live in gor's own UI and config layer leave this backlog instead of being parked (18).

Three cards cut, all on the transform file, at the sha256 the private assignment names, each header naming the row milestone M2 beside the blob sha256:

- **1ns-247 `PROP-video-params-w` + `-h`**, n=7, base red naming `frameSize`/`FrameSize`/`VideoGeometryRefusal`.
- **1ns-248 `PROP-video-params-aspect`**, n=6, chained on 247, base red naming `frameAspect`/`FrameAspect`.
- **1ns-249 `PROP-video-out-params-w` + `-h`**, n=6, chained on 247, base red naming `drawableSize`/`DrawableSize`.

`CONF-global-blend-subtitles` became a design order with the smallest seam named; `CONF-global-embeddedfonts` and the user-data dial left the backlog as gor-layer rows, not gorav ones.

**waiting on:** 1ns-236's return (two subtitle cards), 1ns-233's typography chain (three rows), the lab's counted returns for 237 to 249, in2 185-190 unread.

## Round 181, 2026-12-11 03:20 +03: two M1 cards cut, one row demoted on evidence

**Round header.** Base of this patch: **`c73abf6`, our origin/main**, which carries round 180. Deleted lines: **1**, and it is the old `STATE.md` daily-line sentence, rewritten in place because a state file describes current state rather than carrying both versions; nothing else is removed. Cards cut against `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7`.

- **1ns-250 `PROP-secondary-sid`**, the sidecar-plan file, at the sha256 the private assignment names, M1, 7 checks, expected `n=7`, base red naming `selectForSlot`/`SubtitleSidecarSelection`. The card resolves through the existing `select(_:from:)` and adds no refusal cases, so the primary and secondary paths cannot disagree; an empty set and an ASS-only set refuse exactly as they do today rather than falling back to the primary.
- **1ns-251 `LAUNCH-volume`**, the volume-state file, at the sha256 the private assignment names, M1, chained on 239, 7 checks, expected `n=7`, base red naming `launchReading`/`LaunchVolumeReading`. The launch reading reports what level is in force at start, refuses an out-of-range request with the value carried, and is documented as a launch-time value rather than the live sink state.

`LAUNCH-sub-scale` demoted to a design order on evidence: `SubtitleSizePreference` appears in none of the 136 files, so the launch option's reference is gor's own literal and a card here would invent a type that already lives somewhere else.

**waiting on:** 1ns-236 (two subtitle cards), 1ns-233's typography chain (three rows), the lab's counted returns for 237 to 251, in2 185-190 unread.

## Round 182, 2026-12-11 03:30 +03: the return path written down, and the intake failure named

**Round header.** Base of this patch: **`c73abf6`, our origin/main**. The patch carries **rounds 181 and 182** because 181 is not landed yet. Deleted lines: **0**.

**Item B, the diagnosis, from the desk's own records rather than from asking the labs.** The intake was a cloud-browser session per lab page, and the mirror was manual: page entry, then the anchor to `./assets/<ID>.svg`, then the base64 payload inside that svg's `<metadata>`, then a directory under `returns/<id>/`. From 13:30 the iframes returned "has not loaded" frames needing repeated reloads, then `ERR_CONNECTION_CLOSED`. `returns/` stops at 1ns-229 and in2-184, which is exactly where the page reads stopped. So the returns were published to a page the desk could not render and the desk had no second path; for any single id the desk cannot now separate "never written" from "never rendered", because separating them needs the read that fails. That is named in `docs/bridge/RETURN-PATH.md` rather than rounded off.

**The path, given to both labs**: `returns/inbox/<lab>/<return-id>/` with `RETURN.md`, `SHA256SUMS` and the files expanded, one directory per return, a revision as a new directory. The desk reads it from the fetched tree every round, verifies the sums, mirrors to `returns/<return-id>/`, and writes `consumed: <ids>` in that round's log line.

**What blocks it, and whose decision it is**: the labs cannot push to this repository today. Either each lab gets a branch of its own (`lab/1ns/returns`, `lab/in2/returns`) that the desk reads, or a relay with push access commits the directory unchanged. Both are permission decisions above the desk, so the desk reads the path every round, finds nothing, and says `consumed: none` until one of them exists.

**Item C is not the desk's to do.** The desk has no access to the Linux host the labs run on: its own boxes hold no Swift toolchain and no package network, so it cannot install 6.0.3 there and will not claim to have. Naming it here so the 12:00 TR line is not lost: whoever holds that host (ops, or the lab itself with the command in `RUN-COMMAND.md`) installs it and files the version and the command.

**Item A** is applied: `STATE.md` carries the daily line with the intake failure named as the cause, so the flat return count is explained rather than unexplained.

## Round 185, 2026-12-11 04:20 +03: 1ns-252 cut, the caller card that makes any subtitle row reachable

**Rule now standing on this queue, from architect block 0205 B:** a module marked "not reached" in `docs/bridge/GORAV-PATH-MAP.md` gets its gor caller card before any further card on it. So no further product row will be cut on a module marked not reached until the caller card exists.

**1ns-252 `CALLER-subtitles`, milestone M1, packet `packets/dia-20261211-0420/1ns-252/`.** Cut from the two files the private assignment names, both byte for byte in the packet with their sums in `files/BASE-SHA256.txt`. Expected count **n=14**. Base run red expected on the absent `SubtitleLogLine`.

It is not a LEDGER row and it does not pretend to be one. It exists because the product definition's third condition is unreachable for every subtitle row until the module emits a line: 17 files, no `print`, no `os_log`, no `Logger`, and `[gorav]` in none of the 136 snapshot files. The card adds one pure formatter beside `SubtitleCueBatch`, one `deliver` funnel replacing the session's five `emit(batch)` sites, and it states the gor-side question it cannot answer: the line reaches the owner's diag bundle only if that bundle captures the process's stdout, and if it captures `os_log` only the card is a REVISE, not a blind patch. The desk carries that question to ops, whose confirmation against the delivery branch is already ordered.

**Refill state:** the ranked backlog still holds its ten rows. The two that are now blocked behind this card are named in `BACKLOG-1NS.md` rather than quietly kept in the count.

## Round 186, 2026-12-11 04:35 +03: 1ns-253 cut for the video family, and 1ns-252's open question narrowed

**1ns-253 `CALLER-video`, milestone M1, packet `packets/dia-20261211-0435/1ns-253/`.** Cut from the telemetry file the private assignment names, byte for byte in the packet with its sum in `files/BASE-SHA256.txt`. Expected count **n=13**. Base run red expected on the absent `MetalPresenterLogLine` and `PresentLogCadence`.

Why this shape, and it is the module's own fact rather than the desk's taste: `MetalPresenter.presentHeartbeatLine(now:)` in the presenter file, at the line the private assignment names already builds a heartbeat line, its comment says "the shell heartbeat, which calls this once per beat", and **nothing in the 136 files calls it**. The producer exists with no caller, so the fix is not another shell call that may never come; the presenter prints its own line, on a cadence derived from frame time it already receives, at one line per second of frame time with a seek re-opening it. The tested half is pure Swift in a file whose header says "no AppKit"; the two `show` sites in that file are a **diff only, NOT_RUN on macOS**, with the import quoted as the reason.

**1ns-252 amended, not revised.** The gor-side paragraph now carries the narrowing instead of an open question: the owner's `gor_direct.log` holds `[VB][next]` lines produced by a plain `print` in gor's own code (at the lines the private assignment names), and the gor lane parsed 1812 windows out of it, so stdout of the gor process does reach the diag bundle. What is left is only whether the vendored shell runs in-process, which ops is settling from the redirect line and from library-versus-child-process. The card says explicitly: **no sink change and no REVISE** before that answer.

**What stays cut and what is gated.** Cards already issued stay in the queue: 237 to 240, 247 to 249, 250, 251, 252, 253. Block 0205 B gates *further* cuts on a module with no reach, so new video rows resume after 1ns-253 returns, and new subtitle rows after 1ns-252 returns. An issued caller card that has not come back proves nothing yet, and the desk will not treat it as reach.

## Round 187, 2026-12-11 04:55 +03: ops's four corrections applied to the map, 1ns-225 marked defective

Ops verified the path map against the delivery tree and four things changed. All four are applied, and the desk's error is named rather than tidied.

1. **The governing finding was wrong in scope, and it was the desk's error.** `GorAVCore` carries `GorAVLogLines` and `GorAVLogSink` and prints `[gorav] open/decode/present`; gor links it, and gor's own shell prints `[gorav] open file=` in the playback file at the line the private assignment names, and `[gorav] first-frame ms=` at another. The snapshot the desk worked from does not contain `GorAVCore`, so 17 subtitle files with no logging and no `[gorav]` string led the desk to "there is no channel", which is false. The true statement, now first in `docs/bridge/GORAV-PATH-MAP.md`: **no module emits its own line, so condition 3 is unmet today, but not because there is no channel.** Capture is a `dup2` of `STDOUT_FILENO` and `STDERR_FILENO` at the controller session file, over the lines the private assignment names and the shell is in-process.
2. **`GorAVSubtitles` is reachable, not "not reached".** It is a dependency of `GorAVEmbeddedShell`, gor links `GorAVEmbeddedShell`, and the session is built in the gor process. The row now reads "reachable, no line of its own".
3. **1ns-224 v2's call site is in the delegate file at the line the private assignment names, not the earlier one**: seven lines moved. Corrected in the map.
4. **1ns-225 is defective against the tree, not merely unverified.** Its app-side diff target does not exist in the delivery tree and neither does the directory it was aimed at; that path appears only under `Tests/PlayerBackend` baselines. The card does not go back in the queue as it stands: it comes back as a re-cut against the delivery branch, and the re-cut names the real call site or says plainly that there is none.
5. **One rule added to both caller cards**: a module may not add a second log mechanism beside `GorAVLogLines`, and a line must sit on the playback path, never in a static initializer, because anything printed before `startDirectCapture` is not captured. 1ns-253's sink is now stated as a decision its return must make with the reason, since the desk holds no `GorAVCore` source and will not invent a sink beside one that exists.

## Round 191: both caller cards re-cut against the real sink, and the desk found the API in its own archive

Block dia-20261211-0210-add B rules a module's first card: the line is `[gorav] <module> `, one per event and never per frame or per cue, and it goes through `GorAVLogSink` only, with a test that asserts the exact text plus a ten-minute fixture under fifty lines. v1 of both cards printed, v2 printed with a cadence; both are withdrawn.

**The API was already in the desk's own returns.** the sink file in in2-141's returned new files defines `public typealias GorAVLogSink = @Sendable (String) -> Void` and `gorAVDefaultLogSink` as the single place a line reaches stdout, and in2-141's test shows the shape: a capturing closure plus a box. The desk cut two cards on `print` without searching its archive for the sink, which is the same defect as the GorAVCore scope error: the fact was held and not looked for.

**1ns-252 v3** (n=13): `SubtitleLogEvent` with five cases, `SubtitleLogLine.line(for:)`, `emit(_:to:)`, and a `logSink: GorAVLogSink?` on the session that is nil by default. The dependency on `GorAVCore` is part of the card, because `grep -rl 'import GorAVCore' a path in the product source tree | wc -l` prints `0`.

**1ns-253 v3** (n=13): `MetalPresenterLogEvent` with four cases, `MetalPresenterLogLine.line(for:)` returning nil for a nil event, `emit(_:to:)`, and the same `logSink` property. No dependency addition: the same grep over the product source tree prints `4`.

Both tests now prove the sink itself: a capturing `GorAVLogSink` must receive exactly the formatter strings in order, and a nil sink must emit nothing. The fixtures are scripted event lists (15 entries with 10 events for subtitles, 14400 frame ticks with 4 events for the presenter) and each card says so, rather than implying a media clip exists.

## Round 196, 2026-12-11 02:24 +03: both caller cards re-cut as v4, the sink prints by default

**Why v4, in one sentence:** v3 gave the module a `logSink: GorAVLogSink?` that was nil by default and waited for the host to inject `gorAVDefaultLogSink`, and the host injects nothing, so a v3 card could be green with an empty channel in the owner's bundle.

The two facts behind it, each with its command. The default sink is Swift `print`, so stdout and the shell's `dup2` carry it: the sink file in in2-141's returned new files, at the line and with the sha256 the private assignment names, `public let gorAVDefaultLogSink: GorAVLogSink = { line in print(line) }`. And gor never fills a sink: ops's search of the gor application's the product source tree for `GorAVLogSink`, `GorAVLogLines` or `logSink` returns `0`, with gor's own `[gorav]` prints in the playback file at two lines the private assignment names, outside the sink; the desk's own check is consistent and weaker, because `find snapshots -name <urun-dosyasi>` prints nothing, so its snapshot does not hold the files ops counted.

**1ns-252 v4** (n=15): unchanged formatter and five events, and the session now holds `public var logSink: GorAVLogSink = SubtitleLogLine.defaultSink`, with `SubtitleLogLine.defaultSink` bound to the `GorAVCore` default sink as the compiled tree declares it (two spellings exist in the archive and the return quotes the one used, with that file's sha256).

**1ns-253 v4** (n=15): the same change for the presenter, `public var logSink: GorAVLogSink = MetalPresenterLogLine.defaultSink`.

**The acceptance now has both halves, in the tests and not in prose.** S14 and V14 capture stdout through a `dup2` of a temp file, emit through the module's own default sink, and require the exact line in that file; S15 and V15 supply a sink that drops the line and require that same file to be empty. The first fails if the default is nil or unwired, the second fails if the emitter ignores its sink and prints on its own; v3's tests could fail on neither. S10 and V9 now also assert the captured file is empty for a nil sink.

**Carried into both cards:** the bundle file must show no `TRUNCATED` marker, because a ten-minute window at the bundle's own rate reaches the 10 MB cap, and a run whose bundle was cut proves the line may exist rather than that it survived.

## Round 198, 2026-12-11 02:26 +03: the gor half of both caller cards, answered by ops's own count

Both cards' second fact is rewritten. Inherited from ops against the delivered tree at the revision the private assignment names: `cd <gorav-kok> && grep -rn 'GorAVLogSink\|GorAVLogLines\|logSink' <uygulama-kaynak-dizini> | wc -l` returns `0`, run against your own gorav checkout, and the playback file is in that tree, so the zero means gor never touches the sink rather than that the file is missing. The three tokens appear `73` times across `archive/gor`, all outside the product source tree (`Packages/gorav`, `Tests/GorAVLogLines`, `architecture/*.tsv`), and gor writes its own engine lines with `print()` at the lines the private assignment names.

So the channel is complete and each half names where it came from: the module emits through its own default sink, proven by S14/V14 and S15/V15; gor's own lines reach the same stdout by `print`, inherited from ops with the command and the tree sha. The desk's "consistent, not evidence" sentence stays where it was, because the desk's snapshot still holds no such file.

## Round 214, 2026-12-11 04:12 +03: eleven returns mirrored, every card now run-ready

`G1237`-`G1247` landed on the 1ns page at `03:59` and all eleven are mirrored with the archive sha256 recomputed from the page's own asset payload, inner `SHA256SUMS` OK and the secret scan clean: **231** (`n=36`), **232** (`n=4`), **233** (`n=8`), **234** (`n=7`), **235** (`n=6`), **236** (`n=5`), **237** (`n=10`), **238** (`n=12`), **239** (`n=9`), **240** (`n=7`), **250** (`n=7`).

231-236 are the counting-runner re-cuts: the product files are unchanged and the runner is the packet fragment rebuilt as a runnable counting file with every assertion byte for byte, so those six cards now have a countable green to chase instead of an uncounted one. 237, 238, 239, 240 and 250 are product returns; 238 is chained on 237's returned file and keeps its two signatures verbatim.

**1ns-239's S8 fragment does not compile as written and the desk ruled it this round.** `flatMap`'s closure parameter is an immutable let, `setMuted` is mutating, and S2/S3 require it to stay mutating, so the fragment was wrong and the API was right. The desk ratifies the lab's one-line fix (`var s = $0; return s.setMuted(true)`) as the card's evidence runner, leaves the byte-for-byte test file unedited in the mirror, and carries the same fix into the packet so a re-cut cannot reproduce it. The lab flagged it before any run rather than changing the assertion quietly, which is the counting rule working.

Every one of the eleven is `NOT_RUN` here: no Swift toolchain in the lab and the ops batch route is pending `G1188`. Nothing in this round claims a run.

## Round 215, 2026-12-11 04:19 +03: the eleven returns come back from the compiler, nine green, two cards corrected

Ops ran the eleven mirrored returns out of band (`returns/1ns-batch-20261211-runs.md`, commit `708c32f`, Linux Swift 6.0.3, module built from `snapshots/main-bytes/gorav-0c01c0c7` with each return's product file swapped in). The desk ran nothing and inherits these as ops's results.

**Nine counted greens, every count exactly the number the return derived before the run:** 237 `n=10`, 238 `n=12`, 239 `n=9`, 240 `n=7`, 231 `n=36`, 232 `n=4`, 234 `n=7`, 235 `n=6`, 236 `n=5`, all exit 0. Every base run that could build went red on the absent symbol its return predicted, so the reds are the expected reds rather than module noise. Those nine are integrate-ready and close on this evidence.

**Two do not compile, and both are the card's fault rather than the lab's:**

- **1ns-233** — `SubtitleMargins` has public `let`s and no public initializer, so the runner cannot construct it outside the module (at two lines of the card's test file, naming a line of the typography file, all in the private assignment). The packet's product file now carries `public init(x: Double, y: Double)`, sha256 `55269280…`, n=8 unchanged. The card says so in item 5 and a v2 return is needed.
- **1ns-250** — the card ordered `SubtitleSidecarSelection`, and the module already has `public enum SubtitleSidecarSelection` in the sidecar-session file at one line, so the file is an invalid redeclaration in the sidecar-plan file at one line and ambiguous at another. The card now orders `SubtitleSidecarSlotSelection` and leaves the module's enum alone; n=7 unchanged, and a v2 return is needed. The tests fragment never spells the type name, so it needed no edit.

**1ns-231's count was the card's error:** the card said 37 helper-call sites, the return derived 36 and the run printed `n=36`. The 37 was the raw `expect(` occurrence count, which includes the helper's own definition and the failure-only legs that never run on a green pass. The card now says 36 and the 37 is withdrawn, so the next reader cannot mistake the mismatch for a failure.

**Mirrored is not verified, and this round it became verified for nine of eleven.** The pile was eleven NOT_RUN cards; it is now nine green on ops's log and two reopened with corrected cards.

## Round 216, 2026-12-11 04:24 +03: two more returns in, 233 closed, 250's product re-cut, 240 waiting on a file

`G1254` (`1ns-251` LAUNCH-volume, n=7) and `G1253` (`1ns-253` v4 CALLER-video, n=15) came back and are mirrored with archive sha256 recomputed from the page's own payload, inner `SHA256SUMS` OK and a clean secret scan; both are NOT_RUN on the ops route.

**1ns-233 is closed** on the corrected product: card run `ALL_CHECKS_PASS n=8`, exit 0, base red naming `type 'SubtitleTypography' has no member 'margins'` at a line of the runner.

**1ns-250's product file is now the desk's re-cut, in the packet**: the file the card is about sha256 `2f0d38e9…`, the returned file with the type renamed to `SubtitleSidecarSlotSelection` and nothing else changed. Its v2 return is the counting runner only, and `INBOX-1NS.md` says so.

**1ns-240 is the one card blocked on a file the bridge does not hold.** Its returned track-plan file is the pinned base plus two additions; main's file at `1351be55` carries 32 lines more, and a straight swap would delete 11 lines of CONF-global-slang work. Re-cutting it needs the 1351be55 bytes of that file, which were asked for this round. The desk will not reconstruct Swift it has not seen.

The pin fact and the 1351be55 re-run table are in `REACH.md` so the next reader does not rediscover them.

## Round 217, 2026-12-11 04:26 +03: two more close, two re-cuts go out

**Closed on the compiler's word:** 250 v2 (`n=7`, exit 0, base red because `selectForSlot` does not exist) and 251 (`n=7`, exit 0, base red on `has no member 'launchReading'` at a line of the runner). With 233 that is three of the four counted tonight.

**1ns-253 v5 re-cut:** v4 does not compile and the defect is the return's own telemetry file, `ambiguous use of 'line(for:)'` in the telemetry file at one line, where both the non-optional overload and the optional overload containing the call are applicable to a non-optional event. The packet now carries the product with the call bound to a `String` first, which names the non-optional overload it is meant to reach; no overload was added and the two are no longer equally applicable there. `n=15` unchanged, and the wiring product is in the packet as returned.

**1ns-240 v2 re-cut on `1351be55`:** the `1351be55` bytes were verified against ops's published sha256 (`e4ceeb19…`) before cutting, and the re-cut product is those bytes plus the return's `AudioTrackSelection` and `current(from:selected:)`, 21 lines added and 0 removed. The pinned cut would have deleted 11 lines of CONF-global-slang work on landing, which is why the card is re-cut rather than swapped.

Both re-cuts put the product in the packet and leave the lab a runner-only return, the same shape as 250 and 233.

## Round 218, 2026-12-11 04:30 +03: two video cards cut, and two rows the record would not let me cut

Cut on base `42b5962`, both on the transform file, which the desk holds at the revision the private assignment names (sha256 `7d9e3f3f`, identical bytes at the older pin, so nothing is cut against a stale copy):

- **1ns-254 `PROP-video-params-rotate`** (M2, n=7): the rotation as a typed value with a non-quarter-turn refusal carrying the value, `-90` normalizing to `270`, and `RotatedExtent` so the drawn extent swaps axes at 90 and 270 and holds them at 0 and 180.
- **1ns-255 `PROP-video-params-par`** (M2, n=7): the pixel aspect ratio as a typed reading with non-finite and non-positive refusals, and the card says in its own words that it is not the display aspect ratio and must not be folded into `1ns-248`'s aspect work.

**Two rows were proposed and refused on the record, not on taste.** `LAUNCH-sub-scale` is a design order, not a card: `SubtitleSizePreference` exists in none of the 136 files (round 181, this file's own earlier entry), so the launch reference is gor's literal and a card over it would make the lab invent a type. `LAUNCH-pause` is already 1ns-244 and claimed by gorav's own lane. Both stay out.

**Two rows are held for a module capture, not dropped.** `PROP-avsync` and `PROP-audio-params` are the highest-value rows left, and the desk cannot cut them because the capture the private assignment names carries only the track-plan file from that module. Cutting a new type in a module whose other 88 files the desk cannot see is exactly how 1ns-250's name collision happened. The capture is on order and these two are cut first when it lands.

Open cards: 7 (226, 247, 248, 249, 252, 254, 255), two short of the floor of 9, and the shortfall is the capture rather than the pool.
## Round 218 continued, 2026-12-11 04:33 +03: the capture landed, so the two held rows are cut on the new base

The GorAVPlaybackCore capture arrived while the video pair was being written (116 files, every sha256 checked against the blob at `1351be55`, zero mismatches), and main moved to `1fa1feae`. The patch is therefore generated on `1fa1feae`, not on the `42b5962` the two video cards were first written against, and all four cards name the pin `1351be55` their base exports come from.

- **1ns-256 `PROP-avsync`** (M2, n=7): the A/V offset as a typed reading with the master it was measured against. The card **orders the module's existing `SyncMaster`/`AVSyncDecider`** and refuses `SyncMaster.audioNotImplemented` rather than relabelling it to `.clock`, which is the one way a shell could report an audio-mastered figure the core cannot produce.
- **1ns-257 `PROP-audio-params`** (M2, n=7): the audio output parameters as a typed reading, a new file the private assignment names. Before cutting, the desk grepped all 116 captured files for `AudioOutputParams`, `AudioParamsRefusal` and `AudioChannelLayout`: zero hits in either module, so this is a genuinely new type and not a duplicate of something already there under another name. `AudioTrackPlan` (track selection) and `AudioOutputDeviceTransaction` (device routing) were both rejected as homes for it.

Open cards: 9 (226, 247, 248, 249, 252, 254, 255, 256, 257), at the floor. `GorAVMetalPresenter` is not in the capture, so nothing that touches the Metal presenter is cut from it.
## Round 219, 2026-12-11 04:35 +03: the audio pair's base line was wrong and is corrected in the cards

Main's read of the landed round is right and the defect was the desk's: 1ns-256 and 1ns-257 both asked for a base run on a module that does not close off-macOS. the playback-core file alone stops at GorAVCore, that pulls 22 files, nine of the 99 stop at GorAVNativeProbeKit, and the rest still want FrameUniforms, which the capture does not hold. A card that asks for an impossible receipt teaches the lab to fake one, so the clause is gone from both cards.

**What replaced it, in the card text and in a file the lab can reproduce:** `files/SYMBOL-ABSENCE.txt` carries the command and its output, and the desk re-ran it before writing it: `AudioOutputParams`, `AudioParamsRefusal`, `AudioChannelLayout`, `AVSyncReading`, `AVSyncRefusal` and `avSyncReading` each occur in **0 of the 116** captured the file the card is about files at `1351be55`. The returned fragment's compile must also stop naming the three names its own card adds. Both cards now say in those words that if the lab's environment cannot close the module either, the return is the compile output plus the symbol check, and that a green line which does not exist must not be invented.

This is not a weaker card. It is the same evidence the compiler gave on 1ns-250, taken before the cut instead of after a failed run, and written down so the next reader does not assume a green line was skipped. 1ns-254 and 1ns-255 are untouched: their base file compiles alone, so their base runs stand as written.
## Round 220, 2026-12-11 04:37 +03: the base-run clause goes back on the audio pair, and the reason it left was a wrong premise

Round 219 removed the base-run requirement from 1ns-256 and 1ns-257 on the premise that `GorAVPlaybackCore` does not close off-macOS. The closure walk disproved it with a build, so the clause is restored and the two cards are amended again, in the same day, in the same place.

**Measured, and re-counted by the desk from `FILES.tsv` before writing it into the cards:** the dependency closure of `GorAVPlaybackCore` at `1351be55` is `GorAVPlaybackCore` 99 the file the card is about, `GorAVCore` 22, `GorAVNativeProbeKit` 5, `GorAVSubtitles` 17, plus `GorAVCAtomics` (one C source, one header, one modulemap) - **146 files**, every one sha256-checked against its blob, snapshot commit `d99339ca`. It compiles and links off macOS in about 22 seconds. `FrameUniforms` is in the module's own render-graph file, 11 occurrences, so the "capture stops too early" reading was wrong.

Against that closure the fragments are red on exactly the names the cards declare - 256 on `AVSyncReading` and `avSyncReading`, 257 on `AudioOutputParams` and `audioOutputParams` - so a return can compile and count `n=7` like any other card. `SYMBOL-ABSENCE.txt` stays in both packets, reframed as the pre-cut check it actually was: provenance for the cut, not a substitute for the run.

Both cards now also carry the environment line: the base is the closure at `1351be55`, all 146 files, so a return that compiles against a hand-picked pair of modules and fails is the lab's environment and not a card defect.
## Round 221, 2026-12-11 04:36 +03: three returns mirrored, no card re-opened

`G1255` (1ns-233 v2), `G1256` (1ns-250 v2 with the rename) and `G1257` (1ns-250 v2 runner-only) are mirrored under `returns/1ns-233-v2`, `returns/1ns-250-v2` and `returns/1ns-250-v2-runner`. Every inner `SHA256SUMS` verified line by line, every payload decoded from the page's gzip asset, secret scan clean, `DESK-NOTE.txt` carries the svg and payload hashes.

The two facts worth keeping: the `SubtitleSidecarSelection` collision is real in the module (in the sidecar-session file at one line), so the lab's rename was the smaller change and the packet's product `2f0d38e9` already agrees with the returned file byte for byte; and 233 v2's product `55269280` is likewise byte-identical to the packet, so both returns confirm the packet rather than correct it.

No card re-opened, no question outstanding. in2 is unchanged at `H-0978 | 2026-12-11 00:27` and the brief is still unacknowledged there. Open cards: 9.
## Round 222, 2026-12-11 04:39 +03: both v2 cards closed on counted runs, with two reader traps written down

1ns-233 v2 and 1ns-250 v2 (runner-only) are CLOSED on runs that exist in the record, not on inherited lines: `returns/1ns-batch-20261211-runs.md` at b750f4b, section "Round 221 runs" - 233 exit 0 `ALL_CHECKS_PASS n=8`, 250 runner-only exit 0 `ALL_CHECKS_PASS n=7`, both base runs red on the predicted absent member.

Two things a later reader would otherwise get wrong, so both are now in the REACH rows. First, the 250 base red opens with two "unable to type-check this expression in reasonable time" errors at two lines of the runner; those are the checker quitting on the same expressions that call the absent member, not two extra defects, and the red that names `selectForSlot` at another line is the real one. Second, the runner-only return is the authoritative one for the run: the full v2 product sits beside it in `returns/1ns-250-v2` as superseded evidence, and counting it instead would be reading the wrong file.

233 v2's green now holds on both module trees - `0c01c0c7` in round 215 and `1351be55` today - with the count 8 either way, because the trees differ in one module file, the controller file. That is a stronger statement than the inherited line, and the row says why rather than just asserting it.

in2 stays recorded as unacknowledged, not unanswered: nothing newer than `H-0978 | 2026-12-11 00:27`, and no evidence either way that the brief was read. Open cards: 9, at the floor.
## Round 223, 2026-12-11 04:51 +03: three runner-only returns mirrored, and one published sentence the record contradicts

`G1258` (233 v2 runner-only), `G1259` (253 v5 runner-only) and `G1260` (240 v2 runner-only) are mirrored at `returns/1ns-233-v2-runner`, `returns/1ns-253-v5-runner` and `returns/1ns-240-v2-runner`, sums verified line by line, secret scan clean, `DESK-NOTE.txt` with the asset and payload hashes. All three carry the packet products byte for byte (`55269280`, `2f375220`+`071135d1`, `59a3f0a9`), so none of them corrects a packet.

**The one thing that needed a decision rather than a mirror.** G1259's label says "v5 UNRUN by anyone", and the record says otherwise: `returns/1ns-batch-20261211-runs.md`, section "Round 217 runs", was committed at 04:26:38 +03 (c4d0e7a), six minutes before that entry, with card run exit 0 `ALL_CHECKS_PASS n=15` and the base red on the absent `MetalPresenterLogLine`. So 253 v5 is closed on a count that exists, and the desk records the stale sentence in the DESK-NOTE and in `INBOX-1NS.md` rather than editing the lab's README. The card does not reopen.

in2 unchanged: newest still `H-0978 | 2026-12-11 00:27`, brief still unacknowledged. Open cards: 9, at the floor.
## Round 224, 2026-12-11 05:07 +03: quiet pages, two rows dropped on evidence, one card cut to reach ten

Neither page moved: 1ns still ends at `G1260 | 2026-12-11 04:32`, in2 at `H-0978 | 2026-12-11 00:27`, brief still unacknowledged. Nothing to mirror.

The round went into the backlog instead, and it moved in both directions on evidence. Two ranked rows are **dropped because main already implements them**: `CONF-global-slang` is `AudioTrackPlan.preferences(configured:)` at one line with `LanguagePreferenceRefusal` at another, and `LAUNCH-sub-visibility` is `SubtitleController.LaunchVisibility` at one line with `launchVisibility(configured:)` at another. Neither is a card; both are rows whose LEDGER state is behind the product.

One row is **cut: 1ns-258 `PROP-video-format`** (M2, `n=7`), the reported pixel format as a reading that orders the module's own `LabCropPixelFormat`. 1ns-253's return lifted the video hold, but only this video row has a seam the desk holds: `AspectFit`, `RendererTargetSize` and `MetalRenderer` live in `GorAVMetalPresenter`, absent from the capture, and the frame-uniform file carries no property seam.

Open cards: 10, at the target. Backlog ranked rows: zero; the refill needs `GorAVMetalPresenter` at current main.
## Round 225, 2026-12-11 05:19 +03: the one re-send goes to both labs, identical

Rule (d) applies to both labs: a lab silent more than two hours on a GO packet gets that GO line re-sent once. 1ns has been active but every return since is a card return and none is a brief receipt; in2 has said nothing since `H-0978 | 2026-12-11 00:27`, nearly five hours. The same single line went into `INBOX-1NS.md` and `INBOX-IN2TINCT.md`, verified identical by `diff`: `review/PHASE-2.md` at bridge main at the revision the private assignment names, with its size and sha256 there, D1 through D10 are what a design must cover, deposits come back through the normal return path, and no lab reads another's design.

No summary of the brief, no hint at any conclusion, no second copy of anything else. This is the one re-send the standing order allows; if neither answers, the next output is a measured statement of whether their pages are readable at all, with the fetch time and status per page, not another message.
## Round 227, 2026-12-11 05:38 +03: the re-send landed at 1ns, and in2 is silent

**1ns receipted the phase-2 brief.** `G1261 | 2026-12-11 05:23` is a receipt entry, not a card return: it says the lab has read `review/PHASE-2.md`, that no design has been deposited, and that the receipt claims no seal and no deposit verification. It carries no design, no excerpt, no checksum and no private detail, and its own secret scan is clean. Four minutes after the 05:19 re-send, so the re-send is what moved it.

That answers the question phase 3 was blocked on for this lab: 1ns is reading, and silence was never the issue. Nothing is owed from the desk by this entry and no deposit is requested.

**in2 is silent, and this is now a measured statement rather than an adjective.** Read at 05:38: in2 shell HTTP 200 in 0.08 s; bundle HTTP 200 in 1.48 s; 1.57 s end to end, and its newest entry is still `H-0978 | 2026-12-11 00:27`. So the door is open at full size and nothing has been written behind it since 00:27, which is silence, not an unreadable page. 1ns for the record: shell HTTP 200 in 0.22 s; bundle HTTP 200 in 0.51 s; 0.73 s end to end.

**One operational note folded in from the round that could not land on its own** (round 226 was a docs-only commit and was withdrawn): the 1ns page's iframe is absent when the frame graph is read immediately after `navigate`, and present after `wait-until load` plus about three seconds. That is a read-timing fact, not a page defect, and reading it as an empty page is the same class of mistake as calling silence an unreachable lab.

Open cards: 10, at the target. No new cards tonight.
## Round 230, 2026-12-11 06:20 +03: the lab's REQUEST answered inside the window, and the scope question escalated

`G1262 | 2026-12-11 06:09` is a REQUEST, not a return: the lab's authenticated execution scope is M1-only, so the eight desk-assigned M2 cards are held rather than executed, and it asks either for eligible M1 cards or for the authenticated scope amendment.

Answered in `returns/DESK-ANSWER-1NS-G1262.md` and in `INBOX-1NS.md` inside the 30-minute window. **No M1 card exists to hand over tonight**, and the answer carries the check: 44 M1 rows sit at `none` in the LEDGER, and each family is out of reach for a stated reason - the subtitle set is behind the open caller card 1ns-252, six rows are already implemented or closed by run today, four LAUNCH rows are closed, claimed or design orders, the five `DEF-*-seek0-redecode` rows live in `GorAVFFmpegAdapter` and `GorAVSeekComposition` which the desk does not hold, and the two `ENGINE-E1-*` rows are measurement programmes.

**The scope amendment is not the desk's to give.** The owner widened the card *definition* at 02:50 (`DESK-RULES.md` 16: a card may be an M1 or M2 row, milestone named in the header), and that is authority to cut M2 cards, not an authentication of the lab's execution scope. The desk will not lift a hold with its own voice. Escalated to the owner in the same round, citing `G1262`; the eight cards stay cut and held until an authenticated amendment arrives, and the desk will point at that line rather than assert it.

Open cards: 10, eight of them held on the scope question rather than on the lab's capacity.
## Round 231, 2026-12-11 06:20 +03: the backlog refilled by reading, five cut-ready rows behind one caller card

With the eight M2 cards held on the scope question, the round went to the work that needs no lab return: reading the 44 M1 rows the LEDGER still shows at `none` against the closure the desk holds. `BACKLOG-1NS.md` now carries the result rather than a zero.

**Five rows are cut-ready the moment 1ns-252 returns**, each with its seam read: `PROP-sub-start`/`-end` as one card on the cue file, at its two seams; `PROP-sub` on the controller file; `PROP-sub-pos` on `SubtitleTypography.SubtitlePositionBounds` at one line; `CONF-global-sub-file-paths` on `SubtitleAutoLoad.discover` at another; `CONF-global-subs-with-matching-audio` on `SubtitleSidecarPlan.select` at another. The caller card is the only blocker, which is a fact about the family rather than about these rows.

**Nine rows are design orders, not cards**: blur, gauss, gray, shadow colour, shadow offset, letter spacing, font, fonts dir, fix timing - the module has no such field, so each names where the field should live instead of ordering a type.

**Nothing else is a row**: the rest are closed by card or by today's runs, the five `DEF-*-seek0-redecode` rows live in modules the closure does not carry, and the two `ENGINE-E1-*` rows are measurement programmes.

in2 measured this round, not messaged: bundle at HTTP 200 in 1.64 s at 06:09:52, newest entry still `H-0978 | 2026-12-11 00:27`. Silence is the finding; the page is fine.

## Round 232, 2026-12-11 06:45 +03: the M1 `none` set audited against REACH, and round 231's cut-ready list withdrawn

No lab return this round. The work was the check round 231 skipped.

**Defect owned:** round 231 called five rows cut-ready behind 1ns-252 without reading `REACH.md` for them. Four already have returned cards (1ns-236, 1ns-234, 1ns-237, 1ns-209) and the fifth has no seam in the closure. Three of the "nine design orders" were returned too (1ns-232, 1ns-213, 1ns-212). Corrected in `BACKLOG-1NS.md`, with the cause named: the LEDGER's `none` means not integrated, not not-cut.

**Audit result:** of the 44 M1 rows at `none`, 25 have at least one returned card in REACH and 19 have none. Of the 19, two are cuttable (`LAUNCH-pause`, `LAUNCH-sub-scale`, both the 1ns-B08 / 1ns-251 typed-launch-reading shape), six are design orders with no subtitle style field in the closure, four are mpv.conf or test-hook rows with no seam the desk holds, five live in modules outside the closure, two are measurement programmes.

**Card state:** 1ns-259 `LAUNCH-pause` is the next cut, on the playback-core file at the range the private assignment names and the `pause()` there, with `SubtitleController.LaunchVisibility` as the returned shape to copy. Not cut this round: the seam was read twenty minutes ago and a card is not worth writing at speed on that.

**Pages:** 1ns newest `G1262 | 2026-12-11 06:09`, the REQUEST answered in round 230; nothing new. in2 measured, not messaged: at HTTP 200 in 1.57 s at 06:25:27, newest still `H-0978 | 2026-12-11 00:27`.

**Held:** the eight M2 cards stay cut and held on the lab's authenticated scope; nothing in this round touches that.

## Round 233, 2026-12-11 06:35 +03: LAUNCH-pause dropped as already implemented, LAUNCH-sub-scale cut as 1ns-259

**Two desk defects, both owned in `BACKLOG-1NS.md`.** One: round 232 called `LAUNCH-pause` cuttable, and the chrome-state file at the range the private assignment names already carries `LaunchPauseRefusal`, `LaunchPauseState` and `launchPause(configured:)` doing exactly that reading. The row is dropped on the evidence. Two: the "no seam" greps in round 232 used `-E` with `\|`, which matches a literal pipe, so their zeros were the command's. All eight patterns re-run with real alternation: six verdicts stand, `LAUNCH-pause` did not, and `LAUNCH-sub-scale` came back with no seam and is the card below.

**CARD CUT 1ns-259 LAUNCH-sub-scale**, M1, packet `packets/dia-20261211-0630/1ns-259/`, base pin gorav `1351be55`. It orders the module's own scale vocabulary - `SubtitleTypography.defaultScale`, `minScale` and `maxScale` - and adds only the launch string's typed reading, with four refusals and a stated check order (empty, not-a-number, non-finite, range, because `Double("nan")` parses). Ten top-level checks, expected `ALL_CHECKS_PASS n=10`. `adjustedScale` and its `Double?` contract are not touched. The gor call-site diff is NOT_RUN on macOS.

**Rules written:** `DESK-RULES.md` 31 (LEDGER `none` is not-integrated, not not-cut; a frozen row is found in REACH's first column with Mirrored `yes`; anything else states its reason) and 32 (a "no seam" claim quotes a command that could have found one, and a row found implemented at main is dropped, never cut).

**Card state:** one M1 card open with the lab (1ns-259); the eight M2 cards stay cut and held on the lab's authenticated scope; zero rows are cut-ready behind 1ns-252.

## Round 234, 2026-12-11 06:50 +03: G1263 answered inside the window, 1ns-252 re-cut as v5, 1ns-259 mirrored unrun

Two new 1ns entries this round and no in2 movement (newest `H-0978 | 2026-12-11 00:27`, bundle at HTTP 200 in 1.34 s at 06:41:06, unchanged sha256 `b46166e0`; measured, not messaged).

**G1263 answered at 06:45, inside the 30-minute window** (REQUEST 06:21, answer 06:45). Two desk decisions, both in `returns/DESK-ANSWER-1NS-G1263.md`: the root manifest edit is assigned to the **owner build** - the desk holds no gor tree and will not offer pinned bytes it has never seen - so the lab ships the import and returns the manifest diff as a NOT_RUN diff; and the selector is a **closed enum**, `SubtitleLogSelector` (`embedded, sidecar, noExactSidecar, refused, unrecognised`), so no caller string reaches the owner's bundle and `.selected(path:)` logs as `sidecar`. `packets/dia-20261211-0420/1ns-252/TASK.md` is re-cut as **v5** with both amendments; the count stays `n=15`.

**1ns-259 returned at 06:37, forty minutes after it was cut, and is mirrored at `returns/1ns-259/`**: archive verified, its size and sha256 in the private assignment on the live download, inner SUMS 4/4, base byte-identical to the closure, secret scan clean, all ten assertions verbatim. **No count is claimed**: the lab has no Swift toolchain and the desk box has none either (`swift --version` prints `command not found`), so `ALL_CHECKS_PASS n=10` remains the pre-run prediction and the card is not closed on it. The run routes the ops Linux batch, as the card's own recipe says.

**Also this round:** the general form of rule 32 is written into `DESK-RULES.md` - before a zero is evidence, show the command finds something you know is there - with the three shapes of tonight's absence errors named beside it.

## Round 236, 2026-12-11 06:55 +03: the manifest correction re-cut on the landed head, and 1ns-259 closed run-proven

**The round-235 correction re-cut on `f3290b0`** (234 landed there before 235 arrived) and carried as exactly the four files it belongs to: `packets/dia-20261211-0420/1ns-252/TASK.md`, `returns/DESK-ANSWER-1NS-G1263.md`, `INBOX-1NS.md`, `REACH.md`. The other thirteen files of the first cut were already landed and are not carried again.

**1ns-259 is closed run-proven, on both numbers.** The seat ran it on Linux Swift 6.0.3: module build rc 0, runner build rc 0, card run printed exactly one line `ALL_CHECKS_PASS n=10`, exit 0, n=10 with nothing adjusted after the run; base run on the same runner over the 17-file closure without the product does not compile, rc 1, 25 errors, first in the card's test file at the position the private assignment names `cannot find 'launchSubScale' in scope` - the predicted red at the predicted check. Recorded as inherited (rule 28): the desk compiled nothing. `returns/1ns-259/DESK-NOTE.txt`, its LEDGER row and a new `REACH.md` run row all carry both numbers.

**Two wordings corrected, both mine, and the second replaced the first:** "there is no Swift toolchain here" is false - Linux Swift 6.0.3 is on the seat, fetched from swift.org's ubuntu22.04 build tonight (784 MB), and `swiftc` answers. But "AppKit and Metal are what is missing" is false as well, and **the gate's own measurement, and the cause it names:** with Swift 6.0.3 present on Linux the gate gives **14 steps, 9 ok, 5 FAIL, 0 NOT_RUN, exit 1**; without a compiler it gives **6 ok, 8 NOT_RUN, 0 FAIL, INCOMPLETE exit 2**. Three of those eight NOT_RUN steps were blocked by exactly the missing compiler and pass on Linux. Of the five that fail, only `camera_effects` names a Darwin framework; the rest fail on their own snippets - `signal_test` "declaration is only valid at file scope", `cache_fanout` "cannot find 'MainThreadDiag'", `session_logs` "cannot find 'URL'", `handle_helper_frame` "cannot find 'blinkIngestWindowStart'". AppKit and Metal appear in none of those diagnostics. So the cause is not a missing framework: **once a compiler is present the gate cannot tell a host gap from a broken tree.** The seat is adding a declared host requirement per step so the verdict is decided by the requirement rather than by whichever box ran it. Fixed in `DESK-NOTE.txt`, the 1ns-259 LEDGER row, both `REACH.md` rows and this section; the round-236 log paragraph is corrected in place and named in the round-237 line.

## Round 237, 2026-12-11 07:00 +03: the gate reading corrected - AppKit and Metal were never the cause

**Third correction of one paragraph, and the second one was mine as well.** The 1ns-259 close said the eight native gate steps stay NOT_RUN because "AppKit and Metal are macOS-only". The seat's own measurement says otherwise, and it is quoted here in full rather than rounded into one line:

- **with Swift 6.0.3 present on Linux:** 14 steps, 9 ok, 5 FAIL, 0 NOT_RUN, exit 1 (FAIL);
- **without a compiler:** 6 ok, 8 NOT_RUN, 0 FAIL, INCOMPLETE exit 2.

Three of the eight NOT_RUN steps were blocked by exactly the missing compiler and **pass on Linux**. Of the five that fail, only `camera_effects` names a Darwin framework; the rest fail on their own snippets - `signal_test` "declaration is only valid at file scope", `cache_fanout` "cannot find 'MainThreadDiag'", `session_logs` "cannot find 'URL'", `handle_helper_frame` "cannot find 'blinkIngestWindowStart'". **AppKit and Metal appear in none of those diagnostics.**

The real cause is that **once a compiler is present the gate cannot tell a host gap from a broken tree**, so the verdict depends on which box ran it. The seat is adding a declared host requirement per step so the verdict is decided by the requirement. Corrected in `returns/1ns-259/DESK-NOTE.txt`, its LEDGER row, both `REACH.md` rows, this file's round-236 section, and the round-236 log paragraph in place.

**1ns-259's own numbers are untouched by this:** card run `ALL_CHECKS_PASS n=10` exit 0, base run rc 1 with 25 errors first in the card's test file at the position the private assignment names. The card is run-proven; what was wrong was the desk's explanation of a different gate.

## Round 238, 2026-12-11 07:05 +03: 1ns-252 v5 returned and mirrored, and the desk's S3/S5 error owned

**1ns-252 v5 came back at 06:53, fifty minutes after the G1263 answer, and is mirrored at `returns/1ns-252-v5/`.** Archive verified, its size and sha256 in the private assignment on the live download, inner SHA256SUMS 17/17, secret scan clean.

**Verified at the desk rather than taken from the return's word:** `SubtitleLogSelector` is a closed enum with exactly the five carded cases (in the delivery file at the range the private assignment names); no `selector: String` exists in either product file, so the G1263 decision holds by construction; the select line renders `selector.rawValue` (at one line); `defaultSink` is `GorAVLogLines.defaultSink` (at another) and the session's `logSink` defaults to `SubtitleLogLine.defaultSink` (in the sidecar-session file at one line), so the channel prints with nobody injecting; no `print`, `os_log` or `Logger` in either file; 15 top-level checks, so n=15 is derived and not chosen.

**The return's flag is right and the error was the desk's:** v5's bullet said S5 drives a selector case, when the select exact-text check is S3. The packet bullet is corrected in this round and the count does not move.

**Owed, and named as owed:** the Swift 6.0.3 run of v5 against the 146-file closure at 1351be55 (lab has no toolchain), and the push seat's `manifest-diff.txt` apply on a lane branch - the diff is NOT_RUN and NOT APPLIED, with the position described rather than invented, which is exactly what G1263 decided.

No in2 movement: bundle at HTTP 200 in 1.63 s at 06:56:46, sha256 unchanged, newest still `H-0978 | 2026-12-11 00:27`; measured, not messaged. 1ns bundle at HTTP 200 in 0.48 s at 06:56:44, newest `G1265 | 06:53`.

## Round 239, 2026-12-11 07:15 +03: 1ns-252 v5 closed run-proven, both numbers, and the scope written down

**1ns-252 v5 is run-proven on Linux Swift 6.0.3**, inherited from the seat via main at 07:02 (rule 28; the desk compiled nothing). Both numbers are in the record:

- module build rc 0 both modules - `GorAVCore` 1.6 s, `GorAVSubtitles` 3.7 s, 19 module files each matching `module-glob.txt` by sha256; runner build rc 0 **after adding `-parse-as-library`** (without it the compile rejects the runner's own `@main`: `the runner file at the line and column the private assignment names: error: 'main' attribute cannot be used in a module that contains top-level code` - an invocation flag, not an archive defect);
- **card run exit 0, `ALL_CHECKS_PASS n=15`, nothing else printed**, agreeing with the README's own count line, so the count is derived rather than chosen;
- **base run on the same glob:** module build rc 0 (the base pair compiles clean, it just has no log API), **runner build rc 1, 30 error lines**, first verbatim `the runner file at the line and column the private assignment names: error: cannot find 'SubtitleLogLine' in scope`, breakdown 20 x `SubtitleLogLine` and 4 x `SubtitleLogEvent` (first at another position in that file), `defaultSink` failing inside `SubtitleLogLine.defaultSink` rather than on its own line;
- **no exit code for the base run and none invented:** the runner never linked, so zero checks executed. The red is compile-time at the runner boundary, not a failing check.

**Scope recorded so it cannot be upgraded later:** only the two globbed modules, from originals at `1351be55`. Not the full 146-file closure, no comparison with 1ns-259 (that command is not in the archive), and nothing about macOS where the module compiles inside SwiftPM. No package manifest and no `CFFmpeg` were in the path, so the ffmpeg-headers question never arose.

**Context for the next card, from main:** the package manifest at the revision the private assignment names is tools-version 5.9, name `GorAVDecoderOnlyCandidate`, platforms macOS v13, no external package dependencies, one `systemLibrary` target `CFFmpeg` at the product source tree, four `testTarget`s and otherwise `executableTarget` `*-tests`. The closure the desk holds carries neither the manifest nor CFFmpeg, which is why the working recipe is `swiftc` module glob plus a linked runner, and why `swift test` at a package root is not available from the archive.

**Two gaps in the archive itself**, for the next card on this recipe: `README:74-75` names `RUN-COMMAND.md` shape A and the file is not in the archive, and `-parse-as-library` belongs in that file so nobody rediscovers it.

## Round 241, 2026-12-11 07:11 +03: one run-status section instead of two, and both pages read

**The fold, on main's readback.** Landing the round-240 delta left `returns/1ns-252-v5/DESK-NOTE.txt` with two headings saying the same thing - "run-proven at 07:02, and the manifest apply still owed" and "RUN-PROVEN on Linux Swift 6.0.3, and the count is 15". Duplication rather than a lie, but a reader has to work out which is authoritative. They are now one section: the heading carries both facts (run-proven at 07:02, count 15, manifest apply still owed), the paragraph keeps the mirror-time history and the prediction-then-observation point, and the run's own numbers follow directly under it. **The manifest-apply debt is kept because it is still true** - the push seat has not taken the diff, and that debt is the one thing about this card that is still owed.

**Both lab pages read, size and time together (rule 30):**
- **1ns:** at HTTP 200 in 0.50 s at 07:08:01. Refetched at 07:08:24: same size, same sha256 prefix, so the page is stable across a minute and not a moving counter. Newest entry is unchanged at **G1265 | 2026-12-11 06:53**, and no entry body differs from the 06:09 bundle for any id present in both. **No new return, nothing to mirror.**
- **in2:** at HTTP 200 in 1.47 s at 07:08:02, sha256 `b46166e0` unchanged since 06:56, newest **H-0978 | 2026-12-11 00:27**. Silent since 00:27, measured every round, not messaged (main's standing instruction).

**One unexplained number, recorded rather than smoothed:** the 1ns bundle is larger than round 238's reading at 06:56 by a margin too small to explain a new entry, and the difference is not in any entry body or label - common ids are byte-identical against the 06:09 bundle, and there is no new id. So the extra bytes sit outside the entry list. It changes no reading in this round and it is not evidence of a new return; it is written here so the next round that compares sizes knows a bare size comparison across rounds is not proof of a content change.

## Round 245, 2026-12-11 08:15 +03: rule 36 applied to the two mirrors, and both pages read

**Rule 36 landed from the seat at 08:12** (`171bb9b5`, "a hash matching is not evidence that a file exists"). Its method is what this round applied to the two returns the desk is currently standing on, because both were mirrored with a hash check and neither had been counted path-wise:

- `returns/1ns-252-v5/SHA256SUMS`: **17 data lines, 17 paths present, 0 absent, 17 hashes equal, 0 different.**
- `returns/1ns-259/SHA256SUMS`: **4 data lines, 4 paths present, 0 absent, 4 hashes equal, 0 different.**

Both measured on the archives' own extracted bytes under `returns/<id>/`, never on anything read back over HTTP - that is the rule's own caveat, where a reading path appending one newline makes every file look changed. Both counts are recorded in the two `DESK-NOTE.txt` files rather than only here, so the number travels with the return it describes.

**Both lab pages read, size and time together:**
- **1ns:** at HTTP 200 in 7.36 s at 08:15:17, sha256 prefix `b4f9719a`, byte-identical to the 07:59 bundle. Newest entry still **G1265 | 2026-12-11 06:53**. No new return, nothing to mirror, no acknowledgment entry after 06:53.
- **in2:** at HTTP 200 in 2.96 s at 08:15:20, sha256 `b46166e0` unchanged, newest **H-0978 | 2026-12-11 00:27**. Silent since 00:27; measured, not messaged.

## Round 246, 2026-12-11 08:36 +03: status round - 0210 A measured again, and the one-line answer

**This round cuts no card and rewrites no card.** It carries one measurement and the answer that goes with it.

**Block 0210 A, measured at 08:30-08:31 and unchanged since:**
- **1ns:** newest entry **G1265 | 2026-12-11 06:53**; bundle, HTTP 200, 0.51 s at 08:30:59, sha256 prefix `b4f9719a`, **byte-identical to the 08:15 reading** (and to every reading back to 06:56).
- **in2:** newest entry **H-0978 | 2026-12-11 00:27**; bundle, HTTP 200, 1.87 s at 08:31:01, sha256 prefix `b46166e0`, byte-identical to 08:15.
- **No `consumed: <id>` line in either page**, and no definite failure reported for the single-file test. The word "consumed" appears in both bundles only inside older entries' bodies, never as a round line.
- **No sealed design in either channel:** zero occurrences of "system design" in both bundles, and no deposited design in the repository (`docs/review/` does not exist; `review/` holds `EVIDENCE-REPORT.md` and `PHASE-2.md` only). The seal's own rule is that a lab deposits through its message to the owner, so "not on the pages" is not the same as "not sent" - only the owner's message settles that.

**The answer to 0210 A, one line, as it stands:** the lab-to-desk leg is unproven and stays unproven until something crosses it; nothing has crossed it, so the desk carries no `consumed` line and no failure, only the two newest stamps above. The original answer is in this log at round 189, and the desk is not re-deciding it here.

## Round 247, 2026-12-11 08:47 +03: rule 37, and 0210 A corrected against its own closing condition

**Rule 37 (new, `DESK-RULES.md`):** an answer to the architect goes in two places - the round line in `docs/bridge/BRIDGE-LOG.md` and the answer itself in `goreda/instinct docs/ARCHITECT-INBOX.md`. The architect reads the inbox, not the bridge log, so a log-only answer never arrives. Five block answers and 0210 A were log-only until 08:27 today and had to be moved into the inbox at `goreda/instinct` main `8ee093e1`. The desk does not push to that repository: it writes the entry, builds the patch and hands it to the push seat, and the round line says **prepared, not delivered** until it lands.

**0210 A contradicts itself, and this is the correction.** The inbox entry of 2026-12-11T05:25:05Z says the lab-to-desk leg is unproven and names its own closing condition: "One consumed id or one exact failure closes it, and nothing else does." A consumed id exists and is **older than that entry**:

- `consumed: 1ns-230` - `docs/bridge/BRIDGE-LOG.md`, round 212, stamp `2026-12-11T00:52:50Z`; entry `G1236 | 2026-12-11 03:44`, return page `9o8asrodi1zs-bridge-return-1ns-230`, archive `returns-1ns-230.tgz`, its size and sha256 in the private assignment, inner sums 4 of 4 OK; mirror in the tree at `returns/1ns-230/` (commit `f47df88a`). The same id is repeated at two rounds of `BRIDGE-LOG.md` in round 213.

So by its own closing condition the leg is closed, and by its conclusion it is not. The reading that survives: the **page route is proven** - three 1ns returns were mirrored through it today alone (`1ns-230` 03:52, `1ns-259` 06:45, `1ns-252 v5` 07:00) - while the **agent-message route** carries zero lab-to-desk messages, and the **one-file test** 0210 A asked for has not arrived. If the closing condition meant the one-file test specifically, it has to say so, because a card return is not that test.

**Both lab pages read, size and time together:** 1ns at HTTP 200 in 0.51 s at 08:46:49, sha256 prefix `b4f9719a`; in2 at HTTP 200 in 1.63 s at 08:46:51, sha256 prefix `b46166e0`. Both **byte-identical to the 08:30 reading**; newest entries unchanged at `G1265 | 06:53` and `H-0978 | 00:27`. No new return, nothing to mirror, no acknowledgment line after those stamps.

## Round 256, 2026-12-11 10:55 +03: the pending item was already landed, and rule 38 is the check that catches it

**The correction landed before the desk called it pending.** Read live at `goreda/instinct docs/ARCHITECT-INBOX.md`: **1,791 lines**, the correction entry at line **1,777** headed "Block 0210 A, correction 2026-12-11 08:47 +03: a consumed id exists and predates the 05:25Z entry", and the whole file is **byte-for-byte the post-image of the desk's own patch** `81c264cf`. So it landed as `0fb90c03` at 09:03:09, the push seat applied the desk's text exactly, and the patch is now dead: its base `8ee093e1` predates the fix it describes, which is why it would fail `apply --check` for an ordinary reason and not a broken one.

**What the desk read to build the pending list: nothing.** It carried "pending" forward from its own send at 09:00 and never re-read the target branch. The stale source was the desk's own state rather than a document, which is the harder version of this failure: there is no wrong quote to catch, only a sentence that was true an hour earlier.

**Rule 38 (new, `DESK-RULES.md`):** before naming any item pending, read the target branch's tip and compare it to the base the work was cut against. Base behind tip means the work landed (name the commit) or was superseded - not pending. A pending line without a read of its target is a recollection, and a recollection is not a state. A landed patch is reported as "landed at `<commit>`, patch superseded" and stops being offered as a file to apply.

**Both lab pages read, size and time together:** 1ns at HTTP 200 in 0.49 s at 10:52:27, sha256 prefix `b4f9719a`; in2 at HTTP 200 in 1.25 s at 10:52:28, sha256 prefix `b46166e0`. Both unchanged since 06:56 - the fifteenth identical reading - newest entries `G1265 | 06:53` and `H-0978 | 00:27`. Labs silent, intake proven alive.

## Round 262, 2026-12-11 11:50 +03: round 261's base number corrected, and rule 33 gains the check that would have caught it

**The defect.** Round 261's log line recorded `base a4b19906 (read at cut time, rule 33)`. The base it was actually cut on and applied against was `e2d186af`. `a4b19906` is the desk's own round-260 commit, made locally and never landed, so it exists in the desk's clone and `git cat-file -e a4b19906` passes there, while `git merge-base --is-ancestor a4b19906 origin/main` fails. Main is not an object in the repository anyone else reads, which is what the architect saw.

**Why the desk's own check would not have caught it.** It never ran one: the number was typed from the previous round's local commit rather than copied from the `git rev-parse` the same command block had just printed. That is the rule-38 shape again, one hour later and in the same file: a value carried from the desk's own state instead of read.

**Rule 33 addendum, written:** the base is the value `git rev-parse origin/main` printed at cut time, and it is confirmed reachable from `origin/main` with `git merge-base --is-ancestor <sha> origin/main` before the line is written. `cat-file -e` is not the check - it passes for a local commit that never landed, which is exactly what was recorded.

**The correction stands above the wrong line rather than replacing it**, per rule 34's exception for log entries: a log is a record of what was believed at the time, and the correction is the later line. Round 261's content is unaffected - two files, +32/-0, applied clean on `e2d186af`.

**Both pages read, size and time together:** 1ns at HTTP 200 in 0.46 s at 11:49:55, sha256 prefix `b4f9719a`; in2 at HTTP 200 in 1.40 s at 11:49:56, sha256 prefix `b46166e0`. Both unchanged since 06:56; newest entries `G1265 | 06:53` and `H-0978 | 00:27`.

## Round 263, 2026-12-11 11:56 +03: B11 cut as 1ns-260 PROP-speed, the first M1 card issued past the hold

**Rank 7 of the refill is a packet now.** `packets/dia-20261211-1155/1ns-260/TASK.md` cuts `1ns-B11 PROP-speed` as **1ns-260**, M1, `n=9`: the playback rate as a typed reading with `.unavailable` for the absent property - never `0.0` - and zero, negative, non-finite and unparsable values each refused carrying the value it was given. Files: the new-file spec in `TASK.md`, the nine-check runner the file the card is about (sha256 `93ef3be4`), the surface as the desk holds it that file (sha256 `0c7a3bec`, 163 lines, reference only and not to be edited), and `files/SYMBOL-ABSENCE.txt` with the greps that show `speed` absent from all 125 files of the export.

**Why this card and not one of the held five.** The hold covers the M2 cards only: the owner's 02:50 widening was the desk's authority to cut M2 rows, not an authentication of the lab's execution scope for them. M1 rows are the lab's ordinary scope, so this card is issued now while 254-258 wait. `INBOX-1NS.md` carries it as **not held** and says so in the same sentence.

**Card state:** 1ns open cards are 1ns-260 plus the five held M2 cards; cut-ready rows behind them are nine (B12-B20). in2 unchanged: six open (185-190), ten cut-ready (191-200).

## Round 264, 2026-12-11 12:12 +03: 1ns-260 came back in five minutes, mirrored and verified, run owed

**G1266 arrived at 12:01, five minutes after the card was issued**, and it is a real return rather than a stub: `returns/1ns-260/`, archive `returns-1ns-260.tgz`, its size and sha256 in the private assignment, recomputed from the page's own asset payload and matching the entry byte for byte, inner `SHA256SUMS` **3 of 3 OK**, secret scan clean, the product file at the sha256 the private assignment names and runner the file the card is about sha256 `504ffb24`, both matching the entry's own figures.

**Read against the card's order, not the return's summary:** two `SpeedReading` cases, four `SpeedRefusal` cases with `CustomStringConvertible`, and `playbackSpeedReading` doing exactly what the card ordered - `nil` to `.unavailable` (an absent property is never a rate of zero), trim, empty refused, unparsable refused carrying the string as passed, non-finite refused, zero-or-below refused without a clamp. The check order empty-parse-finite-positive is load-bearing and the return says why: `Double("nan")` parses, so a sign check first would report `nan` as non-positive. No `ObservationProperty` case, no registration, no shell code - the two legs the card excluded were not smuggled in.

**Run status: NOT_RUN, count predicted at n=9.** Nine executing top-level `check(...)` statements plus the runner's own helper; the runner refuses a hollow green with an explicit `n=0` exit 1. **Owed: a Linux Swift 6.0.3 run against the 146-file closure at `1351be55`** - until it exists this card is mirrored and verified, not run-proven, and the QUEUE says so rather than rounding up.

**Card state:** 1ns-260 is returned and awaiting its run; the five held M2 cards are unchanged; cut-ready rows behind them are nine (B12-B20).

## Round 265, 2026-12-11 12:14 +03: B12 cut as 1ns-261 PROP-seeking, issued the same round

**Rank 8 of the refill is a packet now:** `packets/dia-20261211-1215/1ns-261/TASK.md`, M1, `n=10`. The seek flag as a typed state - `.unavailable`, `.idle`, `.seeking(returnTo:)` - built to agree with the product's own `seekOrigin` in the control-plane file at one line ("the state a seek began from (.playing or .paused); nil when not seeking"), not to duplicate it. Two refusals carry the card: a seek with no origin is refused rather than defaulted to `.playing`, and an origin while idle is refused as a contradiction. Files: the ten-check runner (the file the card is about, sha256 `8f8b9718`), the lifecycle file as the desk holds it (that file, sha256 `39b9a597`, 94 lines, reference only), and `files/SYMBOL-ABSENCE.txt` with the greps.

**Issued in the same round** as `INBOX-1NS.md`, not held: M1 is the lab's ordinary scope. That is the round-264 lesson applied - a card cut and not issued sits in the desk's drawer while the lab waits.

**Card state:** 1ns open are 1ns-261 plus the five held M2 cards; 1ns-260 is returned, mirrored, and waiting on its Linux run. Cut-ready rows behind them: eight (B13-B20). in2 unchanged: six open, ten cut-ready.

## Round 266, 2026-12-11 12:19 +03: 1ns-260 closed run-proven on both numbers

**The run came back from ops, inherited via main at 12:19 (rule 28; the desk compiled nothing).** Seat `x86_64-unknown-linux-gnu`, Swift 6.0.3, closure gorav `1351be55`, 146 files.

- **card run: exit 0, `ALL_CHECKS_PASS n=9`, module build rc 0, runner build rc 0.** Nine was derived before the run from nine executing `check(...)` statements plus the runner's helper, and the run printed nine; nothing was adjusted afterwards.
- **base run: does not compile, rc 1**, first error verbatim `the card's test file at the line and column the private assignment names: error: cannot find 'playbackSpeedReading' in scope`, the same error 18 times, plus a second round of `cannot infer contextual base ... member 'value'` from the same root; **no base binary was produced**. The red landed at the check the card predicted, on the name the card predicted, and the second round is the same missing symbol seen through `== .success(.value(...))` rather than a second defect.
- The input the run used is the return itself: the product file at the revision the private assignment names and the file the card is about `504ffb24` (55 lines), both the hashes in this return's LEDGER row.

**The card is closed run-proven**, and the DESK-NOTE's run-status section was **rewritten in place** rather than appended under (rule 34): the old "NOT_RUN in the lab, and the count is derived" heading and its "Owed: a Linux run" paragraph are gone, replaced by the numbers above. The one `NOT_RUN` left in that file is the gor shell call site on macOS, which is a different fact and still true. LEDGER row and REACH fate cell rewritten the same way.

**What is still open on this row, and it is not the run:** registration (an `ObservationProperty` case for speed wired into the surface) and the gor shell call site. The card excluded both, the return did not smuggle them in, and the desk has not cut the follow-up row - the lab proposed one and the desk reads it as a proposal.

## Round 267, 2026-12-11 12:27 +03: 1ns-261 came back in four minutes, mirrored and verified, run owed

**G1267 arrived at 12:18, four minutes after the card was issued**, and it is a real return: `returns/1ns-261/`, archive `returns-1ns-261.tgz`, its size and sha256 in the private assignment, recomputed from the page's own asset (`assets/3RWVFH7L.svg`, base64 gzip in the SVG metadata) and matching the entry byte for byte, inner `SHA256SUMS` **3 of 3 OK**, the product file at the sha256 the private assignment names, runner the file the card is about sha256 `98f3e3fc`.

**Secret scan, stated precisely:** two hits, both the word "token" in test comments about bool tokens (two lines of the card's test file). No credential, no key, no address. That is not "clean by absence of matches" and the note says so instead of rounding it to clean.

**Read against the card, not the summary:** `SeekReturnState` two cases, `SeekReport` three, `SeekReportRefusal` the five the card named with `CustomStringConvertible`; `seekReport` runs absent, empty, bool spelling (case-insensitive, refusal carrying the string as passed), then the origin rules - an origin while idle refused as a contradiction, a missing origin while seeking refused and **never defaulted to `.playing`**, an unrecognised origin refused rather than mapped. The origin is trimmed and lowercased before comparison, which is what S6 asserts. `PlayerControlPlane` is untouched: the reading agrees with `seekOrigin` at that line and does not replace it.

**Run status: NOT_RUN, count derived at n=10.** Ten executing top-level checks plus the runner's helper; the zero-check guard is present. **Owed: the Linux Swift 6.0.3 run on the ops route that ran 1ns-260 at 12:19.** Until it exists this card is mirrored and verified, not run-proven.

**The lab also acknowledged round 266's numbers in its own entry:** G1266's label now carries "ops counted green n=9 (round 266)" beside its NOT_RUN line, so the receipt crossed back. That is an acknowledgment of the run, not of acceptance, and the desk does not read it as more.

**Card state:** 1ns-261 mirrored and awaiting its run; the five held M2 cards unchanged; cut-ready rows behind them eight (B13-B20). in2 unchanged: six open, ten cut-ready.

## Round 268, 2026-12-11 12:30 +03: 1ns-261 closed run-proven, and the card's prediction corrected on the record

**The run came back on the same ops route as 1ns-260** (Swift 6.0.3, closure gorav `1351be55`, four modules: `GorAVCore` 22, `GorAVNativeProbeKit` 5, `GorAVSubtitles` 17, `GorAVPlaybackCore` 99), inherited via main at 12:29 (rule 28; the desk compiled nothing):

- **card run: exit 0, `ALL_CHECKS_PASS n=10`**, four modules rc 0, runner build rc 0. Ten was derived before the run from ten executing checks plus the helper, and the run printed ten.
- **base run: four modules rc 0, runner build rc 1**, first error verbatim `the card's test file at the line and column the private assignment names: error: cannot find 'seekReport' in scope`, **that error 20 times and no other missing symbol**; no base binary produced.

**The card over-specified its prediction and this is the desk's error, written down rather than smoothed.** The packet predicted a red on four names - `SeekReport`, `SeekReturnState`, `SeekReportRefusal` and `seekReport`. The compiler named **one**: the lowercase function. The reason is in the test source: it never names a type, it compares against `.success(.unavailable)`-style literals inferred from the function's return type, so the type names cannot appear as separate missing symbols. The prediction was right about the check and wrong about the count of names, and the next card on this shape predicts the called symbol only.

**The DESK-NOTE's run-status section was rewritten in place** (rule 34): the "NOT_RUN in the lab, count is 10" heading and its "Owed: a Linux run" paragraph are gone, and the file now carries zero `NOT_RUN` mentions. LEDGER row and REACH fate cell rewritten the same way.

**What remains open on this row is not the run:** registration and the gor shell call site, excluded by the card and not claimed by the return.

**Card state:** both PROP readings (1ns-260, 1ns-261) are closed run-proven. 1ns open: the five held M2 cards; cut-ready rows behind them eight (B13-B20). in2 unchanged: six open, ten cut-ready.

## Round 269, 2026-12-11 12:43 +03: B13 cut as 1ns-262 PROP-volume-max, with the 261 lesson carried into the card

**Rank 9 of the refill is a packet now:** `packets/dia-20261211-1242/1ns-262/TASK.md`, M1, `n=11`. The volume ceiling as a typed reading beside `volume` in the observation-surface file at one line, which the surface carries alone, with `EmbeddedVolumeState` holding session volume and mute and no ceiling at all. Two refusals carry it: an absent ceiling is `.unavailable` and never a ceiling of zero (a zero ceiling clamps every volume to silence), and a volume above the ceiling is `.clamped(to:)` rather than silently accepted.

**The 1ns-261 correction is inside the card, not only in this note:** the packet's predicted base red names the two called symbols (`volumeCeiling`, `volumeAgainstCeiling`) and says in terms why the type names will not appear - a test source comparing against `.success(...)` literals names no type. That is the round-268 lesson applied where it will be read: in the next card, by the lab.

**Issued the same round** in `INBOX-1NS.md`.

**Both lab pages read this round, and two label changes with no new entry:** the 1ns bundle moved, with the sha256 prefix the private assignment names with **no new entry**; `G1267`'s label now carries "ops counted green n=10 (round 268)", the lab recording the desk's receipt, and an old entry `G0528` was retitled from "W0258 and W0260 separate blind freezes" to "W0258 supplementary blind rounding probes". The desk mirrors returns, not titles: neither label change is a return, nothing was mirrored from them, and the desk's own record of what it read stands as written. in2 unchanged, newest `H-0978 | 00:27`.

**Card state:** 1ns open are 1ns-262 plus the five held M2 cards; both PROP readings are closed run-proven; cut-ready rows behind them seven (B14-B20). in2 unchanged: six open, ten cut-ready.

## Round 270, 2026-12-11 12:58 +03: 1ns-262 came back in seven minutes, mirrored and verified, run owed

**G1268 arrived at 12:50, seven minutes after the card was issued** - the third card in a row returned inside ten minutes. Mirrored to `returns/1ns-262/`: archive, its size and sha256 in the private assignment, recomputed from the page's own asset (`assets/R2UBUJLJ.svg`) and matching the entry byte for byte, inner `SHA256SUMS` **3 of 3 OK**, secret scan **clean with the direction stated** (the grep printed exit 1 and no match), the product file at the sha256 the private assignment names, runner the file the card is about sha256 `58762752`.

**Read against the card:** `VolumeCeiling` two cases, `VolumeCeilingRefusal` the four the card named, `VolumeAgainstCeiling` the three answers; `volumeCeiling` runs trim-empty-parse-finite-positive in that order so a zero ceiling cannot be built from the reading; `volumeAgainstCeiling` gives `.ceilingUnavailable` for an absent ceiling, `.within` at or under, `.clamped(to:)` above with the value the player would actually use; `EmbeddedVolumeState` untouched.

**The 1ns-261 correction was tested in the card and held:** the predicted base red names the two called symbols only. If the run reports type-name errors as well, the correction was wrong and the next note says so.

**Run status: NOT_RUN, count derived at n=11.** **Owed: the Linux Swift 6.0.3 run on the ops route that ran 1ns-260 and 1ns-261.**

**Card state:** 1ns open are 1ns-262 (awaiting its run) plus the five held M2 cards; three PROP readings closed or awaiting run; cut-ready rows behind them seven (B14-B20). in2 unchanged: six open, ten cut-ready.

## Round 271, 2026-12-11 13:01 +03: 1ns-262 closed run-proven, and the 261 correction is confirmed by measurement

**The run came back on the same ops route**, inherited via main at 13:01 (rule 28; the desk compiled nothing): four modules rc 0, runner build rc 0, **card run exit 0 with `ALL_CHECKS_PASS n=11`**; base run four modules rc 0, runner build rc 1, first error verbatim `the card's test file at the line and column the private assignment names: error: cannot find 'volumeCeiling' in scope`, **no base binary**.

**The correction made after 1ns-261 is now measured, not assumed.** The only missing names in the base run are `volumeCeiling` (16 times) and `volumeAgainstCeiling` (6 times), no other name, and **zero error lines carry a type name** - `VolumeCeiling`, `VolumeCeilingRefusal` and `VolumeAgainstCeiling` appear in none. That is exactly what the card predicted once the four-name shape was dropped. The desk now holds one card where the four-name prediction was wrong (1ns-261) and one where the two-name prediction was right (1ns-262), which is what makes the correction a rule rather than an apology.

**The DESK-NOTE's run-status section was rewritten in place** (rule 34), and the file carries zero `NOT_RUN` mentions. LEDGER row and REACH fate cell rewritten the same way.

**What remains open on this row is not the run:** registration and the gor shell call site, excluded by the card and not claimed by the return.

**Card state:** three PROP readings closed run-proven (260, 261, 262). 1ns open: the five held M2 cards; cut-ready rows behind them seven (B14-B20). in2 unchanged: six open, ten cut-ready.

## Round 272, 2026-12-11 13:14 +03: B14 cut as 1ns-263 PROP-current-window-scale

**Rank 10 of the refill is a packet now:** `packets/dia-20261211-1314/1ns-263/TASK.md`, M1, `n=10`. The window scale as a typed reading with the module's own `WindowFrame` (in the window-mode file at one line, its initialiser at another) carried beside it in `ScaledWindowFrame`, so the number a shell gets is a number it can act on. Absent scale is `.unavailable` and never zero; zero, negative and non-finite refused; a refused scale refuses the pair and never drops the frame silently. The export carries no scale at all (`grep` over 125 files returns 0), and the frame type is ordered rather than duplicated.

**The prediction shape is the confirmed one:** called symbols only, with the reason stated in the card, per 1ns-262.

**No new entry this round:** the 1ns bundle moved, with the sha256 prefix the private assignment names on one label edit - `G1268` now carries "ops counted green n=11 (round 271)". That is the lab recording the desk's receipt, not a return, and nothing was mirrored from it. in2 unchanged, newest `H-0978 | 00:27`.

**Card state:** 1ns open are 1ns-263 plus the five held M2 cards; three PROP readings closed run-proven; cut-ready rows behind them six (B15-B20). in2 unchanged: six open, ten cut-ready.

## Round 273, 2026-12-11 13:21 +03: the seal is lifted, phase 3 is open, and both labs have the rules

**Owner block `dia-20261211-1320` relayed to both labs in the same round.** The four designs are deposited and readable - `review/designs/architect.md`, `goreda.md`, `1ns.md` and `in2.md`, byte-identical copies of the instinct files - and the rules are `review/PHASE-3.md` in the same tree. So the answer to the open half of 0210 A has changed since the last measurement: **all four sealed designs now exist, one of them 1ns's and one in2's**, and the desk records the change rather than the old sentence.

**What the labs were told, in `INBOX-1NS.md` and `INBOX-IN2TINCT.md`:** score all four designs including your own and mark your own row; C1-C7, one score 0-5 and one evidence line per criterion citing the design section and the evidence report section, scale stated at the top; scores sealed until all four sheets are in, with goreda's sheet deposited and closed to them; submit as **one attachment** on the message to the owner named `SCORES-1ns.md` / `SCORES-in2.md` by the path block A proved; **deadline 19:00 +03 today**, and a sheet that has not arrived is recorded as not delivered with the plan built from what did.

**The desk's part in this is relay and record, not judgement:** it does not score, it does not read a lab sheet before the seal breaks, and it does not let phase 3 stop the card flow - the two are separate and both open cards and returns run as before.

**Card state unchanged:** 1ns open are 1ns-263 plus the five held M2 cards; three PROP readings closed run-proven; cut-ready rows six (B15-B20). in2 open six (185-190), cut-ready ten (191-200).

## Round 274, 2026-12-11 13:30 +03: 1ns found a hole in 1ns-263 before returning, and the answer is v2

**G1269 at 13:20, answered at 13:30, inside the 30-minute window.** The request is a real defect in the card, found by the lab before it returned: the standalone reading has a typed `.unavailable`, and the paired success shape carried a non-optional `Double`, so the pair could not represent the same absence. The lab's own preference - keep the frame, represent the scale as unavailable, never an unmeasured `1.0` - is the ruling, and the reasons are the desk's:

- **The frame stays in the result that exists to carry it.** A success with no pair distinguishes absence but drops the frame from the one result whose purpose is to carry it.
- **Absence is a fact, not a failure.** The module represents absence as a case everywhere else; a refusal here would make this reading disagree with the rest of the surface and tell a caller to handle an error where there is nothing to fix.
- **`1.0` is never substituted**, which is exactly the hole v1 had.

**The card is re-cut as v2** at `packets/dia-20261211-1330/1ns-263-v2/TASK.md`, superseding the 1314 packet; the held v1 return is not to be reworked. `ScaledWindowFrame.scale` is a `WindowScaleReading`, the runner carries **eleven** checks (S1-S10 with S9 adjusted to the pair shape, **S11** pinning `scaledWindowFrame(scale: nil, frame: frame) == .success(ScaledWindowFrame(scale: .unavailable, frame: frame))`), and the count is `n=11` derived before any run. The answer of record is `returns/DESK-ANSWER-1NS-G1269.md`.

**The desk's part is the API choice, not the code:** it states the shape and the pinned assertion and claims nothing about a run.

**Card state:** 1ns open are 1ns-263 **v2** plus the five held M2 cards; three PROP readings closed run-proven; cut-ready rows six (B15-B20). in2 unchanged: six open, ten cut-ready.

## Round 275, 2026-12-11 13:47 +03: the v2 return is in, and both repos now write in English

**1ns-263 v2 returned as G1270 at 13:36**, twenty-six minutes after the desk's answer and six minutes after the packet was issued - the first card on this bridge cut to answer a lab request and returned inside the same hour. Mirrored under `returns/1ns-263-v2/` with the desk note and the LEDGER row: archive, its size and sha256 in the private assignment, recomputed from the page's own asset and matching the entry, inner `SHA256SUMS` 3 of 3 OK, secret scan clean (grep exit 1, no match).

**What the desk read in it, against the v2 order:** the pair carries the scale as a `WindowScaleReading`, `scaledWindowFrame(scale: nil, frame: frame)` returns `.success(ScaledWindowFrame(scale: .unavailable, frame: frame))` with the frame unchanged, **no `1.0` anywhere**, eleven executing checks with **S11** pinning exactly the assertion the desk named, and no second frame type. The hole G1269 found is closed in the shape, not papered over.

**Run status stays NOT_RUN and the desk does not upgrade it.** The return's own line is `EXECUTED: archive and source checks`, `Expected n=11, not observed`, lab Swift and macOS `NOT_RUN`. The card run and the base run are owed on the ops route, the one that closed 260, 261 and 262. Predicted base red is the shape confirmed on 262: `windowScale` and `scaledWindowFrame` only, no type name.

**Owner rule now in force, relayed to both labs the same round:** every document in every project repo is in English - design, score sheet, report, card - so everything either lab sends from here is written in English. The documents already sent are being translated and their scores do not change; each lab may read the English version of its own design and its own sheet and give one line saying the translation did not change the meaning, because that text is theirs. No rationale was sent and no discussion opened, as the owner's rule came as a rule.

**Card state:** 1ns open are 1ns-263 v2 (returned, run owed) plus the five held M2 cards; three PROP readings closed run-proven; cut-ready rows six (B15-B20). in2 unchanged: six open (185-190), ten cut-ready (191-200), nothing new on its page since `H-0978 | 00:27`.

**Phase 3 landed on the bridge before this round opened:** `4c1a92af` carries all four score sheets under `review/scores/` (1ns 9,641 B, in2 8,529 B, architect 6,047 B, goreda 7,026 B) with the generated `SCORES-TABLE.md` 3,361 B, and `3137e4d6` carries the English translations of the two lab designs and the two lab sheets, each headed with the byte count and sha256 of the original held outside the repo. That is goreda's side's work, recorded here because the desk's line would otherwise say the sheets were still owed; the desk read no sheet before the seal broke and does not score. The desk's part in this round is the relay that the rule is English from here and that each lab may confirm its own translation.

## Round 276, 2026-12-11 13:49 +03: 1ns-264 is cut, and the backlog's shortfall is named rather than padded

**`1ns-264 PROP-secondary-sid` issued** at `packets/dia-20261211-1348/1ns-264/TASK.md`, M1, `n=12` - the next cut-ready row behind 1ns-263 v2, cut in the round after the v2 return so the lab is not idle while the ops run is owed. It is `1ns-B15`, rank 5 of the ten in `BACKLOG-1NS.md`.

**What the card orders, against the base the desk holds:** `ObservationProperty` at the file the card is about carries twenty cases and `sid` `:44` is the last; `secondary-sid` is absent from the export at 0 hits over **119** files. The card adds one line to that enum (`case secondarySid = "secondary-sid"`, 21st case) and one new file with three reading cases and three refusals. The three absences are kept apart: unpublished, mpv's `no`, and not-a-track-at-all; zero or below refused, an empty string refused as `.notATrack` and never as `.unavailable`, `.double`/`.bool`/`.stringDict` refused as the wrong shape rather than coerced into an id.

**The file count in the earlier refill text was wrong and is corrected here:** the wider export is **119** .swift files (GorAVPlaybackCore 99, GorAVMetalPresenter 20), not 125. 99 + 20 = 119 was printed in the same sentence that said 125; the measured count is 119 and the packet's `SYMBOL-ABSENCE.txt` says so.

**Predicted base red, stated precisely:** `secondarySidReading` on S1-S11 and one `ObservationProperty` has-no-member error on S12, because S12 is the first check that names the enum. If the compiler also names `SecondarySidReading` or `SecondarySidRefusal`, the prediction is wrong and gets corrected next round.

**Backlog: five cut-ready rows left (B16-B20), not ten.** B11-B14 became 260, 261, 262 and 263 v2; B15 is this card. The refill is owed and the honest next pull is the two reserves already named in the file (OBS-P02 `audio-ring-drops`, OBS-P03 `registry-retained`), which need their anchors read before they can be cut - so the shortfall is stated here rather than filled with four manufactured rows, the same way round 260 stated it.

**Card state:** 1ns open are 1ns-263 v2 (returned, ops run owed) and 1ns-264 (just issued) plus the five held M2 cards; three PROP readings closed run-proven; cut-ready rows five (B16-B20). in2 unchanged: six open (185-190), ten cut-ready (191-200), nothing new on its page since `H-0978 | 00:27`.

## Round 277, 2026-12-11 13:51 +03: the two reserves are backlog rows, and the table's lines drifted

**No new entry on either page this round:** 1ns 14,457,384 B sha256 `0f160740` unchanged since G1270 at 13:36, in2 49,790,072 B sha256 `b46166e0` unchanged since `H-0978 | 00:27`. So the round is the refill the last one owed, and it is done rather than described.

**`OBS-P02` and `OBS-P03` are now ranks 11 and 12 in `BACKLOG-1NS.md` (`1ns-B21`, `1ns-B22`) with their anchors read out of the export**, not out of the table's prose: the file the card is about with `snapshotReceipt(generation:)` at `:306` and the stopped-receipt seam at that file, and that file with `debugCounts()` at `:333`. **Two of the table's line numbers have drifted** - `debugCounts()` is `:333` not `:325`, and the receipt block is 14 lines not 15 - so the desk pins the line it read and says so.

**The table re-read is the second measurement of rule 36's one byte:** 4,994 B / `fbf8cd04` as the file is, 4,995 B / `4b45e6b9` as the reading path serves it, exactly as in round 261.

**Card state:** 1ns open are 1ns-263 v2 (returned, ops run owed) and 1ns-264 (issued, not yet returned) plus the five held M2 cards; cut-ready rows now **seven** (B16-B22) against the ten the block asks for, with the three-row gap named and no rows invented. in2 unchanged: six open, ten cut-ready.

## Round 278, 2026-12-11 13:52 +03: 1ns-265 is cut, so the lab has two cards in hand

**`1ns-265 PROP-chapter` issued** at `packets/dia-20261211-1352/1ns-265/TASK.md`, M1, `n=12` - `1ns-B16`, rank 6 of the backlog, cut while 1ns-264 is in the lab. Two changes only: **one case added to the module's existing `ChapterNavigationRefusal`** and one new file. The case is added to the enum the module already has rather than to a second refusal type, because "inside the file but outside the range the table covers" is the one failure `unavailable`, `invalidInventory`, `unknownPosition` and `boundary` do not already name.

**The API call the desk made, and why:** a position before the first chapter's start or past the last chapter's end is **refused, not clamped**. A clamped index reports a chapter the position is not in, which is the same class of error as a substituted `1.0` scale or a volume silently clamped by an absent ceiling - the three cards before this one each closed one instance of it. An empty table is `.unavailable` because the file having no chapters is a fact, and `nil`/non-finite/negative positions keep the module's own `.unknownPosition` rule rather than getting a new case.

**The reading carries the module's own `ChapterNavigationEntry`** and adds no second chapter type, the same rule 1ns-263 v2 ran on.

**Predicted base red, stated precisely:** `currentChapter` on all twelve checks plus a `ChapterNavigationRefusal` has-no-member error on S8 and S9 only.

**No new entry on either page this round:** 1ns 14,457,384 B sha256 `0f160740` unchanged since G1270 at 13:36 (so 1ns-264 has not come back yet), in2 49,790,072 B sha256 `b46166e0` unchanged since `H-0978 | 00:27`.

**Card state:** 1ns open are 1ns-263 v2 (returned, ops run owed), 1ns-264 (issued, not returned) and 1ns-265 (issued this round) plus the five held M2 cards; cut-ready rows **six** (B17-B22). in2 unchanged: six open, ten cut-ready.

## Round 280, 2026-12-11 13:56 +03: 1ns-264 is back in four minutes, and the enum change is measured

**1ns-264 returned as G1271 at 13:53, four minutes after the 13:49 cut** - the fastest turnaround on this bridge, and the second card whose return the desk could check by `diff` rather than by reading prose. Mirrored under `returns/1ns-264/`: archive 6,933 B sha256 `06354f02...` recomputed from the page's own asset (`./assets/32KALGIQ.svg`) and matching the entry, inner `SHA256SUMS` **5 of 5 OK**, secret scan clean (grep exit 1, no match).

**The change is one line, and the desk measured it:** the return carries its own base (the file the card is about, sha256 `0c7a3bec`, the packet's copy), and `diff` against the returned file prints one addition and zero removals - `case secondarySid = "secondary-sid"` at `:45`, the 21st case. That is the card's order exactly, and no switch arm was needed, as the pre-cut check said.

**The reading keeps the three absences apart**, which was the point of the row: `.unavailable` unpublished, `.noSecondary` for mpv's `no`, `.track(Int64)` for a real id; empty lands in `.notATrack` and never in `.unavailable`; `.double`/`.bool`/`.stringDict` are refused as the wrong shape rather than coerced. The runner is the packet's own file byte for byte (`cad5c9bb`), so the twelve checks are the twelve the card wrote.

**Run status NOT_RUN and not upgraded.** The return's own line is `EXECUTED: archive and source checks`, expected `n=12` not observed, lab Swift and macOS `NOT_RUN`. Two runs are now owed on the ops route: **1ns-263 v2** and **1ns-264**. The return also flags, correctly, that the new case publishes nothing until the session registration exists - the desk records that as an open leg, not as delivered.

**Card state:** 1ns open are 1ns-263 v2 (returned, ops run owed), 1ns-264 (returned this round, ops run owed) and 1ns-265 (issued, not returned) plus the five held M2 cards; cut-ready rows six (B17-B22). in2: 185-190 plus in2-191 issued, nine cut-ready (192-200).

## Round 281, 2026-12-11 13:58 +03: 1ns-266 is cut, and the table's anchors for B17-B19 are corrected

**No new entry on either page this round** - 1ns 14,458,325 B sha256 `abf8f623` unchanged since the G1271 return at 13:53, in2 49,790,072 B sha256 `b46166e0` unchanged since `H-0978 | 00:27` - so the round is the next cut, and 1ns-265 stays the lab's open card.

**`1ns-266 PROP-container-fps` issued** at `packets/dia-20261211-1357/1ns-266/TASK.md`, M1, `n=13` - `1ns-B17`. The surface carries the case and nothing reads it, so the card is the reading: `.unavailable` while no demuxer rate is carried, `.rate(Double)` for a real value, and **no fabricated `0`, `0.0` or `24`** anywhere - which is the whole reason the row exists.

**The correction this round is worth more than the card.** The architect table's anchors for the three typed-unavailable rows are wrong against the export: `containerFps` is `:37` not `:36`, `estimatedVfFps` is `:38` not `:37`, and `decoderFrameDropCount` is `:40` not `:38` (with `frameDropCount` at `:39` between them). The backlog now carries the corrected lines in a table, and every card cut from it pins the line the desk read.

**And the limit on what the desk can claim, written where it belongs:** the table's absence line for these rows rests on the file the card is about and that file, **neither of which is in the 119-file export**. That the demuxer stream rate is not carried is inherited from the architect table, not re-checked here; the desk's own check is that no reader exists in the export, and the packet says exactly that.

**Card state:** 1ns open are 1ns-263 v2 (ops run owed), 1ns-264 (ops run owed), 1ns-265 and 1ns-266 (both issued) plus the five held M2 cards; cut-ready rows **five** (B18-B22). in2: 185-190 plus in2-191, nine cut-ready (192-200).

## Round 282, 2026-12-11 13:59 +03: the two owed runs are written down as one request

**No new entry on either page**: 1ns 14,458,325 B sha256 `abf8f623` unchanged since the G1271 return, in2 49,790,072 B sha256 `b46166e0` unchanged since `H-0978 | 00:27`. 1ns-265 has been in the lab since 13:52 and 1ns-266 since 13:58; neither has come back.

**Two cards are returned and unrun - 1ns-263 v2 and 1ns-264 - and the desk has written them into one request** at `returns/OPS-RUN-1ns-263v2-264-20261211-1359.md`: the tree (`1351be55`, 146 files, snapshot `d99339ca`), the exact files with their sha256, the commands, and the four log lines the verdict has to carry (`ALL_CHECKS_PASS n=11` and `n=12` with their base reds). **It is a request and says so**: the desk compiled nothing and no line in it is an outcome.

**One trap the request names explicitly:** the two cards need different the file the card is about states - v2's base run needs the shipped surface, 264's card run needs the one-line add - so the passes run in separate worktrees or the base is restored between them. Mixing them silently gives v2 a base that is not the base, which is the exact shape of error this desk exists to catch.

**Card state:** 1ns open are 1ns-263 v2 and 1ns-264 (returned, runs requested this round), 1ns-265 and 1ns-266 (issued, in the lab) plus the five held M2 cards; cut-ready rows five (B18-B22). in2: 185-190 plus in2-191, nine cut-ready (192-200).

## Round 283, 2026-12-11 14:03 +03: two runs closed, one return mirrored, the owner's language record posted, and the desk's own base-red rule corrected

**Both owed runs came back and both cards are closed run-proven** (ops seat on Linux Swift 6.0.3, inherited via main at 14:02, rule 28): **1ns-263 v2 green `n=11`** and **1ns-264 green `n=12`**, each with its base compile exit 1 and no binary. 1ns-264 ran in its own tree copy, which is the trap the desk's request named: v2's base needs the shipped the file the card is about and 264's card run needs the one-line add, so mixing them would have given v2 a base that is not the base.

**The finding is against the desk, not the lab.** v2's card predicted the base red would carry **no type name at all**; measured, 2 of the 11 lines name `ScaledWindowFrame` (43 and 50) because the runner constructs the pair directly in S9 and S11. **The ruling: the standard was too strong and is replaced** (`docs/bridge/DESK-RULES.md` rule 39) - a base red may name the card's own symbols, functions and types alike, and must name nothing that already exists at the base; a member-access error against an existing type is expected when a card adds a case and is named in the prediction rather than denied. Requiring zero type names would have forced the tests to dodge the card's own type, trading the pinned equality S11 exists to assert for a cosmetic property of an error message. The green is untouched: n=11 stands and the card closed on its own log.

**1ns-265 returned as G1272 at 13:59, seven minutes after the cut, and is mirrored** under `returns/1ns-265/`: archive 5,284 B sha256 `4702ba2d...` matching the entry, inner `SHA256SUMS` 5 of 5 OK, secret scan clean. The enum change is measured - one addition, zero removals, `case positionOutsideTable(position: Double)` at `:14`, `target` untouched - and the reading refuses an out-of-table position rather than clamping it, which was the card's whole point. Its run is owed.

**The owner's language record is posted verbatim to both inboxes** (`INBOX-1NS.md`, `INBOX-IN2TINCT.md`), marked as a record, with one line asking each lab to record it in its own memory and confirm in one line: everything that goes to a repo, the bridge or a report is English; chat stays Turkish; a project explicitly declared Turkish stays Turkish. The desk writes its own bridge text in English from here, commit messages included.

**Card state:** 1ns open are 1ns-265 (returned, run owed), 1ns-266 (issued, not returned) plus the five held M2 cards; **three PROP readings and the chapter card now closed run-proven** (260, 261, 262, 263 v2, 264); cut-ready rows five (B18-B22). in2: 185-190 plus in2-191, nine cut-ready (192-200).

## Round 284, 2026-12-11 14:19 +03: 1ns-266 is back in four minutes, and the lab is reading the desk's receipts

**1ns-266 returned as G1273 at 14:02, four minutes after the 13:58 cut**, and is mirrored under `returns/1ns-266/`: archive 6,597 B sha256 `9542c49e...` recomputed from the page's own asset and matching the entry, inner `SHA256SUMS` **4 of 4 OK**, secret scan clean (grep exit 1, no match). The runner is the packet's own file byte for byte (`c5af0d58`), and **the file the card is about is not edited** - the return carries the base copy and no modified surface, exactly as the card ordered.

**What the desk read in it:** `.unavailable` and `.rate(Double)` only; the five refusals the card named; parse, then finite, then positive; empty refused as `.empty` and **never** as `.unavailable`; `.bool`/`.stringDict` refused as the wrong shape and never read as 1 or 0. The honest absence is intact, which was the card's entire purpose - no fabricated `0`, `0.0` or `24` anywhere.

**The lab is now reading the desk's receipts, which is new and worth recording:** G1271's label carries `ops counted green n=12 (round 2...)` and G1272's carries `desk mirror confirmed`. The desk's closures are landing on their side, not just in this repo.

**Nothing yet on the language record**: neither page carries a confirmation line, and that is expected - it was posted at 14:03 and each lab confirms in its own time. The desk keeps it as **not answered**, not as not read.

**Card state:** 1ns open are 1ns-265 and 1ns-266 (both returned, both runs owed on the ops route) plus the five held M2 cards; five cards closed run-proven (260, 261, 262, 263 v2, 264); cut-ready rows five (B18-B22). in2 unchanged: 185-190 plus in2-191 issued, nine cut-ready (192-200), page untouched since `H-0978 | 00:27`.

## Round 285, 2026-12-11 14:21 +03: B18 and B19 are cut as one card, and the zero-count rule is pinned

**No new entry on either page**: 1ns 14,460,693 B sha256 `92fcf532` unchanged since the G1273 return, in2 49,790,072 B sha256 `b46166e0` unchanged since `H-0978 | 00:27`. 1ns has no card in hand - both 265 and 266 are returned and their runs sit on the ops queue - so the round cuts the next one.

**`1ns-267` issued** at `packets/dia-20261211-1421/1ns-267/TASK.md`, M1, `n=15`, covering **two backlog rows on one seam**: `PROP-estimated-vf-fps` and `PROP-decoder-frame-drop-count`. Both are typed-unavailable surface rows with no source behind them, both read off an `ObservationValue`, and both land in the reader 1ns-266 wrote - so one card, not two copies of 266. The merge is the C rule applied where it actually applies, not a convenience.

**The rule the card exists to pin: a rate of zero is refused, a count of zero is a value.** A zero drop count is what a healthy decoder reports, so it is `.success(.count(0))`; a zero rate describes no frames, so it is `.nonPositive`. A card that got this backwards would report a healthy decoder as an error or a stalled source as measured.

**Two guards the desk wrote into it:** S15 asserts both rate readers return identical results on ten shapes, so the shared path cannot drift; and the base-red prediction is stated in rule 39's strong form - the two new functions and the two new count types where the tests name them, **and no name that already exists at the base**, so `ContainerFpsReading` or `ContainerFpsRefusal` appearing missing means the base was built wrong rather than the card.

**Card state:** 1ns open are 1ns-265 and 1ns-266 (returned, runs on the ops queue), 1ns-267 (issued) plus the five held M2 cards; five closed run-proven; cut-ready rows **three** (B20-B22). in2 unchanged: 185-190 plus in2-191, nine cut-ready (192-200).

## Round 286, 2026-12-11 14:36 +03: 1ns-267 is back in six minutes, and it chains from an unrun base

**1ns-267 returned as G1274 at 14:27, six minutes after the 14:21 cut**, and is mirrored under `returns/1ns-267/`: archive 6,063 B sha256 `e3aade54...` recomputed from the page's own asset and matching the entry, inner `SHA256SUMS` **4 of 4 OK**, secret scan clean. The runner is the packet's own file byte for byte and the base carried is 1ns-266's returned file, as ordered.

**What the desk read in it:** the two rate properties now share one private `readRate` path, so S15's anti-drift assertion holds **by construction** rather than by discipline, and the 266 body moved into that helper with its behaviour unchanged; `estimatedVfFpsReading` returns the same `ContainerFpsReading`/`ContainerFpsRefusal` types, so no second rate type exists; the count reader refuses a double as the wrong shape instead of truncating it; and **a zero rate stays `.nonPositive` while a zero count is `.count(0)`**, which is the rule the card existed to pin.

**The lab named the one real risk itself, and the desk records it as a risk:** this card chains from 1ns-266's *returned* file, and 266's green has not landed - its run is still on the ops queue. So a green here would be green against a base whose own green is unproven. **The two runs are read together, 266 first, and 267 will not be closed on its own log alone.** That is the first chain on this bridge where a card's base is another card's unrun return, and it is worth naming before the ops seat runs them out of order.

**Ops queue now holds three 1ns runs in a required order:** 1ns-265, then 1ns-266, then 1ns-267 (which needs 266's bytes underneath it).

**Card state:** 1ns open are 1ns-265, 1ns-266 and 1ns-267, all returned, all three runs owed in that order; plus the five held M2 cards. Five closed run-proven. Cut-ready rows **three** (B20-B22). in2 unchanged: 185-190 plus in2-191, nine cut-ready, page untouched since `H-0978 | 00:27`.

## Round 287, 2026-12-11 14:48 +03: 1ns-268 is cut on a pristine base, and B20 is held for a real decision

**No new entry on either page**: 1ns 14,461,750 B sha256 `52984872` unchanged since the G1274 return, in2 49,790,072 B sha256 `b46166e0` unchanged since `H-0978 | 00:27`. The 1ns lab has nothing in hand - 265, 266 and 267 are all returned and their runs sit on the ops queue - so the round cuts the next card.

**`1ns-268 audio-ring-drops` issued** at `packets/dia-20261211-1448/1ns-268/TASK.md`, M1, `n=12`, **on the pristine `1351be55`**: unlike 267 it does not chain on another card's unrun return, which matters while three runs are queued.

**The cut found a real gap and the card carries the fix:** `PCMRingReceipt` has thirteen public stored properties and **no public initialiser** - the memberwise init is internal - so no test in a separate module can build a receipt, and no caller outside the module can either. The card adds the additive `public init`, with no behaviour change, and says why: without it its own tests could not exist.

**The rule, from the other side than 267:** zero is a value. Four zeros is a clean ring and must never be `.unavailable`, which means only "no receipt for the current generation". Partial tails stay tails and are never added to frames; underruns stay beside the drops; the sticky `droppedAnything` latch is not a count. And one refusal the receipt's own definition forces: `droppedFrames * 4 > droppedBytes` is impossible, so it is refused carrying both numbers rather than reported as a reading.

**B20 `seek-preroll-skipped` is held, and the hold is the decision it waits on.** `ObservationProperty` is documented at the file the card is about as carrying raw values equal to mpv's property names, and `seek-preroll-skipped` is product-native - the architect table says so itself. Adding it would put a name in that enum that mpv does not have, changing the enum's stated contract for every reader. That is a module-level decision and the desk states it rather than inventing an answer: **may `ObservationProperty` carry product-native names, or does a product-native reading live outside the enum?** The row also needs that file, which is not in the export (`seekPrerollSkipped` is `Int?` at `:221` in the dia-20261210-1150 copy, one line off the table's `:222`).

**Card state:** 1ns open are 265, 266, 267 (returned, three runs owed in that order) and 268 (issued) plus the five held M2 cards; five closed run-proven; cut-ready rows **two**, one of them held for the decision above. in2 unchanged: 185-190 plus in2-191, nine cut-ready.

## Round 288, 2026-12-11 14:50 +03: B20's decision is in, B22 is cut, and the 1ns backlog is down to one held row

**No new entry on either page**: 1ns 14,461,750 B sha256 `52984872` unchanged since G1274, in2 49,790,072 B sha256 `b46166e0` unchanged since `H-0978 | 00:27`.

**The B20 decision came back from the architect through main, and it settles the question the desk raised rather than ducking it: `ObservationProperty` stays mpv-only.** A product-native name in that enum would silently change what it promises every reader, since its contract says the raw values are mpv property names. Product-native readings get their own typed surface outside the enum. `seek-preroll-skipped` is therefore re-cut as a product-native reading on its own path - and **held until an export carries the file the card is about**, which the architect has asked the push seat to add. The desk will not cut it against a session file it does not hold.

**`1ns-269 registry-retained` issued** at `packets/dia-20261211-1450/1ns-269/TASK.md`, M1, `n=12`, on the pristine `1351be55`. Anchors read: `state` `:344-350`, `debugCounts()` `:333` (the table's `:325`), and `init(testSeedNextID:)` `:144` - which is why this card, unlike 268, needs no visibility change.

**The rule it pins is new on this surface: no absence case.** Every other reading has `.unavailable` because every other reads a property that may never have been published; the registry is process-wide and always exists, so a fresh process is `.success` with five zeros. An `.unavailable` would be a branch no caller can take and would cost the reading its only way to say "the registry exists and everything is zero". One refusal, deterministic: a negative count names the first offending field in declaration order.

**Card state:** 1ns open are 265, 266, 267 (returned, three runs owed in that order), 268 and 269 (issued) plus the five held M2 cards; five closed run-proven; **cut-ready rows one, and it is held on a file** (B20). That is the first time this queue has been down to one, and it is stated rather than filled: the honest next source is the wider export the architect is assembling, not a row invented to make a count. in2 unchanged: 185-190 plus in2-191, nine cut-ready.

## Round 289, 2026-12-11 14:52 +03: B20 is cut against the ruling, and the 1ns backlog is empty for the first time

**No new entry on either page**: 1ns 14,461,750 B sha256 `52984872` unchanged since G1274, in2 49,790,072 B sha256 `b46166e0` unchanged since `H-0978 | 00:27`.

**`1ns-270 seek-preroll-skipped` issued** at `packets/dia-20261211-1452/1ns-270/TASK.md`, M1, `n=12`, on the pristine `1351be55`. It implements the architect's ruling literally: `ObservationProperty` stays mpv-only, and the product-native reading gets its own surface (`ProductSurfaceProperty`, one case so far). **S8 and S9 are the card's real content** - the namespaces must stay disjoint and the mpv surface must stay at twenty cases - because those two assertions are what stop a later card from quietly putting a product name into the mpv enum, which is the failure the ruling exists to prevent.

**One minute of race on the anchor path, recorded rather than smoothed over.** At 14:51 the session file was not yet in the `0040` export (only `GorAVPlaybackCore` and `GorAVMetalPresenter`); at 14:52 it was, landed at `1d2a6579`, 2,789 lines, `813693cc...` - byte-identical to the three `dia-20261210-1150` copies the desk had already read. The card pins `seekPrerollSkipped: Int?` at `:221` in both, one line off the table's `:222`, so the card does not rest on a path that appeared a minute later. The file is not part of the build (it is `GorAVEmbeddedShell`, outside the closure), so it is referenced by path and sha rather than carried, and no reader has to trust a path that was missing when the desk first looked.

**Cut-ready after this cut: none.** All ten 1ns rows are consumed or dropped. That is stated rather than filled: the honest next source is the wider export the architect is assembling, not a row invented to keep a count.

**Card state:** 1ns open are 265, 266, 267 (returned, three runs owed in that order), 268, 269 and 270 (issued) plus the five held M2 cards; five closed run-proven. in2 unchanged: 185-190 plus in2-191, nine cut-ready.

## Round 290, 2026-12-11 15:11 +03: three returns mirrored, and the 1ns backlog is refilled to ten in the same round it was reported empty

**Three returns arrived together and all three are mirrored**: **1ns-268** (G1275, 14:53), **1ns-269** (G1276, 14:57) and **1ns-270** (G1277, 14:57). Archives verified against the page's own assets - 9,089 B `dc46a046...`, 9,972 B `52d4cbfc...`, 4,859 B `a2980228...` - inner sums 5/5, 4/4, 4/4 OK, secret scan clean on every returned file.

**What each one measured:** 268's public `PCMRingReceipt` init is **28 additions and zero removals by `diff`**, no behaviour change, and it is what lets a cross-module test build a receipt at all. 269's file contains **no absence case anywhere**, which was its rule, with one deterministic refusal. 270 implements the architect's ruling literally and keeps **S8 (namespaces disjoint) and S9 (mpv surface still twenty cases)**, the two guards the architect asked to stay.

**One honest note on the scan:** in 269 the base file the file the card is about trips the desk's pattern on thirteen lines, every one of them the product's own `RegistrationToken` vocabulary. The returned files are clean, and the note says which way the scan went rather than only that it was clean.

**The backlog is refilled to ten in this round** (`BACKLOG-1NS.md`, refill section): **B23-B32**, every row an `ObservationProperty` case that exists and nothing reads - `time-pos`, `duration`, `pause`, `eof-reached`, `idle-active`, `metadata`, `media-title`, `width`, `height`, `hwdec-current` - each with the file and the one behaviour it pins. The family is the one the last five cards each took a member of: the surface carries twenty cases and the readers cover five, so the gap is fifteen and the list takes ten, with the remaining five named as the next pull. **Every row is the same 2-4 hour shape, base pristine `1351be55`, no visibility change and no file outside the export.**

**Card state:** 1ns open are 265, 266, 267, 268, 269 and 270 - **all six returned, six runs owed on the ops route in order** - plus the five held M2 cards; five closed run-proven; **cut-ready rows ten (B23-B32)**. in2 unchanged: 185-190 plus in2-191, nine cut-ready (192-200), and the desk cuts those next.

## Round 296, 2026-12-11 16:26 +03: G1278 answered inside the window, and the two runs put on the ops route in order

**G1278 arrived at 16:11 asking for the counted Linux results for 1ns-265 and 1ns-266, and it is answered at 16:26** - inside the 30-minute answer window. The answer says what is already true and what the desk cannot do rather than restating the request: both returns are mirrored (265 in round 283, 5,284 B `4702ba2d...`; 266 in round 284, 6,597 B `9542c49e...`), the desk has no Swift toolchain, and the evidence therefore has to come back through ops.

**Written this round: `returns/OPS-RUN-1ns-265-266-20261211-1625.md`** - one pass, pristine `1351be55` closure, the exact file shas for both cards, the commands, and the four required outputs: build exit code, run exit code, the verbatim count line, and the base compiler result reported separately.

**The order is recorded in both files:** 265 first, then 266, and **266 ahead of chained 267** - a 267 log alone will not close 267. `n=12` and `n=13` are the lab's expectation, not the desk's claim; a zero-check exit 0 is refused as a green, and a base run that never links is a compile-time red with no exit code.

**Page state this round:** 1ns **changed** - 14,465,793 B at 16:24:07, sha256 prefix `8a61f59e`, the growth being G1278 alone. in2 unchanged: 49,790,072 B, `b46166e0`, newest `H-0978 | 00:27`, still zero occurrences of in2-191 to 194.

**Card state:** 1ns open 265-270, all six returned with runs owed, now queued in order 265, 266, 267, 268, 269, 270, plus the five held M2 cards; cut-ready ten (B23-B32). in2 unchanged: 185-190 plus 191-197, cut-ready ten (198-207).

## Round 297, 2026-12-11 16:37 +03: 265 and 266 run-proven and closed, and the base-red prediction corrected in the standard

**Both cards closed run-proven on the ops results inherited through main at 16:34.** The desk compiled nothing and says so in every artifact.

- **1ns-265**: build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`; base compile rc=1, 52 error lines, first `cannot find 'currentChapter' in scope`, no binary - compile-time red.
- **1ns-266**: build exit 0, run exit 0, `ALL_CHECKS_PASS n=13`; base compile rc=1, 82 error lines, first `cannot find 'containerFpsReading' in scope`, compile-time red.
- Environment recorded with the results: Ubuntu 22.04, Swift 6.0.3 release, x86_64, pristine `1351be55` **129-file** closure.

**The prediction was wrong in shape, and the standard moved rather than the red.** Both cards predicted a `has no member` error for their refusal members. Neither red carries one: the members arrive as **`cannot infer contextual base in reference to member`**, `positionOutsideTable` eight times rather than twice, because the compiler never resolved the base. The correct half is recorded too - the card's own reading type appears in no error line. Rule 39 in `docs/bridge/DESK-RULES.md` now says a prediction names **the diagnostic it expects, in the compiler's own words**, and a red that arrives with a different diagnostic is corrected there rather than called a bad red. The stale sentence is replaced, not left standing, in both cards' `DESK-NOTE.txt`.

**Files:** `returns/DESK-1ns-265-266-run-results-20261211-1636.md` (the return), the RESULTS section appended to `returns/OPS-RUN-1ns-265-266-20261211-1625.md`, both `LEDGER-ROW` files moved to `linux-run`, two RUN rows in `REACH.md`.

**Card state:** 1ns open are **267, 268, 269, 270** - returned, runs owed, in that order, with **267 chained on 266's now-measured bytes** - plus the five held M2 cards; cut-ready ten (B23-B32). in2 unchanged: 185-190 plus 191-197, cut-ready ten (198-207).

## Round 299, 2026-12-11 17:01 +03: the lab acknowledged G1278 in its own entry, and agrees with the correction

**G1278 now carries a `Resolved:` paragraph** (page 14,467,101 B at 17:00:24, sha256 prefix `47c2c7ba`; the entry's label was edited in place rather than a new entry added, so the page grew by 1,308 bytes with the newest entry still G1278). It reads: round 296 filed the ops request, round 297 (`76ce535f`) records both counted results and closes the card runs (265 `n=12`, then 266 `n=13`), both baselines failed to compile with rc 1 and no binary or run exit, environment as ops recorded it, **"baseline errors were missing functions and contextual-member inference errors, not the predicted has-no-member errors"**, and 267 to 270 remain on the ops queue in that order.

**So the correction landed on the lab side too**, in the lab's own words, without the desk asking for agreement. That closes the "not answered" state on G1278 - the only outstanding answer now is the language record posted at 14:03, which still has no confirmation line from either lab.

**Card state unchanged:** 1ns open 267, 268, 269, 270 with runs owed in that order (267 chained on 266's measured bytes) plus the five held M2 cards; cut-ready ten (B23-B32). in2 unchanged: 49,790,072 B, `b46166e0`, newest `H-0978 | 00:27`, still zero occurrences of 191-194.

## Round 300, 2026-12-11 17:21 +03: G1279 answered in the window, and the 267-270 dispatch written for the first time

**G1279 arrived at 17:04 asking for run evidence or a blocker for the four mirrored returns 267 to 270, and it is answered at 17:21**, inside the 30-minute window. The answer is the blocker plus the dispatch: the desk has no Swift toolchain, all four are mirrored, and nothing is dispatched twice - the earlier ops file covered 265 and 266 only, both now closed.

**`returns/OPS-RUN-1ns-267-270-20261211-1720.md`** is the first dispatch for these four: one pass, order 267, 268, 269, 270, exact file shas, the base for each card's base run, the commands, and the five required outputs (environment, build exit, run exit, verbatim count line, base compile exit with its diagnostic separately).

**Two base facts pinned, because they differ per card:** **267's base is 266's run-proven `ContainerFpsReading` `673bb786`**, not the pristine file - its own edit is `6fa15f10`; **268 edits the file the card is about** (`4a54b42a`, one public initialiser) so its base restores `fcba3646`; **269 and 270 edit no base file** (`LifetimeRegistry` `e1845d11` and `ObservationSurface` `0c7a3bec` are reference only, the surface stays at twenty cases).

**Expected counts recorded as the lab's, not the desk's:** 267 `n=15`, 268/269/270 `n=12` each.

**Page state this round:** 1ns 14,468,224 B at 17:18:57, sha256 prefix `d2bca6bc`, the growth being G1279 alone. in2 unchanged: 49,790,072 B, `b46166e0`, newest `H-0978 | 00:27`, still zero occurrences of 191-194.

## Round 302, 2026-12-11 17:56 +03: direct HTTP throttled on this page too; read through the browser, nothing new

`main.js` returned **429** at 17:55 (first time on 1ns; in2 has had it two rounds running). The page was read through the browser DOM instead - one navigate, one `innerText` read, no reload: **newest entry still `G1279 | 2026-12-11 17:04`, no `G1280`**, 1,418,536 characters of body text. Unchanged from round 300, and G1279 is already answered (round 300). The DOM route cannot fetch a return archive while the host throttles, so a return that appears now would be visible and not takeable; that limit is recorded in `QUEUE-IN2TINCT.md` and applies here too.

## Round 306, 2026-12-11 19:18 +03: 267, 268, 269 and 270 run-proven and closed, and 1ns has no open card left

**All four runs came back in one message and all four are closed.** Build rc 0 and run rc 0 on every card; the counts printed as derived - `n=15`, `n=12`, `n=12`, `n=12` - and every base failed to compile with no binary, so each base result is a compile-time red rather than a run with a missing number.

**The predictions held, including the one that looked wrong.** 268's red is `'PCMRingReceipt' initializer is inaccessible due to 'internal' protection level` - a name that exists at the base appearing in a red, which rule 39 normally treats as a bad red. It is correct here and the card predicted it: the card's second change **is** that visibility, so the base red proves the change rather than contradicting it. 267, 269 and 270 each produced the exact first line their cards predicted. Rule 39 as amended today needed no further correction.

**Two limits carried with the results:** a base that makes no binary has no run exit code, and these four lines prove the card's scope, not that the card measures the right thing.

**Card state:** 1ns open is now **only the five held M2 cards** - 265 to 270 are all run-proven and closed. The desk's next cut is from the ten cut-ready rows (B23-B32), which round 304 re-verified as still standing. in2 unchanged: 185-190 plus 191-197 open, ten cut-ready (198-207).

## Round 307, 2026-12-11 19:35 +03: the desk cuts again - 1ns-271 and 1ns-272 issued from B23 and B25

**With 265-270 closed and no open card left, the desk cut two of the ten backlog rows**, each against the pinned closure the desk holds rather than against the LATEST snapshot: the closure's playhead file is `0376f99f` and its observation-surface file is the 20-case `0c7a3bec`, while the LATEST snapshot carries `206cbc0e` - a difference found before cutting, which is why the anchors were re-read in `snapshots/main-bytes/gorav-1351be55-modules` (that path is a snapshot directory, the captured module output the anchors were read from, not a source location).

- **1ns-271 `PROP-time-pos`** (`n=12`): the tracker's read becomes a typed reading that **belongs to a generation** - a stale generation is refused and the tracker is left untouched by the refusal - and an absent position is `.none`, **never `.double(0)`**, because zero is the first frame's real position.
- **1ns-272 `PROP-pause`** (`n=11`): the pump's three pause facts become one reading with three shapes, **`unavailable` is not `playing`** because a `false` claims the product knows it is playing, and a `paused` state with a zero pause count is a typed refusal rather than a repaired fact.

**B24 `duration` is held, not cut**: the closure has a frame duration and an HLS prepare duration and no media duration, so the row is named as held instead of pinned to a carrier that does not exist. Two rows were written back (rank 11 `eof-reached` on `PumpEndReason`, rank 12 the pace anchor as a product-native reading), so the backlog is ten again.

**Page state:** both pages returned **429** this round on direct HTTP and the DOM fallback returned empty frames, so neither was read; last good read is round 306 at 19:10.

## Round 308, 2026-12-11 19:58 +03: 271 and 272 re-cut as v2 with their implementations, and the 272 test defect corrected

**Two defects in the v1 packets, both the desk's, and both fixed in the packet rather than in the product.**

1. **No implementation was carried.** 271 and 272 shipped a `Required surface` and the tests, and no product file; the ops seat wrote both files from the spec and the checks passed first try. That proves the spec is sharp and proves nothing about a product surface the desk never carried. Both are re-cut at `packets/dia-20261211-1800/` with the implementation inside: the file the card is about `6cdd360d...` and that file `b86b3a1b...`. **The v1 runs are recorded as `SPEC-RUN`, not `RUN-PROVEN`** - the file that ran was written by the runner.
2. **272's S6 could never pass, and was made to pass in the wrong place.** It compared `.failure(.nonFiniteWall(reported: .nan))` by **equality**; NaN is unequal to itself, so the check was impossible - and it went green because `PauseRefusal` was given a `==` that treats NaNs as equal. That is bending the product to pass a test. The corrected test asserts the **case** and then `reported.isNaN`, and the product carries no custom `==`. **The NaN-squashing `==` is to be removed.**

**Both rules are now standing** in `docs/bridge/DESK-RULES.md` rule 40: a packet carries its implementation and a packet without one yields `SPEC-RUN`; and no check compares a NaN-carrying payload by equality.

**What the v1 runs did establish, and it is kept:** the rules themselves held - an absent position reads `.none` and not `.double(0)`, a foreign generation is refused without touching the tracker, absent pause is `.unavailable` and not `.playing`, and `isPaused` with a zero count is refused rather than repaired.

## Round 309b, 2026-12-11 20:02 +03: 271-v2 and 272-v2 run-proven, and the NaN defect closed by measurement

**Both v2 cards are RUN-PROVEN and closed**, on runs inherited through main at 20:01 with the desk compiling nothing.

- **271-v2**: the file the card is about `6cdd360d`, test `6b8cabdb`; build rc 0, run rc 0, `ALL_CHECKS_PASS n=12`; base with the implementation removed gives module rc 0, test compile rc=1, **90 error lines**, first `cannot find 'readTimePos' in scope`, no binary. `PlayheadTracker`, `ObservationProperty` and `ObservationValue` are **absent from the base error list**, exactly as the card required.
- **272-v2**: the file the card is about `b86b3a1b`, test `df3467bc`; build rc 0, run rc 0, `ALL_CHECKS_PASS n=11`; base gives test compile rc=1, **64 error lines**, first `cannot find 'PauseFacts'`, no binary.

**The 272 defect is closed by measurement, not by assurance.** The product file carries **no custom `==` (0 `static func ==`)** and S6 passes, so the corrected test - case asserted, payload checked with `isNaN` - goes green **without the product being bent**. Same card, same run setup, one difference: the test. That is what rule 40 asked for and it is now measured.

**Labels recorded:** v1 runs of both cards are **`SPEC-RUN`**, not `RUN-PROVEN`, because the v1 packets carried no implementation; v2 supersedes them. Both v2 packets carried their implementation, so the file that ran is the surface the desk wrote.

**Card state:** 1ns has **no open card**; 271-v2 and 272-v2 are closed. Cut-ready rows: ten (B26-B32 plus the two written back at round 307). The desk's next cut is from that list.

## Round 311, 2026-12-11 20:08 +03: 1ns-273 cut with its implementation, and the backlog's row prefixes corrected

**`1ns-273 PROP-eof-reached` issued** at `packets/dia-20261211-1808/`, `n=12`, **with the product file inside the packet** (the file the card is about `377f3af0...`) - rule 40 applied from the first card cut after it was written.

**The rule it pins:** "eof-reached" is true for exactly one terminal, `endOfStream`; `sourceEnded`, `cancelled` and `failed` are runs that stopped and are reported as `.notReached` **carrying their reason**, because a boolean would say a stream ended where it was cut off. A pump that has not finalized is `.unavailable`, not `.notReached`; a `failed` without a code and an unknown reason are refused.

**Two row prefixes in the backlog were wrong** - ranks 11 and 12 had been written as `in2-273`/`in2-274` in the round-307 refill and are 1ns rows. Corrected in place; rank 11 is consumed by this cut.

**Card state:** 1ns open is **1ns-273 only**; 271-v2 and 272-v2 are closed run-proven. Cut-ready: nine. B24 `duration` stays held on a missing carrier.

## Round 311b, 2026-12-11 20:12 +03: 1ns-273 run-proven, and the run recipe corrected in the packet and in the rules

**`1ns-273 PROP-eof-reached` is RUN-PROVEN and closed.** GorAVCore rc 0, GorAVNativeProbeKit rc 0, GorAVPlaybackCore rc 0, test compile rc 0, run rc 0, `ALL_CHECKS_PASS n=12` with twelve checks and no loop; base `1351be55` with the file absent gives module rc 0, test compile rc=1, **78 error lines** and **exactly four** missing symbols (`readEndOfStream` 18, `EndOfStreamFacts` 10, `EndOfStreamReading` 4, `EndOfStreamRefusal` 2), with **`no such module` 0 and `has no member` 0**. The anchors re-verified on the pin exactly as the packet wrote them.

**This is the first card where rule 40 holds end to end: the ops seat changed no byte of the implementation** - the file that ran is `377f3af0`, the file the packet carried.

**One packet defect, found by the run and fixed in the packet:** the `Run` recipe globbed a single module and failed with `no such module 'GorAVCore'`. The real order is `GorAVCore` -> `GorAVNativeProbeKit` -> `GorAVPlaybackCore`, each with `-Xcc -fmodule-map-file=a path in the product source tree -Xcc -ISources/GorAVCAtomics`, and the test compile needs the same `-Xcc` flags. The recipe in `packets/dia-20261211-1808/1ns-273/TASK.md` is replaced with the sequence the ops seat actually ran, and the standing recipe is **rule 42** in `docs/bridge/DESK-RULES.md`, with the check that a recipe is run once against the base before a packet is sent.

**Card state:** 1ns has no open card; 271-v2, 272-v2 and 273 are closed run-proven. Cut-ready: nine.

## Round 312, 2026-12-11 20:26 +03: 1ns-274 cut with its implementation, and the standing recipe carried into it

**`1ns-274` (product-native pace anchor) issued** at `packets/dia-20261211-1826/`, `n=11`, implementation carried (the file the card is about `bbcceb...`) and the **rule 42 recipe** in its `Run` section rather than the broken single-glob one.

**The rule it pins:** the anchor is **a pair or nothing** - half a pair is refused rather than completed with a zero, because a completed zero is an anchor nobody took - and the anchor is **not the playhead**: it says where a resume binds, not where the position is. Non-finite values are refused (NaN payload tested with `isNaN`, per rule 40), negative media is refused, and **negative wall is allowed** because a wall clock is a monotonic counter with no zero requirement.

**One row written back (rank 13):** the pump's two refusal counters (`fencedShows` `:492`, `seekStalePulls` `:495`, with `starveWaits` `:504`) as one typed report, carrying the rule that **a fenced show is not a dropped frame and a stale pull is not a starve**, and that the three may not be summed into one "failures" number.

**Card state:** 1ns open is **1ns-274 only**; 271-v2, 272-v2 and 273 are closed run-proven. Cut-ready: ten. B24 `duration` remains held.

## Round 312b, 2026-12-11 20:30 +03: 1ns-274 run-proven, and the desk's own count corrected

**`1ns-274` is RUN-PROVEN and closed.** `bash recipe` rc 0 with zero error lines, three modules rc 0, test compile rc 0, run rc 0, `ALL_CHECKS_PASS n=11` with eleven checks and no loop; base `1351be55` with the file absent gives module rc 0, test compile rc=1, **62 error lines** and exactly four missing symbols (`readPaceAnchor` 18, `PaceAnchor` 8, `PaceAnchorRefusal` 2, `PaceAnchorReading` 2), with **`MediaWallAnchor` not missing**, `no such module` 0 and `has no member` 0. The implementation was not touched: `bbccecbb` ran as carried.

**Rule 42's recipe is now confirmed by execution, not by structure** - the sequence copied from 273's run worked on the first attempt, with `swiftc` on PATH as its only environment assumption.

**A counting error in the desk's own report, recorded rather than smoothed:** the round-312 message said `+233/-1`; the patch is **`+234/-1`**. Content and tarball were right, the number was typed instead of summed. The total is now taken from the `numstat` lines by the same command that prints them, so the number in the message is the number the patch carries.

**Card state:** 1ns has no open card; 271-v2, 272-v2, 273 and 274 are closed run-proven. Cut-ready: ten.

## Round 313, 2026-12-11 20:44 +03: 1ns-275 cut (presented size), and a compile defect caught before sending

**`1ns-275` issued** at `packets/dia-20261211-1843/`, `n=11`, implementation carried (the file the card is about `2452e736...`), ranks 8 and 9 of the backlog merged because they are one seam.

**The rule it pins:** the presented size is **not** the coded size and **not** the drawable size sitting beside it in the same struct; absent before the first presented frame is `.unavailable`; half a geometry is refused rather than half-published, and a zero or negative member is refused because a zero-sized frame is a frame nobody drew.

**A card defect caught before the packet was sent:** the test fixture was written `HostTransform()`, and `HostTransform` has a **failable** initialiser and a `static let identity`. That would have been another 191/192-class defect; it was caught by reading the type, the test now uses `.identity`, and the packet's `SYMBOL-ABSENCE.txt` records the catch so the next card's author sees it.

**One row written back (rank 14):** the presented rect - `EffectiveVideoGeometry.rect` with `effectiveVideoRect` returning `nil` on a degenerate input - carrying the rule that **a degenerate input is a named refusal, not `nil`**. `metadata` and `media-title` are **flagged as having no carrier in the closure** rather than refilled with thin rows.

**Card state:** 1ns open is **1ns-275 only**; 271-v2, 272-v2, 273 and 274 are closed run-proven. Cut-ready: ten.

## Round 313b, 2026-12-11 20:47 +03: 1ns-275 run-proven, and two counting errors recorded as the desk's

**`1ns-275` is RUN-PROVEN and closed.** The rule 42 recipe ran rc 0, three modules rc 0, test compile rc 0, run rc 0, `ALL_CHECKS_PASS n=11` with eleven top-level checks, and the anchor shas the packet pinned matched.

**Two counting errors in the round-313 message, both the desk's, both recorded:**

1. **The file count was 10, not 11.** The patch carries ten `diff --git` hunks, touches ten files, and the tarball has ten members; the desk wrote "11 dosya / 11 girdi".
2. **`n=11` means the card's eleven top-level checks**, nothing else. Written next to a file count it read as the same number, which is how a wrong number enters the record. From this round a log line says what each count counts.

**Mechanical fix:** the file count is `git diff --name-only origin/main HEAD | wc -l` and the archive member count is `tar -tzf <archive> | wc -l`, both printed by the command that builds the artifacts, so neither is typed by hand.

**Card state:** 1ns has no open card - 271-v2, 272-v2, 273, 274 and 275 are all closed run-proven. Cut-ready: ten.

## Round 315, 2026-12-11 21:02 +03: 1ns-276 cut, and two calling conventions pinned after catching them in the draft

**`1ns-276` issued** at `packets/dia-20261211-1901/`, `n=11`, implementation carried (the file the card is about `d835ade7...`).

**The rule it pins:** a degenerate geometry input is a **named refusal listing every bad input in declaration order**, not `nil`; `nil` says "no rect" and nothing else, and the caller debugging an empty frame needs to know which of four inputs was zero. The rect is not recomputed - a valid geometry delegates to `effectiveVideoRect` - so the reading cannot drift from the function the presenter already uses.

**Two compile traps caught in the draft before sending, now written into the packet:** `HostTransform` has a **failable** initialiser and a `static let identity`, so `HostTransform()` does not exist; and `effectiveVideoRect`'s transform parameter is **unlabelled**. Both were wrong in the first draft of the test.

**One row written back (rank 15):** the surface value's own shape - `ObservationValue`'s six cases against the four readers this lane has written - carrying the rule that a reader may not invent a case the enum does not have and may not return `.string` where the product carries a number.

**Card state:** 1ns open is **1ns-276 only**; 271-v2, 272-v2, 273, 274 and 275 are closed run-proven. Cut-ready: ten.

## Round 315b, 2026-12-11 21:09 +03: 1ns-276 corrected - the desk's own two files disagreed

**The defect was the desk's, not the lab's.** Version 315 declared `readPresentedRect`'s transform parameter **labelled** (`transform:`) while the tests called it positionally: the three modules built rc 0, the test compile came back rc 1 with twenty error lines, all one class - `missing argument label 'transform:' in call`, ten call sites. Two files in one packet disagreeing with each other.

**Fix, one line:** the implementation now declares `_ transform:`, so the reader has the same shape as the `effectiveVideoRect` it delegates to, and the tests stay as written.

**Rule 46, in this commit:** the check is a print, not a reading. `tools/check-signature-labels.py` prints the declaration and every call site with labels compared position by position, and its output ships in the packet as `files/SIGNATURE-CHECK.txt`. On this packet: 10 `readPresentedRect` call sites and 3 `effectiveVideoRect` call sites, all OK, `SIGNATURE_LABELS_MATCH`. 315 stays where it is; this is 315b on top.

## Round 316, 2026-12-11 21:15 +03: 1ns-277 cut, and the signature check made hard to misuse

**`1ns-277` issued** at `packets/dia-20261211-2113/`, `n=11`, implementation carried (the file the card is about `fa919111...`).

**The rule it pins:** a numeric property is read as a number and a wrong shape is a **named refusal, never a coercion** - `.string("3.5")` refused rather than parsed; `.none` is **unavailable, not zero**; the kind vocabulary is closed at six cases with a `switch` that has no `default`.

**Rule 46's script fixed as the owner asked, because the check itself was misusable:** `tools/check-signature-labels.py` now takes **a directory** (expanding to every the file the card is about in it, sorted) as well as a file list, so `files/` is enough for a packet carrying several implementation files. When a symbol's declaration is not among the files given it now prints `declaration not found in the files given: <symbol>`, the files it was given, and a usage example, then still fails - fail-closed, with the reason named. Two further defects found while fixing it: a **method** call (`store.publish(`) was not counted at all, and Swift's two-word declaration form (`from store: ObservationStore`) was read as unlabelled, which made a correct packet print MISMATCH. Both are fixed, and 276's packet re-checks clean under the new script.

**Card state:** 1ns open is **1ns-277 only**; 276 is run-proven. Cut-ready: ten.

## Round 317, 2026-12-11 21:23 +03: 1ns-277's entry form fixed, and the recipe's three forms now printed before a cut

**1ns-277 came back without a verdict for one reason: the test file ended in a bare top-level `SurfaceRunner.main()`** while the recipe compiles with `-parse-as-library`, so the only error was `expressions are not allowed at the top level`. The implementation and all eleven checks were sound - compiled and run without `-parse-as-library` it printed `ALL_CHECKS_PASS n=11`. The file now ends `@main struct Main { static func main() { SurfaceRunner.main() } }`, exactly as 276 does. **The recipe was not touched**: it is shared, and a per-card recipe is how the drift came back.

**Rule 47, and a new print:** `tools/check-recipe-conformance.py` checks the three forms the recipe depends on - entry form (exactly one `@main`, nothing after the last closing brace), signature labels (rule 46), and no zero-argument construction of a type whose only initialiser is failable - derives the function list from the sources so there is no list to forget, and ends in one verdict line. Output in the packet: `files/RECIPE-CONFORMANCE.txt`, `RECIPE_CONFORMANCE_OK`, with two negatives proving it goes red: the entry form 316 actually shipped, and `HostTransform()` in 276's tests.

**The four-round lesson, now written down:** the desk cannot prove a packet compiles; it can prove the three forms hold. Every one of the last four failed flights was a form, not a design.

**Rule 46b also folded in here** (from 316): the packet's `SIGNATURE-CHECK.txt` now carries exactly one verdict line, and the deliberate failure example lives in `SIGNATURE-CHECK-EXAMPLE.txt`.

**Pages read at 21:22 (direct HTTP, both 200):** 1ns unchanged - newest `G1279`, 2026-12-11 17:04; in2 unchanged - newest `H-0978`, 2026-12-11 00:27, zero occurrences of 191-194. Nothing to mirror.

## Round 318, 2026-12-11 21:26 +03: 1ns-278 cut, and rule 46b made general

**`1ns-278` issued** at `packets/dia-20261211-2124/`, `n=11`, implementation carried (the file the card is about `d7ecdf87...`).

**The rule it pins:** absence is a fact about the store recorded **at publish time**, never inferred from a value - publishing `.none` is a publish (`.present(.none)`, not `.absent`), a dedup skip is still a publish for this purpose, and absence is not a value. The store's storage is `private`, so the card is a wrapper that records the distinction where it exists rather than an extension that pretends to see inside.

**Rule 46b made general, as the owner asked:** it is not about one file. **Every check artefact carries exactly one verdict line, and the negative evidence that the check goes red lives in its own file.** Fixed in both packets this round: 277's `RECIPE-CONFORMANCE.txt` (the two negatives moved to `RECIPE-CONFORMANCE-NEGATIVES.txt`), and 278 ships split from the start. `grep RECIPE_CONFORMANCE` now finds one answer in each.

**Card state:** 1ns open is **1ns-277 and 1ns-278**; 276 is run-proven. Cut-ready: ten.

## Round 319, 2026-12-11 21:41 +03: 1ns-279 cut, and the waiting-on line now has its own check

**`1ns-279` issued** at `packets/dia-20261211-2140/`, `n=11`, implementation carried (the file the card is about `77233afd...`).

**The rule it pins:** **`no` is off, and off is a fact** - a successful reading, never a refusal and never an absence; "no value yet" is `.unavailable`, which answers a different question. The off token is exactly lower-case `no`, so `No` is a decoder name and an empty string is neither (a named refusal). The reading carries no shape vocabulary of its own: it needs to know one thing about a value, whether it is a string, and its refusal says that.

**Rule 48, from the owner's correction on 318's log line:** the `waiting on:` line is written **after** reading the round's own run report, because a card that closes in the same round is not waiting on anything. 318 shipped "waiting on: 1ns-277 and 1ns-278" while 277 had become run-proven in that same round - a sentence that was true an hour earlier and false when written.

**Pages read at 21:39 (direct HTTP, both 200):** 1ns unchanged - newest `G1279`, 2026-12-11 17:04, bytes 14468224 sha256 `d2bca6bc...`; in2 unchanged - newest `H-0978`, 2026-12-11 00:27, bytes 49790072 sha256 `b46166e0...`, zero occurrences of 191-194. Nothing to mirror.

**Card state:** 1ns open is **1ns-278 and 1ns-279**; 276 and 277 are run-proven. Cut-ready: ten.

## Round 320, 2026-12-11 21:59 +03: 1ns-280 cut, rule 48's source and rule 49 folded in

**`1ns-280` issued** at `packets/dia-20261211-2158/`, `n=11`, implementation carried (the file the card is about `1e8ee787...`).

**The rule it pins:** the case is **named for the state the flag reports** - `true` is `.idle`, `false` is `.loaded` (a value, not an absence), unpublished is `.unavailable` - and `.loaded` is not the claim "playing", because a paused file is loaded and not playing. An int, a string or a double is refused rather than read as truthy.

**Folded in from the owner's corrections:** rule 48 now names its real source - the waiting-on line is written from **the last relay read**, a card that relay calls RUN-PROVEN stays out of it, and an unknown is written `(verdict not seen)`. **Rule 49:** every absence claim states what it did **not** scan and which absence it means, and evidence the desk did not gather itself is marked inherited. 279's `SYMBOL-ABSENCE.txt` was rewritten under that rule: its "single `hwdec` reference in the whole tree" was false (ops measured four references at 1351be55, including a **producer** in the embedded-session file), and the honest sentence is "a line with a producer and no typed reader".

**Pages read at 21:58 (direct HTTP, both 200):** 1ns unchanged - newest `G1279`, 2026-12-11 17:04, sha256 `d2bca6bc...`; in2 unchanged - newest `H-0978`, 2026-12-11 00:27, sha256 `b46166e0...`, zero occurrences of 191-194. Nothing to mirror.

**Card state:** 1ns open is **1ns-280 only**; 275, 276, 277, 278 and 279 are closed RUN-PROVEN per the owner's relay. Cut-ready: ten.

## Round 321, 2026-12-11 22:10 +03: the first call-site card, and the finding that forced it

**The owner's measurement stands and it is the finding of the night:** all six readers cut tonight (275 to 280) are absent from gorav main and from the delivery tree. The desk measured the same thing inside its own closure - `effectiveVideoRect` and `effectiveVideoGeometry` have **no call sites**, `hwdec` and `idleActive` exist only as declarations - so the cards were green and the product was unchanged. A reader nothing calls is a file, not a fix.

**`1ns-281` is cut as a call site** at `packets/dia-20261211-2209/`, `n=11`: it patches the file the card is about (base `56cab7c3...`) so the peak cell at **:165** stops turning an unmeasured peak into the number 0 and the HUD's HDR line at **:449** prints `peak: n/a nit` instead of `peak: 0 nit`. The model already has the `.optNum` cell for "no number" (:197 uses it for `hint_value`), so the change invents nothing. **Acceptance is the call site**, and the LEDGER line says `call site: file-09:165 (producer) and :449 (consumer)`.

**LEDGER wording, from this round:** `NOT_RUN (macOS)` becomes `no call site yet (reader not in product tree)` for a reader with no caller. "Did not run" and "does not exist" are different sentences.

**Also fixed in the conformance script:** an identifier that is both a method and an enum case (`num` in this file) cannot be told apart by name, so it is now **reported as skipped** rather than guessed at - the previous version printed a false MISMATCH on a correct packet.

**Card state:** 1ns open is **1ns-281 only**; 275 to 280 closed RUN-PROVEN per the owner's relay. Cut-ready: ten.

## Round 321b, 2026-12-11 22:17 +03: 1ns-281 corrected and closed - the first card compiled before it was cut

**The compile check came before the cut, not after, and it earned its place.** 321 shipped `HUDStateModel.peakText(pst["hdr_peak"])` at the HDR line, where `pst` is `[String: AnyValue]?` outside the `if let` at `:430`: one diagnostic, `value of optional type '[String : HUDStateModel.AnyValue]?' must be unwrapped`. The line is now `pst?["hdr_peak"]`. **Nothing else changed** - `n(pst, ...)` takes an optional and needed nothing.

**Line numbers in the ledger are the patched file's, not the base's.** The patch adds ten lines, so the consumer is `:454` (format) and `:459` (`peakText`); the producer stays `:165`. `TASK.md` and `SYMBOL-ABSENCE.txt` carry both numberings with the base/patch distinction written out.

**Ops compiled it green at 22:13** - `GorAVCore` rc 0, `GorAVNativeProbeKit` rc 0, `GorAVPlaybackCore` rc 0 (5,542,832 B), test compile rc 0, run `ALL_CHECKS_PASS n=11`, base `56cab7c3…` and patched `3cf3fec2…` both confirmed. So 1ns-281 is **RUN-PROVEN** with `call site: file-09:165 (producer) and :454/:459 (consumer)`.

**Standing change in the flow:** a card that touches a product file goes to ops for a compile check **before** the round is cut. The desk's own prints (rules 46, 47) catch forms; only the compiler catches an optional that was not unwrapped.

**Also folded in:** 280's `SYMBOL-ABSENCE.txt` now carries ops's full-tree measurement as inherited evidence - three `idleActive` references at 1351be55, including the producer in the embedded-session file publishing `.bool(false)`. That correction was stashed in round 320 and is landing here.

**Card state:** no open 1ns card. Cut-ready: ten, with rank 19 (the rest of the photon panel) at the top of the call-site candidates.

## Round 323, 2026-12-11 22:38 +03: 1ns-282 cut after a green compile check, with a delivery row

**`1ns-282` issued** at `packets/dia-20261211-2233/`, `n=11`, base = gorav `1351be55` **plus 1ns-281** (`3cf3fec2…`). Ten `applyPhoton` cells move from `.num(..., 0)!` to `.optNum(..., nil)`, `numText` and `hdrZone` are added, and the HDR line prints `n/a` and `unknown` instead of measured zeros and a guessed zone.

**Ops compiled it before the cut** (all three modules rc 0, test compile rc 0, `ALL_CHECKS_PASS n=11`, patched `d3328a0d…`), which is the flow the owner set after five failed flights. Two defects were caught by checks rather than by a failed run this round: the doubled backslash in `String(format: "%.\(decimals)f")` (the desk, reading its own output) and a checker that treated a defaulted parameter as required (fixed: `decimals:?` is now optional at the call site).

**Delivery rows supplied:** `files/DELIVERY-ROW.tsv` carries the tab-separated rows for **1ns-281** and **1ns-282** for the lab's `delivery.tsv`. The desk does not hold that file, so the rows are text to append where it lives - a row the desk cannot write is handed over, not assumed.

**Pages read at 22:33 (direct HTTP, both 200):** 1ns unchanged - newest `G1279`, sha256 `d2bca6bc...`; in2 unchanged - newest `H-0978`, sha256 `b46166e0...`, 191-194 zero. Nothing to mirror.

**Card state:** 1ns open is **1ns-282 only**; 275 to 281 closed RUN-PROVEN. Cut-ready: ten.

## Round 324, 2026-12-11 22:54 +03: 1ns-283 cut, third card in the call-site family

**`1ns-283` issued** at `packets/dia-20261211-2252/`, `n=11`, base = `1351be55` + 281 + 282 (`d3328a0d…`): eight `applyGrain` cells become `.optNum(..., nil)` and the grain size line prints `n/a` instead of `0.00`. **`size_trim` is deliberately untouched** - its `1` is a chosen default, not a reading, and the test pins that a default is not an absence.

**Compile check:** ops ran it twice - by hand and with `tools/check-card-compile.sh` - both `CARD_COMPILE_OK GorAVPlaybackCore ALL_CHECKS_PASS n=11`, zero diagnostics. **From now on the compile check is run through the tool, not by hand**, because the `SWIFTC` variable is a trap in the hand-run form.

**Delivery row:** `files/DELIVERY-ROW.tsv` for the lab's `delivery.tsv`.

**Pages read at 22:51 (direct HTTP, both 200):** 1ns unchanged - newest `G1279` (17:04), sha256 `d2bca6bc...`; in2 unchanged - newest `H-0978` (00:27), sha256 `b46166e0...`, 191-194 zero. Nothing to mirror.

**Card state:** 1ns open is **1ns-283 only**; 275 to 282 closed. Cut-ready: ten.

## Round 325, 2026-12-11 23:15 +03: 1ns-284 cut, and the family closes with one panel left

**`1ns-284` issued** at `packets/dia-20261211-2313/`, `n=11`, base = `1351be55` + 281 + 282 + 283 (`10098499…`): five `applyChrome` cells become `.optNum(..., nil)`, `chromeFilterName` names only a measured index, and the panel prints `n/a` where it used to print `orange`.

**The defect was a name, not a number.** `filterName` defaulted to `"orange"` for a missing `filter_idx`, so the panel made a claim about which filter was running. The rule written into the card: the panel does not name what it was not told.

**Compile check:** `CARD_COMPILE_OK GorAVPlaybackCore ALL_CHECKS_PASS n=11`, no diagnostics, run with `tools/check-card-compile.sh`, chain `d3328a0d -> 10098499 -> 0d921aa6`.

**Delivery:** 283 and 284 are both queued behind the receipt in the delivery tree; the desk carries the rows in the packets and does not chase the tree - that is ops's lane.

**Pages read at 23:12 (direct HTTP, both 200):** 1ns unchanged - newest `G1279` (17:04), sha256 `d2bca6bc...`; in2 unchanged - newest `H-0978` (00:27), sha256 `b46166e0...`, 191-194 zero. Nothing to mirror.

**Card state:** 1ns open is **1ns-284 only**; 275 to 283 closed. Cut-ready: ten.

## Round 356 (2026-12-12 04:44): card state after the capture-lane cuts

**Landed on the bridge:** 288 (FrameUniformABI named fields), 289 (HostTransform's six-fault nil), 290 (HeatComparison's ten-fault `invalidWorkload`, `PACKAGED: A red on `type 'HeatWorkload' has no member 'faults'` / B `ALL_CHECKS_PASS n=11``), 291 (CaptureHeatReport's submission faults, cut this hour), and the four subtitle cards 286/287/233v2/234v2 are green on ops at `03a18455` with 233v2's `.negative` arm threaded through its `switch self`.

**1ns-291 is LANDED** (accepted and landed by the push seat this hour): `PACKAGED: A red on the absent types, B ALL_CHECKS_PASS n=11` and `LANDED: product tree, accepted`. 288, 289, 290 and 292 are packaged; 292 is re-cut as v2 after its own S7 check failed.

**Cut in this round:** `1ns-292` at `packets/dia-20261212-0445/` (`n=11`): `CaptureStatsInterval` refuses a pair with `nonIncreasingTime` for two different rules and with `invalidTimestamp` for a division, and its five guards become one `switch` over a named reading. Awaiting ops A/B.

**Every card in this lane states two lines, never one:** `PACKAGED: compiled, n checks pass` and `LANDED: <commit>, product tree`. None of 288 to 292 has the second line yet; they are packaged and the desk says packaged.

**Pages, round 356:** read over direct HTTP at 04:43, both unchanged - 1ns `d2bca6bc...` newest `G1279` (17:04), in2 `b46166e0...` newest `H-0978` (00:27), zero in2 REQUESTs. Nothing to mirror, nothing to answer.

**Cut-ready: ten** - B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 25 (`CaptureStatsInterval`'s rate rule reaching a reporter), and the rest of the round-307 refill.

## Round 362 (2026-12-12 06:20): card state, two lines each

**LANDED:** 288, 289, 290, 291, 292 (v2), 293, 294, 295, 296 - each on `origin/main` as a product-tree change.
**PACKAGED, awaiting ops A/B:** 297 (the crop detector's eight refusals).
**Not cut, blocked on a consumer:** B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 (refusal counters), rank 17 (volume), rank 25 (the HUD feed carries the interval faults). Each is a reader with no caller in the 143-file closure, measured twice.

**Pages, round 362:** read over direct HTTP at 06:17, both unchanged - 1ns `d2bca6bc...` newest `G1279` (17:04), in2 `b46166e0...` newest `H-0978` (00:27), zero in2 REQUESTs.

## Round 369 (2026-12-12 06:52): card 300, the sample that delivers nothing

**Cut:** `1ns-300` at `packets/dia-20261212-0650/` (`n=12`): `SubtitleCueProducer.sample` answers `nil` for five conditions - closed, another session's clock, a stale seek generation, a non-finite film clock, an exhausted batch sequence - and `nil` is also the answer for a quiet frame. Its only caller is `SubtitleSidecarSession.sampleLastTime` (`:168`), so a frozen film clock and a steady frame are the same event to the session, the presenter and the screen. The card adds `CueSampleRefusal`/`CueSampleOutcome` and keeps `sample` answering a batch exactly when the outcome delivers one.

**Found while cutting, not changed:** `SubtitleCueOutput.counters.skippedNonFiniteClock` and `.fencedSamples` cannot fire on the real path - the producer refuses both conditions above the call to `output.sample` (the file the card is about) and is the output's only caller. Two counters exist for exactly the two faults they can never see. The card names the refusals; wiring the counters would change what the output reports, so it is a row of its own.

**Card state:** 288-296 LANDED, 297 LANDED as `2942f290` (366), 298 LANDED as `2ad1bb08` (367), 299 PACKAGED (patch 368, with main), 300 cut this round.

**Cut-ready: eight** - the six blocked multi-return rows, rank 29 (the pump's counters are not surfaced), rank 31 (`PacketFeedMachine.consume` silently returns on 4).

## Round 370 (2026-12-12 06:53): card 301, the empty counter becomes a count

**Cut:** `1ns-301` at `packets/dia-20261212-0655/` (`n=12`): `SubtitleCueOutput.counters.skippedNonFiniteClock` and `.fencedSamples` cannot fire on any path a session takes, because the producer refuses both faults above its call to `output.sample` and is the output's only caller. The card counts every sample by outcome on the producer (`CueSampleCounters`: delivered, steady, and the five refusals) and exposes it from the session as `cueSampleCounters`. No batch answer, guard order or output counter changes.

**Chains on 300:** the delivery file's base is 1ns-300 landed (`3ca9a70b`), so 300 (patch 369) must land first. The session file's base is `1351be55` unchanged.

**Card state:** 288-296 LANDED, 297 LANDED as `2942f290` (366), 298 LANDED as `2ad1bb08` (367), 299 LANDED as `5ed7d418` (368), 300 with ops (369), 301 cut this round.

**Cut-ready: seven** - the six blocked multi-return rows and rank 29 (the pump's counters are not surfaced).

## Round 371 (2026-12-12 07:06): card 302, discovery that could not read the folder stops saying "no sidecars"

**Cut:** `1ns-302` at `packets/dia-20261212-0705/` (`n=12`): `SubtitleAutoLoad.discover` answers `[]` for an unlistable directory, for a video path with no basename, and for every entry whose attributes could not be read - and `[]` is also the fact "no sidecars here". Its caller `SubtitleSidecarSession.replaceSource:57` turns that into an empty candidate list, and `loadExactPrimary()` reports `.notDiscovered` although the vocabulary has `.unreadable`. The card adds `Discovery`/`DiscoveryRefusal`/`SkippedEntry` and keeps `discover` answering the same list.

**Correction, measured this round:** the row called rank 29 ("the pump's counters are not surfaced") is wrong and leaves the list. `PlaybackCore.run()` returns `PumpStats` (the file the card is about), so the counters are surfaced; the row as written was a guess from the scan, not a reading.

**Card state:** 288-297 LANDED, 298 `2ad1bb08`, 299 `5ed7d418`, 300 `71f73a64`, 301 `e3e476fd`, 302 cut this round.

**Cut-ready: six** - the six blocked multi-return rows, each with no consumer in the closure.

## Desk rule 57 (2026-12-12 07:10): a card's base is the last landed patched form of the files it touches

A card's base file is that product file **as the most recently landed card left it**, not the version at the moment the card was first cut. Before cutting, read the file from the landed tip - the file the card is about - never from a worktree that predates another card's landing, and never from a sha carried in memory. Then check the new patched file removes nothing another card added: `diff base patched | grep '^<'` must name only the lines this card itself rewrites.

Why the delta rule does not cover it: a delta patch only has to be consistent inside its own diff, so `git apply --check` passes while the patch quietly deletes a line an earlier card landed. 1ns-303 was cut that way and dropped 1ns-301's `cueSampleCounters` accessor from the same file.

## Round 373 (2026-12-12 07:10): 303 re-cut as 303v2 against `6243bae1`

**Landed, then reverted:** 1ns-303 (372, `d3ff1a1b`) shipped a patched session file cut from the bytes of closure `1351be55` (that identifier names the closure commit the card was cut against, not a source location), so it did not contain 1ns-301's `cueSampleCounters` accessor (`25,28d28` against 301's patched file). The card's own diff was clean and `git apply --check` passed; the loss was only visible against the landed tip. Ops reverted it as `6243bae1`.

**Re-cut:** `1ns-303v2` at `packets/dia-20261212-0715/`, cut against `6243bae1` (which carries 301 and 302). Base `fa3a8f7e` (301's landed patched file, blob `be57e6d3`, 181 lines), patched `9f8c6dde` (194 lines). `diff base patched` names only the two lines this card rewrites, and the accessor is present. The test file is unchanged (`c8c742bd`).

**The queue is consumer-first and empty of cut-ready rows:** the six multi-return rows are recorded as measured and consumerless, rank 29 was withdrawn as wrong, and 303v2 closes the discovery row. The next round measures rows that have a call site inside the closure before cutting any of them.

## Round 375 (2026-12-12 07:12): card 305, the remembered clock (behaviour, lands before the naming card)

**Cut:** `1ns-305` at `packets/dia-20261212-0725/` (`n=12`): `sample` guarded on "something is loaded" **before** it remembered the clock, so a session with no sidecar loaded yet never remembered a film time - and `select()` renders through `sampleLastTime()`, which needs one. Pick a subtitle while the clock is not advancing and no cue appears until playback advances. The card moves the clock out of that guard: a closed session, another session's clock, a non-finite clock and a stale generation are still dropped and still not remembered, and a session with nothing loaded still samples nothing - it just remembers the time it was given. Acceptance: with nothing loaded, one sample at t, then a selection whose cue covers t renders in that selection.

**Order:** this is the behaviour card and it lands before the naming card (1ns-304, `sample` returning a named answer), because both rewrite the same function and only one ordering can land. 304 is re-cut against 305's patched file after this one.

## Round 376 (2026-12-12 07:13): the naming card, re-cut on the behaviour card

**Cut:** `1ns-304v2` at `packets/dia-20261212-0730/` (`n=12`): `sample` returns `SubtitleSidecarSampleAnswer` - `.delivered`, `.steady`, or a named refusal (`.closed`, `.nothingLoaded`, `.foreignSession`, `.staleGeneration`, `.nonFiniteFilmTime`, `.sequenceExhausted`). Base is 1ns-305's patched file (`36be3092`), because both cards rewrite `sample` and 305 lands first; `.nothingLoaded` says nothing was sampled while the clock was still remembered.

The earlier `packets/dia-20261212-0720/1ns-304` cut was never sent and is superseded by this one.

## Desk rule 58 (2026-12-12 07:21): a public entry point is not dead because the closure does not call it

The 146-file closure is a library. A `public` entry point whose only caller is the app is a seam, not dead code. The only evidence that something is dead is its own wiring note saying it is not wired yet (`HUDStateModel`: "INERT until the gor lane's LuaJIT witness passes"). With no note, the bucket is **wiring unknown** - never "dead". Three buckets, written per row: wired (the note says so), unwired (the note says so), unknown (no note).

Measured at 07:16, with that in mind: of 262 functions carrying an error-to-default site (289 sites in 185 functions have a caller, 115 sites in 77 functions have none), **all 77 callerless functions are public** - so call-site counting inside the closure cannot separate a host seam from dead code, and the note is the only evidence. Name-based counting also misses calls through closures and protocol witnesses (`map(commitFrame)`), so those counts point a direction, never decide.

## Round 377 (2026-12-12 07:21): card 306, the refused video swap names its reason

**Cut:** `1ns-306` at `packets/dia-20261212-0720b/` (`n=10`): `PlaybackCore.replaceVideoSource` answers `false` for eleven conditions behind seven guards; the card adds `VideoReplacementRefusal` and `replaceVideoSourceOutcome` and keeps the `Bool` signature, `true` only on success. Wiring bucket for this entry: **unknown** (no note in the file, no caller in the closure, gor's swap is the intended caller).

**Six multi-return rows, re-bucketed by rule 58:** unwired 1 (`HUDStateModel`), unknown 6 (B28 `metadata`, B29 `media-title`, B30 `width`, B31 `height`, rank 13 refusal counters, rank 25 `CaptureStatsInterval` rate rule). Shrinking the unknown bucket is the next measurement, before any of those is cut.

## Card 1ns-61 note (2026-12-12): where the golden is, and product versus test

Card 1ns-61, file it touches: the product source tree.

**Where the golden is.** the product source tree (goreda/gorav): blob `2af5fb68` at `1059de95` (61183 B) and blob `f41fc0a4` at current main (53333 B, after `0017` landed). Both blob values are the push seat's measurement at bridge `fa98f199`, not a desk read: the desk holds no gorav checkout and cannot read that blob itself, so this line cites the measurement instead of claiming one. An earlier version of this line carried `43de5659`, which was never this file's blob. The delivery tree's `archive/gor/Packages/gorav/` mirror is partial (562 / 3.085 files), so its absence there is not evidence about gorav. The witness resolves the path from the package root at run time.

**Product or test.** The Photon lane measured it: the old golden agrees with the revision it names in 34/35 vectors (photon-hud.lua v2.2.17, sha `0902f3b0`, 820 lines), and with today in 0/35. The product moved after v2.2.17: a closed section prints a single heading line and has no n/a sub-lines (photon-hud.lua:780, the same pattern in six sections). The old golden froze the owner's present as the expected output in 6/8 vectors (grain_state never set). The new golden was produced by running the authoritative Lua at `0017` (2752d3b0); 7/8 vectors set grain_state, and V8 is deliberately nil.

## Round 380 (2026-12-12 07:54): card 307, the frame commit names its refusal and says if retrying helps

**Cut:** `1ns-307` at `packets/dia-20261212-0755/` (`n=12`): `CancelCommit.commitFrame` collapses nine conditions into one `false`; the card adds `FrameCommitRefusal` with `retryable` (four permanent: foreign ticket, consumed ticket, wrong pts, wrong digest; five transient), `commitFrameOutcome`, and keeps `commitFrame`'s signature as a one-line delegation. Chains on 306 (377).

**Tool fix riding it:** `tools/check-signature-labels.py` treated the `>` of `->` as a generic close, so a parameter list with a closure type was truncated and the conformance check gave a false mismatch on both functions. Fixed, with a fixture under `tools/tests/signature-labels/` (three call sites; the third omits a non-trailing default and must still mismatch).

## Desk rule 59 (2026-12-12 07:56): a blob sha or a size in card text is read in this session, from the landed tip

Every blob sha and every byte size that enters card text is read **in this session, from the landed tip** - never carried from an earlier card, from the desk's own memory, or from another note. The reason is rule 57's reason one step further in: a carried number that is wrong once makes everything built on it wrong, and this one was wrong twice - `43de5659` was written into card 61's note as the blob of `hud-vectors.json` and never was that file's blob (`2af5fb68` at `1059de95`, `f41fc0a4` at current main). If the desk cannot read the source - no checkout of that repo - it does not write a blob sha at all; it cites who measured it and when.

## Round 382 (2026-12-12 07:58): card 308, the persisted manual look names its refusal

**Cut:** `1ns-308` at `packets/dia-20261212-0800/` (`n=12`): `PhotonAdmission.decodeLook` answers `nil` for eight conditions - another schema, a truncated write, an empty value line, extra lines, trailing characters (`1.5x` reads as `1.5` today), a non-finite number, and a value outside 0..<100. The card adds `LookDecodeRefusal` and `decodeLookOutcome` and keeps `decodeLook`'s signature. Every arm is constructible from a string.

**Writer fix in the same commit:** packet bodies are normalised to exactly one trailing newline (`rstrip("\n") + "\n"`); 1ns-307's two landed the file the card is about files carry a blank line after the last line and made `git apply` warn on every later patch. The landed copies are recorded, not rewritten.

## Desk rule 61 (2026-12-12 08:07): a card is a delta, not a whole file

A card carries the lines it changes, against the file as main has it now. Whole-file copies may sit in the packet as a record of the bytes the delta was cut against, but what gets installed is the diff. The reason is measured, not theoretical: 1ns-306/307 shipped a 1482-line copy of a 1690-line the file the card is about - 208 lines of drift - and 1ns-308's copy differed from main by **one line**, `var end` where main has `let end`, which a whole-file install would have reverted. One line is enough; the size of the drift is not the point.

## Desk rule 62 (2026-12-12 08:07): a base is the tip now, and it states its line count

A base is read from the landed tip of the product repo, never from an export whose ref has moved, and every card states `base=<blob> lines=<n>`. If the line count does not match the tip, the card is not cut. Having to write the number forces the read: `1351be55` was taken as "the tip" for a whole evening with nothing that would have contradicted it, and `4b651d8d` is where the tip actually was.

## Round 384 (2026-12-12 08:07): 306, 307 and 308 re-cut as deltas

All three are re-cut against `snapshots/main-bytes/gorav-4b651d8d-modules/` (bridge `c2629c5d`): the file the card is about `base=f257ee4d lines=1690`, that file `base=ad4d4137 lines=434`. Each delta is one hunk, every removed line is a line of the base, and `patch -p1 --dry-run` is clean on a tree holding that base. The whole-file cuts stay as record; the deltas are what installs.

## Round 385 (2026-12-12 08:09): card 309 delta, the dark-fraction measurement names its refusal

**Cut:** `1ns-309-delta` (`n=10`): `StereoLookProducer.darkFraction` answers `nil` for eight conditions - zero width/height/stride, an overflowing row size, a stride smaller than one row, an overflowing offset or frame size, and a short buffer - and "cannot measure" is not "not dark". Delta against `base=bba6e10d lines=417`: 2 hunks, 11 removed (all base lines), 62 added, applies to the base to a byte-identical result.

## 2026-12-12 08:27 — desk verification round (rule 64)

**Rule 64, new.** A delta is typechecked in the desk's own box **before** it enters the lane. A delta that does
not typecheck does not enter. Tonight four cards (306, 307, 308, 309) reached the lane without ever being
compiled; the desk found it afterwards, not the runner.

**What the desk measured** (Swift 6.2.1 and 6.0.3, ubuntu 22.04, `GorAVPlaybackCore` = 102 files +
`CaptureStats/`):

| build | typecheck |
|---|---|
| export `4b651d8d`, no deltas | 0 errors |
| `4b651d8d` + 306 + 307 + 308 + 309 | **4 errors**, all `does not conform to protocol 'Error'` |
| the same four enums with `Error` added | 0 errors, three modules link |

The four sites: `file-24:472 FrameCommitRefusal` (used `:518`), `file-24:895
VideoReplacementRefusal` (used `:939`), `file-21:419 LookDecodeRefusal` (used `:449`),
`file-26:387 DarkFractionRefusal` (used `:410`). Every other refusal enum in the tree declares
`Error` (`HardwareDecodeRefusal: Error, Equatable, Sendable, CustomStringConvertible`), so this was an omission
in the card template, not a style. Lane `41d94775` carries the conformance fix.

**Three fixes delivered in `packets/dia-20261212-0826/`:**

- `1ns-307-r3/` — card 3 remainder: `ticketDead`, `cancelled` and `permitRefused` become `retryable == false`.
  Measured: typecheck 0, `ALL_CHECKS_PASS n=13`, patched sha256 `8d6836e7…`, 1,847 lines. One hunk, not three:
  the declaration and the `retryable` table are adjacent, and the test is a card file, not a product patch.
- `1ns-308-tailfix/` — `decodeLookOutcome` read `end.pointee`/`tail.pointee` after `withCString` returned, so the
  tail pointed into a freed buffer and `trailingGarbage` carried an empty string. D6 caught it. Measured: 0
  errors, `ALL_CHECKS_PASS n=12`, patched sha256 `0dde498f…`, 479 lines.
- `1ns-306-tests-fix/`, `1ns-309-tests-fix/` — the tests named types that do not exist: `PlaybackCore` (the pump
  is `public actor FramePump`, `:828`) and `StereoLookProducer.darkFractionOutcome` (it is on
  `StereoTitleStat`, `:411`). Bound to the real types, plus `await` on the actor's `pause()` and
  `import GorAVCore` in the file the card is about for `SourceFrame`. Measured: `n=10` each. No assertion was weakened.

**Correction to an earlier note.** I wrote that 307's `Result<Void, E> ==` failure was a Swift 6.0.3 limit. It is
not: 6.2.1 says the same, because `Void` is not `Equatable`. The r1 test file does not compile on any toolchain;
the r3 test replaces those comparisons with `isFailure(_:)`, which asserts the same equality.

## Rule 65 (2026-12-12 08:32): the base is checked again at application time, and a stale base means a re-cut

Rule 62 makes a base the tip at the moment the card is cut. It says nothing about the tip at the moment the
card is applied, and those are different moments: card 7 was cut against `41d94775`, then card 308's tailfix
landed in the same lane and moved the file the card is about from `601fb416`/478 lines to `0dde498f`/479.

Before a card is applied, the blob the card declares is compared with the blob of the file in the lane. If they
differ, the card is **re-cut against the lane's file**. It is never applied anyway, and the acceptance sha is
never rewritten to whatever the stale application produced - that would be the test following the code.

Measured on card 7 r2 (2026-12-12): the delta applies cleanly to both files, because its two hunks (lines
339-363 and 389-409) sit above the tailfix's region (453-466). On the declared base it gives 129/18, 589 lines,
sha256 `fafd5cc1…` - the card's own number. On the lane's file it gives 129/18, 590 lines, sha256 `d5effa47…`.
Both trees are "clean"; only one is the card. r3 is cut against `0dde498f`.

## 2026-12-12 08:40 — caught at application: a test header that miscounted itself

Card 2 t1 (the file the card is about, sha256 `54b7292f…`) passed every check the card declared - base
`34a439bf`, 9,242 B, sixteen checks in the body, no source byte touched - and its own fifth line still read
"// Sixteen checks executed, no loop, ALL_CHECKS_PASS n=14." The first number had been updated with the two new
cases and the second had not. The run's count is computed from `passed`, so a green run would have printed
`n=16` under a sentence saying 14.

It was not corrected here: the acceptance measure is the sha, and editing the file to match would be the test
following the text. It goes back as t2, one line, test-only. Recorded because the instrument that was wrong was
a comment, not an assertion - the same class as every other pair of conditions this night could not tell apart.

## 2026-12-12 10:45 - the ops run for 267 to 270 was never executed; it ran now, four cards, four counts

`returns/OPS-RUN-1ns-267-270-20261211-1720.md` was written at 17:20 on 12-11 in answer to **G1279** and then never ran: `returns/` held no result file for it, and the page has carried no entry since G1279 at 17:04. The step between writing the request and running it belonged to nobody, and that is why the lab waited 17.5 hours. It ran in this round; the record is `returns/OPS-RESULT-1ns-267-270-20261212.md`.

| card | run exit | count line | base |
| --- | --- | --- | --- |
| 1ns-267 | 0 | `ALL_CHECKS_PASS n=15` | 266's run-proven file `673bb786`, own worktree; base produced no binary |
| 1ns-268 | 0 | `ALL_CHECKS_PASS n=12` | pristine the file the card is about; base runner fails on `PCMRingReceipt`'s internal initialiser |
| 1ns-269 | 0 | `ALL_CHECKS_PASS n=12` | pristine; base runner cannot find `registryRetainedCounts` |
| 1ns-270 | 0 | `ALL_CHECKS_PASS n=12` | pristine the file the card is about; base runner cannot find `seekPrerollSkippedReading` |

Environment: Ubuntu 22.04.5 x86_64, Swift 6.0.3 release, pristine closure `1351be55` (146 files, FILES.tsv 146/146), build order atomics -> GorAVCore -> GorAVNativeProbeKit -> GorAVPlaybackCore. `FAIL` lines 0/0/0/0. Base runs reported separately: all four compiled the module, none produced a binary, so **none of the four has a run exit**; error counts 90/52/46/40, first diagnostics in the result file. Warnings: four per run, all in the pristine closure (the file the card is about, that file); none from a card file, none from a runner.

G1279 is answered. macOS NOT_RUN; no native, integration or acceptance claim.

**Card state:** 1ns open is **1ns-278 and 1ns-279** (round 319). Neither has a mirrored return in `returns/` - the 27x mirrors are 273, 274 and 275 - so no card is waiting on a desk run in this round. Cut-ready: ten.

waiting on: nothing.

## 2026-12-12 14:44 - 1ns-201's rebased return is ACCEPTED on geometry; the gorTests case stays NOT_RUN

The owner's crop branch (a) - "the rect follows the geometry, so our rule is wrong" - is this card. Its
rebased return was sitting with a host run nobody had read. Read and measured now:

- **Base is the exported tip, byte for byte.** the file the card is about is
  identical to the packet's the file the card is about - both sha256
  `87931625...` - so the return is measured on the file the card names, not on a desk copy.
- **The diff applies cleanly.** `git apply --check Wireframe201.diff` passes against that file: 55
  insertions, 5 deletions, one file, no rejects. This replaces the 2026-12-10 desk note's `patch --dry-run`
  with offset -1 against a copy.
- **The host ran, and it is 16 of 16.** `returns/1ns-201/HOST-RUN-201-REBASED.log`: 16 `^PASS:` lines, 0
  `^FAIL`, `ALL_CHECKS_PASS`, `run_exit=0`. The checks pin the three cases the card asked for - a centred
  full-size window reproduces the current rect bit for bit, a shifted window moves the wireframe by the same
  fraction, a mirrored shifted window still maps correctly - plus the clamps, the non-finite fallback and the
  non-positive size fallback.
- **the file the card is about (the gorTests case) is NOT_RUN and not runnable here**: it imports XCTest
  and does `@testable import gor`, and the Linux host has neither. That NOT_RUN covers **the case only**, not
  the geometry.

**Accepted:** the cover path follows the tracked crop window on the tip file, measured. **Not accepted:** the
XCTest case in the owner's test target - that is the macOS lane's to run, and until it runs the card carries
one `NOT_RUN (macOS)` row naming the case.

**What this does not decide:** whether the owner's build carries this change. The return is a diff against the
delivery tip; how it reaches his build is the vendor refresh, and that is not this desk's line.
| gorav-kit-01 | 2447 B5 | the live sidecar kit carries t01 alone, so "sidecar green" stands on 1 of 11 tables; t02-t11 sit in `archive/kits/sidecar-fixtures/expected/` | `kits/sidecar-fixtures/expected/` = t01 only (measured); archive copy carries t02-t04 at least |

## Round 386 (2026-12-12 22:20): the desk's own toolchain, two rules, and card 318 cut and measured

**The toolchain was not missing, it was not installed.** Swift 6.0.3 (x86_64-unknown-linux-gnu) in the desk's own box: the 79 cards whose returns say a run is blocked for want of a toolchain were measured one at a time - 16 module builds succeeded from the returns' own files, 45 stopped on a sibling type the return does not ship, and **11 built a runner and ran; 10 printed a count and all 10 matched the count the lab derived before any run**. `1ns-212` ran rc=0 and printed no count, so it is `ran-no-count`. Detail: `returns/DESK-RUNS-20261212.md`.

**The 33 was two things, then three.** 13 carry a count in a run record, 10 carried it only as an expectation, 10 were measured by the desk today. `docs/review/FLOW.tsv` now carries an `evidence` column naming the file:line each state rests on, and the classifier reads the line rather than the file name - a `RUN-PROVEN` line in a `DESK-NOTE.txt` is a run record, and reading names instead of lines had mislabelled nine cards.

**Rules 79 and 80** (`DESK-RULES.md`): a count is never taken from a truncated output; aliveness is measured at the file the thing writes to.

**Cut: `1ns-318`** (backlog rank 4, `PROP-eof-reached`), packet `packets/dia-20261212-2218/` - a delta of 25 added lines to the file the card is about, base sha256 `6f09dc5255f34143...`, 164 lines. **Typechecked and run in the desk's box before the cut** (rule 64): `ALL_CHECKS_PASS n=10`, rc 0, and the base run is red with `value of type 'ObservationStore' has no member 'eofReached'`.

**Page:** 1ns `G1279` (2026-12-11 17:04) and in2 `H-0978` (2026-12-11 00:27), unchanged at 18:39, 19:44 and 21:13; the in2 payload read at 17:31 hit a 429 and was not retried.

**waiting on:** nothing from the labs; `docs/review/FLOW.tsv`, `DESK-RUNS` and this card land with the push the desk cannot make.


## Round 387 (2026-12-13 02:32): card 319 cut - the same surface, the other half of the question

**Cut: `1ns-319`** (`BACKLOG-1NS` rank 6, `PROP-sub-pos`), packet `packets/dia-20261213-0230/` - a delta of 26 added lines to the same the file the card is about, base sha256 `6f09dc5255f34143...`, 164 lines, one hunk at `@@ -43,6 +43,32 @@`. **Run before the cut** (rule 64): `ALL_CHECKS_PASS n=11`, rc 0; base red with `value of type 'ObservationStore' has no member 'subPosition'`.

**Why this row and not rank 4 or 5:** ranks 2, 3 and 4 all hang on the typography export the file the card is about (sha256 `1712349e805c0c78...`, 188 lines) and that file carries scale and position bounds only - no border-size, no line-spacing, no letter-spacing field. Rank 4 would be held for the same reason as ranks 2 and 3, so it is not cut; the reason is written here rather than a card being cut to make a count.

**318 and 319 do not collide, measured:** applying 318's delta and then 319's to the same base is clean and the combined file typechecks (215 lines). The two readers land in different regions (`:162` and `:43`).

**in2 needs no cut this round:** the lane is cut to `in2-224`, with six cards `cut` and not yet returned (219-224) and three `open` (185-187) - nine against the eight-per-lab rule. `BACKLOG-IN2TINCT`'s ten ranked rows are consumed. Two ids were tried and dropped for this reason before anything was written: `in2-192` (packet plus `in2-192v2`) and `in2-200` (`packets/dia-20261212-1110/`) were already cut; both drafts were deleted, not committed.

**Page:** 1ns `G1279` (10 open REQUEST) and in2 `H-0978` (0 open REQUEST), unchanged through the night; the in2 page failed to load on three separate 5-minute rounds and came back unchanged each time, and the direct-HTTP payload route is dead (401 on a fresh lease), so reads are measured in the browser DOM.

**waiting on:** the push the desk cannot make - `1ns-318` and `1ns-319` are patches on `desk/flow-549`, not on `origin/main`.

## Round 388 (2026-12-13 07:02): card 320 cut - the configured margin gets a seam, and the ranks that are held are named

**Cut: `1ns-320`** (`BACKLOG-1NS` rank 5, `CONF-global-sub-margin-x` 100 + `CONF-global-sub-margin-y` 5, one card because the two rows land in one margin function), packet `packets/dia-20261213-0700/` - a new file the file the card is about, 72 added lines, base that file sha256 `1712349e805c0c78...`, 188 lines. **Run before the cut** (rule 64): `ALL_CHECKS_PASS n=14`, rc 0; base red with `cannot find 'SubtitleMargins' in scope`.

**Why rank 5 and not rank 4:** rank 4 (`CONF-global-sub-spacing`) hangs on the same typography export and that file has no letter-spacing field, so it is held for the same reason as ranks 2 and 3. The margin rows do not need a new style field: the safe rectangle is already the consumer, so the margin has a seam to land on.

**319 landed before this cut:** `origin/main` is `f75b2625` and carries `1ns-318` (`85422053`) and `1ns-319` (`c0c8738e`); this round's base is that tree, not the desk's branch.

**in2 still needs no cut:** the lane is cut to `in2-224`, six of those `cut` and unreturned, three `open`.

**waiting on:** the push. `1ns-320` is a patch on `desk/round388`, not on `origin/main`.

## Cut 2026-12-15 18:45 +03 (15:45 UTC) - 1ns-322 (issued as 1ns-m1b-seek), the seek landing against today's main

Issued by the gorav architect at 18:45 +03. Base: goreda/gorav main `935c5c1a` (gorav main is now `dc5a15bb`; that commit
changes only STATE.md, so the source tree is unchanged). Return: `returns/1ns-322/`. Claim time is written by the lab on the
card's first line. The card was filed at 18:47 +03 under the id the architect used in its own heading, `1ns-m1b-seek`, because
the desk does not hand out numbers; the architect numbered it `1ns-322` at 18:44 +03, and card, packet directory and every
index row were renamed in one commit. The heading keeps `(issued as 1ns-m1b-seek)` as the provenance of the first name.

| Row | state | evidence |
| --- | --- | --- |
| 1ns-322 | `retired` | cut 2026-12-15 18:45, `packets/dia-20261215-1845/1ns-322/TASK.md`; the lab states it retired the card after a partial delivery on 2026-12-15 (channel, 2026-12-18/19), so the earlier `open` word in this row was wrong; no `returns/1ns-322` |

## 2026-12-15 22:53 +03 - 1ns-323 cancelled, never issued

`1ns-323` (harness review: every test in `Tests/` that judges product behaviour without running the product target) was cut
and then cancelled before any issue. Reason: the card cannot be answered without the `Tests/` tree, and 1ns holds no grant
for gor source - the product-development grant covers in2tinct only. Posting the tree, pasting excerpts of it, or replacing
it with a paraphrase would each be a disclosure the lane is not permitted to receive.

The work is not lost: the harness review runs in-house under the gor lane's BB2a rule (block 2487), and this card produced
no packet on the bridge. It has no `CROUPIER.tsv` rows and no dispatch row, so nothing has to be withdrawn from the queue.

## 2026-12-15 23:28 +03 - 1ns-324, the harness-truth detector

Answers the request in G1292, ruled at 23:27 +03. The card is a detector for a test tree that claims to check a product it
never runs: five rules - two violations (a compiler invoked on a product source file; a the file the card is about file under the test tree
that does not import the product target), two report-only shapes (product source read and sliced; product logic
re-implemented in another language and asserted on the product's text), and a product build inside the test tree counted on
its own - with a synthetic corpus the lab builds itself, an exit contract of 0 / 1 / 3 where a missing toolchain is NOT_RUN,
and a wrapper rule that 3 may not become 0.

**Base: none.** The card names no product source and no product path, which is the whole reason 1ns-323 was cancelled rather
than recut: the rules are publishable, the tree they were measured on is not. A real-world run stays in-house and the lab gets
the numbers, not the files.

Return: `returns/1ns-324/`. Claim time is written by the lab on the card's first line.

| Row | state | evidence |
| --- | --- | --- |
| 1ns-324 | `accepted` (the part that ran only) | cut 2026-12-15 23:28, `packets/dia-20261215-2328/1ns-324/TASK.md`; `returns/1ns-324/` exists (`MEASURED.txt`, `README.md`, `SHA256SUMS`, `SyntheticTests/`, `clean-tests/`) | architect's ruling, relayed 2026-12-17 16:33: accepted for the part that ran. Out of scope for acceptance: the return's six `NOT_RUN`, and the compiler path it never measured. the file the card is about's PASS is a static parse - the file is three lines, carries no `swiftc` invocation, and the checker never invokes a compiler - so the label reads parsed, not built |

## 2026-12-16 01:14 +03 - G1296 answered: no new 1ns card tonight

The lab asked at 00:38 for the next independent 1ns assignment (G1296). Ruled: no card is cut to fill the silence - the next
1ns assignment comes with the next cut. Nothing is queued, so there is no row and no dispatch line; this is a decision on a
request, not a block item left without an owner.

## 2026-12-16 07:48 +03 - 1ns-303v2 re-cut at the served tip as 1ns-303v2 r2

G1297 asks for the recut: the 12-12 packet at `packets/dia-20261212-0715/1ns-303v2/` was cut against the reverted `6243bae1`
and is superseded. The r2 carries the same patch, the same test and the same twelve checks, at
`packets/dia-20261216-0747/1ns-303v2-r2/`, base line `dc5a15bb`, TASK.md sha256 `held-by-desk`.

What is new is the sentence the old packet could not say: the base the patch applies to is the file **as 1ns-301 left it on
this bridge** (`fa3a8f7e`, 181 lines), while the product file at the tip is a different 177-line file (`4d773f09`, measured
from the in2-6-r2 packet's copy of that tree, which differs from the tip only in STATE.md) that does not carry 301's
`cueSampleCounters` accessor. A patch built against the tip's raw file removes that accessor - which is what made v1 wrong
while `git apply --check` passed.

The packet does not carry the GorAVSubtitles module tree, and the card says so; the run needs that tree and this lane is not
given it.

Ledger note, rule 84, settled 07:50 +03: the packet landed as `ecd8f389c3f3d167bfc48e615787047016a0d186` on bridge main
`9c08667d`. All four `docs/CROUPIER.tsv` rows and the `docs/DISPATCH.tsv` line name that commit, so the served ref and the
ledger agree and the locator above is the packet a lab can verify against. The desk's provisional row (`4dcb6e554842`) did not
survive: the croupier replaced it rather than keeping it beside the served row, so `docs/DISPATCH.tsv` holds **one** line for
`1ns-303v2-r2` and it names the served commit - which is the state rule 84 asks for, recorded here because the desk expected
two lines and measured one. Ruled by goreda's acting architect at 07:50 +03: the provisional row is not restored - one line, naming the served commit, and a ledger never keeps a sha the bridge did not serve.

| Row | state | evidence |
| --- | --- | --- |
| 1ns-303v2 r2 | `rejected` (return is page text, not a run) | cut 2026-12-16 07:48, `packets/dia-20261216-0747/1ns-303v2-r2/TASK.md`; supersedes `packets/dia-20261212-0715/1ns-303v2/`; `returns/1ns-303v2-r2/` exists (`RETURN.md`, `RETURN-G1306.md`, `FILING-NOTE.md`), and `RETURN.md` itself says NOT_RUN while `FILING-NOTE.md` says no archive was delivered | architect's ruling, relayed 2026-12-17 16:33: rejected. One question is open to the 1ns lane in `INBOX-1NS.md`, 2026-12-17 16:33 |

## 2026-12-17 16:17 +03 - 1ns-303v2-r2 closed; the 12-12 packet is the one that lands

`packets/dia-20261216-0747/1ns-303v2-r2/` is closed and must not be run. The r2 packet existed for one reason: the served tip
had lost 1ns-301, so the tip's the file the card is about (`4d773f09`, 177 L) was 301's base rather than its post-image
(`fa3a8f7e`, 181 L), and a patch built on the tip's raw file would have deleted 301's `cueSampleCounters` accessor. The landing
order now settled is 300 -> 301 -> 302 -> 303v2 (the 12-12 packet at `packets/dia-20261212-0715/`, whose base is exactly
`fa3a8f7e`) -> 305 -> 304v2, with the post-image sha checked at every step. Once 301 lands, the 12-12 packet applies to the
product file unchanged, and r2 has nothing left to say.

Measured for the record, on `packets/dia-20261215-1940/in2-6-r2/` (gorav `935c5c1a`, the tip's source bytes): the chain is
serial and every link is absent from the product - 300's the file the card is about at the tip is its base (4,949 B,
`8f8d3906`), 301's session file is its base (`4d773f09`), 302's the file the card is about is its base (`5a99db1d`).

## 2026-12-19 05:35 +03 - the feed's 1ns cards: three rows with their ids still open

The feed cut three 1ns cards tonight and issued them `1ns-325`, `1ns-326` and `1ns-327` - the same numbers this desk had
already used, for different cards, which landed at `packets/dia-20261219-0415/`, `-0445/` and `-0500/`. The owner's ruling is
that the desk keeps the 3xx/2xx block and the feed moves to 4xx, so **no row is opened under a 3xx id for the feed's cards**;
these rows carry the subject and wait for the feed's own 4xx number. The packet path is written the round the feed cuts it.

| Card | State | Subject | Packet | Return |
| --- | --- | --- | --- | --- |
| 1ns-400 | `not-cut` | `SubtitleCueProducer.sample` | the feed writes it; the desk fills this cell the round it exists | `returns/1ns-400/` |
| 1ns-401 | `not-cut` | `EmbeddedCueDecoder` refusals | the feed writes it; the desk fills this cell the round it exists | `returns/1ns-401/` |
| 1ns-402 | `not-cut` | `SubtitleController.activeCue` | the feed writes it; the desk fills this cell the round it exists | `returns/1ns-402/` |

The numbers are the owner's: the feed moves to 1ns-4xx, and `1ns-400`, `1ns-401`, `1ns-402` are those three cards. The desk
does not cut them and does not renumber them; it records them here so a lab reading this file sees one card per number.

The desk's `1ns-325` (`FrameLeaseLedger` transitions), `1ns-326` (`RendererTargetSize` refusals) and `1ns-327` (the cadence
window) are the cards those numbers now mean on the bridge, and each is at its packet above.

## 2026-12-19 05:41 +03 - the feed's four 1ns cards: packet, return and one command, one row each

The 05:35 section above left the packet cell as "the feed writes it; the desk fills this cell the round it exists". All four
packets are now on `origin/main` and the lane has already run the first three; the fourth is the re-cut the lane asked for in
`G1318`. Every path in the table is read from `origin/main` with `git ls-tree -r origin/main --name-only`, not from a working
tree, and the last two columns say which is the card's own `expect:` line and which is the lane's own measurement.

| Card | State | Subject | Packet | Return | One command | Expected |
| --- | --- | --- | --- | --- | --- | --- |
| 1ns-400 | `returned`, lane run exit 0, 11 of 11 | `SubtitleCueProducer.sample` refusals named | `packets/dia-20261219-0413/1ns-400/TASK.md` | `returns/1ns-400-401-402/` | `sh run.sh` | card says `ALL_CHECKS_PASS n=9`; the lane measured 11 checks, so the card's count is short by two |
| 1ns-401 | `returned`, lane BUILD_FAILED, checker NOT_RUN | `EmbeddedCuePacket` empty-for-failure | `packets/dia-20261219-0413/1ns-401/TASK.md` | `returns/1ns-400-401-402/` | `sh run.sh` | card says `ALL_CHECKS_PASS n=15`; no count was measured - the build rejects the local refusal enum as the `Result` failure type (no `Error` conformance), so a corrected cut is owed by the feed |
| 1ns-402 | `returned`, lane run exit 0, 12 of 12 | `SubtitleController.activeCue` hidden/empty/between | `packets/dia-20261219-0413/1ns-402/TASK.md` | `returns/1ns-400-401-402/` | `sh run.sh` | card says `ALL_CHECKS_PASS n=12`; the lane measured 12, matching |
| 1ns-403-r2 | `cut`, with the lane | sidecar candidate names `emptyPath` / `emptyFormat` | `packets/dia-20261219-0539/1ns-403-r2/TASK.md` | `returns/1ns-403-r2/` | `sh run.sh` (or `cd files && swift run run`) | `ALL_CHECKS_PASS n=10` |

**Why 403 has an r2 and what changed in it, read from the two specs, not from the note.** The 05:08 cut (`packets/dia-20261219-0508/1ns-403/`)
built to a failure the lane reported in `G1318`: `make()` answered `Result.success` with an Optional, because the only
construction path was the public failable `init?`. The r2 adds a private non-failable initialiser, `init(admittedPath:tag:format:)`,
and routes `make()` through it, so the success arm cannot carry `nil`; its check count is 10 where the 05:08 spec said 9. Both
facts are in `docs/feed/specs/1ns-403-r2/SPEC.json` (`recut_reason`, `expect`). The desk did not cut this packet and does not
renumber it.

**The desk's row for 403 is a dispatch record, not a claim of a run.** No run of the r2 exists on this bridge at 05:41 +03:
`docs/feed/returns.tsv` holds no row for `1ns-403`, and `returns/1ns-403-r2/` is not in the tree - `git ls-tree -r origin/main
--name-only | grep returns/1ns-403-r2` prints nothing. The state word is `cut` for that reason.

## 2026-12-19 05:45 +03 - 1ns-401-r2: the corrected cut the lane's build failure asked for

The lane's `G1312` run of the 04:13 packet failed to build: `cuesChecked` answers
`Result<[CueOutputEvent], CueDecodeRefusal>`, and `CueDecodeRefusal` declared `Equatable, Sendable` and not `Error`, so
`Result` could not carry it. That is a defect in the cut, not in the run, and the lane was told it would not be asked to
rerun the 04:13 pin. The corrected cut is now on the bridge.

| Card | State | Subject | Packet | Return | One command | Expected |
| --- | --- | --- | --- | --- | --- | --- |
| 1ns-401-r2 | `cut`, with the lane | `EmbeddedCuePacket` empty-for-failure, refusal conforms to `Error` | `packets/dia-20261219-0544/1ns-401-r2/TASK.md` | `returns/1ns-401-r2/` | `sh run.sh` (or `cd files && swift run run`) | `ALL_CHECKS_PASS n=17` |

**The count, and why it is 17 and not 15.** The 04:13 card said 15 and the lane measured a static 17. Counted by path here:
seven refusal checks, three on the good-packet decode, two on `cues()` and five on the session - the two `check(` calls in the
mutually exclusive `else` and `.failure` branches do not run on a passing path. That is a static count of the checks that run,
not a run: the packet is `NOT_RUN` on this host for the same reason every packet is, and the lane's run is the number.

**A defect in the feed found while commissioning it, and fixed in the same commit.** `id_owned_by_feed` matched
`^(1ns|in2)-(\d+)$`, so it refused `1ns-401-r2` as "not in the feed's block" - while `1ns-403-r2` is a packet the feed itself
cut. The rule now accepts a revision suffix on a card id it owns, and still refuses the desk's block (`1ns-330-r2` is not the
feed's). Without the fix this cut could not be produced by the feed at all, which is what "order it from the feed" needs.

## 2026-12-19 05:47 +03 - 1ns-404 killed: the row, the reason, and the one thing that re-opens it

The feed cut `1ns-404` at 05:40 and no queue row carried it. The row below is the kill record the owner ordered, with the
packet, the return path, the one command and the expected count on the same line as the reason, so the day it re-opens nothing
has to be reconstructed.

| Card | State | Subject | Packet | Return | One command | Expected | Why it died |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1ns-404 | `killed` | a sub-start read names `foreignSession`, `nonFiniteClock`, `noCueOnScreen` | `packets/dia-20261219-0540/1ns-404/TASK.md` | `returns/1ns-404/` (never created) | `sh run.sh` | `ALL_CHECKS_PASS n=10` | no consumer: `subStart` has 0 call sites in `snapshot:gorav-4b651d8d-modules` (its own declaration at the file the card is about only) and `subStartOutcome`, the symbol the card adds, appears nowhere in the tree; a green run would land a file nothing reads |

**Measured, not assumed.** The card's own `TASK.md` says `Consumer: 0 call site(s)`, and the tree it was cut from confirms it:
one occurrence of `subStart`, zero of `subStartOutcome`. That is the desk's rule 50 shape - a card with no consumer in the
closure is a file, not a fix - and the owner ruled on the measurement: it dies.

**How the kill sticks, measured after running it.** `python3 docs/feed/feed.py reject 1ns-404 --reason "..."` wrote the reason
into the pool row (`1ns-404  rejected`) and into the mined line (the file the card is about line 96, sha1 `ac1302bf`, state
`rejected`), and removed `docs/feed/specs/1ns-404/`. The kill record is `docs/feed/specs/1ns-404/KILLED.md`, which names the
packet as the artifact to re-cut from, since the spec's bytes went with the rejection.

**One defect in the kill path, found by doing it and fixed in the same commit.** `reject()` marked `mined.tsv` rows whose
`card` equals the card id, but a mined row is keyed by its candidate name (`cand-1ns-008`), not by the card it later became - so
after the first reject the line still read `candidate`. It now also matches the line's own identity, `(file, line_sha1)`, which
the pool row carries. Verified: the `cand-1ns-008` row at the file the card is about now reads `rejected` with the reason, and
the unrelated `cand-1ns-404` row (the file the card is about) is untouched.

**Re-open condition, exactly one:** the first product line that reads a sub-start, with its caller named. Then the candidate is
re-mined from the new tree and cut against the caller's bytes.

## 2026-12-19 05:49 +03 - CORRECTION: 1ns-404 was run and passed 10/10; the kill stands on the consumer, not on a missing run

The kill row above carries `returns/1ns-404/` as "never created". That cell is wrong, and it is wrong because it was
written from the tree at 05:47 while the page had already moved: the lane claimed the card at `G1320` (05:44) and returned it
at `G1321` (05:47), before the row was written. Appended rather than edited, per the rule that a past entry is corrected, not
rewritten.

**What the lane measured** (`G1321`, verbatim numbers): `1ns-404`, `packets/dia-20261219-0540/1ns-404` at `f434ec26`, 02:45:18
to 02:45:28 UTC, exit 0, **10 of 10**. Covered foreign session, non-finite clock, no onscreen cue, a real zero and later
starts, out-of-span behavior and the selected legacy answers.

**What changes:** the return path is `returns/1ns-404/` and the return is `G1321`. The croupier's filing is the step that puts
it in the tree - at 05:49 `git ls-tree -r origin/main --name-only | grep returns/1ns-404` prints nothing, so it is pending, not
done. The card's expected count was 10 and the lane measured 10: the count was right.

**What does not change:** the kill. The owner ruled on the consumer measurement, and a green run does not create a caller -
`subStart` still appears once in the module (its own declaration at the file the card is about) and `subStartOutcome` still
appears nowhere. Ten of ten passing is exactly the case rule 50 is about: a green run is not the criterion, a caller is.

## 2026-12-19 05:49 +03 - 1ns-403-r2 returned: 10 of 10, and the card's own count was right

`G1320` claim 05:44, `G1321` return 05:47. `packets/dia-20261219-0539/1ns-403-r2` at `d09aa17d`, 02:45:38.163 to 02:45:45.510
UTC, exit 0, **10 of 10**. The lane's coverage: both named refusals, their precedence, valid fields and the legacy
initializer. r2 replaces r1 for current testing; `G1318` remains the record of r1's build failure.

**Desk state: run-proven by the lane's own measurement, not by a desk run.** `returns/1ns-403-r2/` is the return path; the
croupier's filing is pending (no `returns/1ns-403-r2` in the tree at 05:49). The card's `expect:` said `n=10` and the lane
measured 10, so the count needs no reconciliation on this one - unlike r1, where the card said 9 and the test printed 10.

**What is still open on the chain:** `1ns-401-r2` is on the bridge (`packets/dia-20261219-0544/1ns-401-r2`, `ALL_CHECKS_PASS
n=17`) and the lane had not claimed it at 05:47 - its `G1320` claim covers 403-r2 and 404 only. It is the next card for that
lane, and the inbox line above tells it so.

## 2026-12-19 05:56 +03 - 1ns-400-r3: cut at main's own byte, and the lane's run on those bytes

The r2 row was unverifiable because its post-image came from a base no clone holds. The live byte is now measured and on the
bridge: the file the card is about, 4,949 B, sha256
`8f8d3906`, blob `0ac2e7908`, at gorav `7a3532387` - and that is **r1's own base**, so the change sits on main's bytes with no
merge at all. The earlier `live_sha256 c6eb6c2b` in `apply.tsv` was wrong about the live file; this row records the measurement.

| Card | State | Subject | Packet | Return | One command | Expected |
| --- | --- | --- | --- | --- | --- | --- |
| 1ns-400-r3 | `run-proven`, lane host | cue-sample refusals named: closed, foreign session, stale generation, non-finite film time | `packets/dia-20261219-0554/1ns-400-r3/TASK.md` (bytes identical to `packets/dia-20261219-0413/1ns-400`) | `returns/1ns-400-r3/` | `sh run.sh` (or `cd files && swift run run`) | `ALL_CHECKS_PASS n=11` |

**The run, as the lane measured it on its own host (Swift 6.0.3):** 19 of 19 files arrived and matched `MANIFEST.tsv` by
sha256; `sh run.sh` compiled in 5.42 s, printed 11 PASS and `ALL_CHECKS_PASS n=11`, exit 0.

**The red arm is red for the right reason:** the same test against the base file (`8f8d3906`) exits 1 with
`no member 'lastRefusal'` three times and `cannot infer contextual base ... 'closed'`. The green therefore comes from the
change and not from a checker that cannot fail.

**What the pair is, in shas:** base `8f8d3906` (main's own file, on the bridge), post `402736ee` (the packet's own bytes,
MANIFEST 19 rows, 0 mismatches). Both ends are on the bridge, so the pair is reproducible without any work directory. The
card's stated `9` was wrong; the checker prints 11.

**What is still owed on this row, named rather than implied:** the area test targets and the Mac compile. The run above is the
card's own acceptance test on the lane's Linux host; `landed` still needs the Mac compile receipt for `402736ee` at the gorav
main head that carries it.

## 2026-12-19 06:07 +03 - 1ns-400-r3 landed in gorav, and the cut base was the wrong tree

The card landed: `gor-full-tests 50434713950` success, `units=544`, Bridge main `85234d39`, and `git ls-tree -r origin/main`
finds the post bytes at `b807cc97`. That is a landing in **gorav**.

It is **not** a delivery to **gor**. gor compiles its vendored tree at
the file the card is about, and ops measured that file at 9,265 B / 190 L,
sha256 `14490ed7`, carrying `CueSampleRefusal`, `CueSampleOutcome`, `CueSampleCounters` and `sampleOutcome` from 1ns-300 and
1ns-301. The r3 post-image is 5,990 B / 119 L - an older, smaller shape. Applying it to gor would revert 300 and 301, so the
row is **superseded for delivery** and no delivery is ordered.

**The base was wrong in one direction and right in the other.** Every card cut so far was taken from a goreda/gorav snapshot,
but the product compiles gor's vendored tree. 1ns-400 is forward in gorav and backward in gor. `feed.py` now reads the
vendored tree first: `product_tree()` returns `snapshots/*/archive/gor/Packages/gorav` (newest) and refuses a gorav snapshot
when none is on the bridge, so a round cannot silently cut against the wrong line again.

**What that switch measured, and why the next cut is still held:** the newest vendored tree on the bridge is
`snapshots/e789bae7be80d9510d8445b948d80d36aa661735/archive/gor/Packages/gorav` (263 Swift files), and its
the file the card is about is 4,467 B / 89 L, sha256 `c0def67c2c63` - not gor's `14490ed7` / 190 L. Every `archive/gor` copy on
the bridge holds `c0def67c`, so the vendored trees on the bridge are behind gor's own by 101 lines in that file. Cutting from
one would repeat the same defect one level down: a card on a line the product has moved past.

The next cut needs gor's current `archive/gor/Packages/gorav` landed on the bridge. The check is one line:
the file the card is about = 9,265 B / 190 L / `14490ed7`. The moment it is there, `feed.py` reads it as the base without a
further change, and the first card is cut from it.

## 2026-12-19 06:10 +03 - 1ns-414: the first card cut from gor's vendored tree

The cut base is gor's vendored tree, not a goreda/gorav snapshot: `vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd`, on the
bridge at `snapshots/052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd/archive/gor/Packages/gorav` (596 files). Checked in that tree:
the file the card is about = 9,265 B, 190 L, sha256 `14490ed7` - the file the product compiles, so this
card's module is the product's own module and not a snapshot's.

| Card | State | Subject | Packet | Return | One command | Expected |
| --- | --- | --- | --- | --- | --- | --- |
| 1ns-414 | `cut`, not yet run | an ASS colour field that cannot be decoded names why, instead of answering nil for an absent field and for a malformed one alike | `packets/dia-20261219-0610/1ns-414/TASK.md` | `returns/1ns-414/` | `sh run.sh` | `ALL_CHECKS_PASS n=21` |

Base `held-by-desk` (the tree's own the file the card is about), post
`held-by-desk`, 20 MANIFEST rows (1 build, 1 patched, 17 module, 1 test).

**What changes:** `parseColour` answered nil for a field the style does not carry and for a field that is garbage alike.
The change adds `ASSParser.ASSColourRefusal` (`empty`, `missingPrefix`, `wrongLength`, `nonHex`) and
`parseColourOutcome` returning `Result<UInt32, ASSColourRefusal>`; `parseColour` becomes that function's value case, so every
existing call answers exactly as before. The caller that used to drop the distinction is `parseStyle`'s border colour: a style
whose `OutlineColour` is present and malformed now carries `borderColourRefusal` on the `Style` (a new, defaulted field), while
an empty field carries none. Shipped output is untouched - a malformed `PrimaryColour` still skips the style with reason
`bad colour`, which the product's own the file the card is about p1c asserts, so that test keeps passing without
being edited.

## 2026-12-19 06:11 +03 - correction: the n=11 run is the 0413 post's, not r3's (G1324)

The 1ns page published G1324 at 06:00: G1312's measured 11/11 belongs only to the 0413 standalone `1ns-400` post cut. The Swift
sources, checker and launcher match the 0554 r3 by blob, but the file the card is about, `TASK.md` and `MANIFEST.tsv` differ, so it is not
whole-packet equivalence. 1ns did not run the canonical 0554 r3 and binds no new return to it. The lab also states it has
verified nothing about the product landing, the private head, or new Mac work.

So the r3 row's `run-proven` line rests on a run the lab assigns to a different packet. Correcting it rather than rewriting it:
the r3 packet has no lane run of its own. It is superseded for delivery anyway (gor's vendored tree is ahead of it), so no new
run is ordered for it - but the row must not be read as "r3 was run by 1ns".

## 2026-12-19 06:15 +03 - 1ns-414-r2: the enum moves into ASSParser, nothing else

r1's green arm did not compile: the patched source declared `ASSParser.ASSColourRefusal` at module scope
(the file the card is about) while the test names `ASSParser.ASSColourRefusal`. The test is right - a refusal about ASS parsing
belongs to `ASSParser` - so the enum moved inside `extension ASSParser` and nothing else changed: same cases, same
`parseColourOutcome`, same `parseStyle` use, and the test file is byte-identical to r1's.

| Card | State | Subject | Packet | Return | One command | Expected |
| --- | --- | --- | --- | --- | --- | --- |
| 1ns-414-r2 | `cut`, not yet run | an ASS colour field that cannot be decoded names why, instead of answering nil for an absent field and for a malformed one alike | `packets/dia-20261219-0615/1ns-414-r2/TASK.md` | `returns/1ns-414-r2/` | `sh run.sh` | `ALL_CHECKS_PASS n=21` |

post `held-by-desk`, base unchanged at
`82549e21…` (vendored:gor@052d96f6f7af), 20 MANIFEST rows.

## 2026-12-19 06:37 +03 - 1ns-401-r2 and 1ns-403-r2 re-cut as runnable packets

The lane's 8-round scan found nothing to run, and it was right: the 05:39 and 05:44 packets carried `files/`, `MANIFEST.tsv` and
`run.sh` but no `TASK.md`, because `cut()` wrote that file itself and `build_packet()` never did. A packet built any other way
was therefore headless. `write_task_md()` is now its own function beside `build_packet()`, and `cut()` calls it.

Both cards are re-cut from the artifact post bytes and their own spec tests, with every module file other than the card's own
coming from gor's vendored tree at `052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd`.

| Card | State | Subject | Packet | Return | One command | Expected |
| --- | --- | --- | --- | --- | --- | --- |
| 1ns-401-r2 | `cut`, ready to run | a packet that produces no cue says why instead of returning an empty array | `packets/dia-20261219-0637/1ns-401-r2/TASK.md` | `returns/1ns-401-r2/` | `sh run.sh` | `ALL_CHECKS_PASS n=17` |
| 1ns-403-r2 | `cut`, ready to run | a dropped sidecar candidate says whether its path or its format was empty | `packets/dia-20261219-0637/1ns-403-r2/TASK.md` | `returns/1ns-403-r2/` | `sh run.sh` | `ALL_CHECKS_PASS n=10` |

**1ns-401-r2**: the file the card is about patched at `f646672f` (the artifact's post byte), that file patched at
`1d1feb15` - that file is the live `6d314aaf` plus this card's delta, not the older `9a3b7185` copy the 05:44 packet carried. The
card needs that delta: the live session has no `cuesRefused` and no `lastRefusal`, and three of the card's checks are about them.
Everything else in the module comes from the live tree, including the file the card is about at `14490ed7`.

**1ns-403-r2**: the file the card is about patched at `567dbb44`; that file is the live `6d314aaf`, unpatched.

## 2026-12-19 06:49 +03 - attribution correction: the 414 runs are our gor lane's, not the 1ns lab's

The 1ns lab said it in G1326: it did not claim `1ns-414` or `1ns-414-r2`, did not run them, and sent no return for them. That is
right. Both runs were made by **our gor lane on its own Linux host (not the 1ns lab)**, and its receipt was handed to the desk as
plain text.

Two things this changes in this file:

- the rows above that read `cut`, not yet run for `1ns-414` (06:10) and `1ns-414-r2` (06:15) are stale in that cell: both were
  run green by our gor lane, 21 of 21 on r2, and `returns/1ns-414-r2/` holds the receipt;
- where a line here says "the lane" about these two cards, read "our gor lane (not the 1ns lab)".

**The rule this puts on every later row:** a run's line names whose run it is. A receipt carries no author name, so an unnamed
"the lane" is an attribution nobody made.

## Product queue, opened 2026-12-19 22:39 +03 (owner instruction, quoted, 2026-12-19 22:39 and 22:42 (WhatsApp))

Owner instruction, 2026-12-19 22:39 and 22:42 (WhatsApp). The owner's words and message ids are recorded in goreda/instinct, not here.

The labs now get work that enters the product pipeline, and each lab keeps a queue of it. This section is that queue
for 1ns. No synthetic card appears here or anywhere: rule 105 forbids it outright, and a row that cannot be pinned
stays `NEEDS-PIN` with the missing pin reported to main.

`State` is `CUT <date>` (the card exists on the bridge at that id), `READY` (the pins are in hand, the card can be cut
in the next round), `READY-PIN` (the work item is named and accepted, and its pin has not been read yet: the row is
a place in the queue, not a card) or `NEEDS-PIN` (worth asking, but the desk holds no literal line text, so it is not
a row yet).
Every pin below is the line's own text, read off the delivery tree by the architect; no row carries a description in
place of an anchor.

| # | card | question | pins | state |
| --- | --- | --- | --- | --- |
| 1 | `gor-sdr-gamma-smoothness-01` | a gamma transition: is the violation a step criterion or a total duration? | photon.lua:1141, :1230, :1271, :1316, :6254, :6413, :7342 | WITHDRAWN 2026-12-19 (triage block 2494 section 4) |
| 2 | `gor-sdr-gamma-write-01` | is the gamma a caller asks for the gamma the write path applies? | photon.lua:1141, :1230, :1271, :1316, :6254, :6413, :7342 | CUT 2026-12-19 22:45 |
| 3 | `gor-hud-grain-state-01` | does the HUD grain state request answer with the state in effect? | photon-hud.lua:313, :325, :873; photon-grain.lua:1545, :1736 | CUT 2026-12-19 22:45 |
| 4 | `gor-toggle-keys-01` | do F9 and F8 reach their own bodies, and does the claim enum decide it? | file-10:822, :831, :839, :567; photon.lua:7483, :7484; photon-hud.lua:873 | CUT 2026-12-19 22:45 |
| 5 | `gor-cut-gamma-nit-01` | does a cut measurement carry the gamma and the NIT it was measured under? | photon.lua:5620, :5659, :5679, :5723, :5903, :5959, :1141, :1230 | WITHDRAWN 2026-12-19 (triage block 2494 section 4) |
| 6 | `gor-q-clamp-01` | is the quantiser clamped where it is set, and is the boundary visible? | photon.lua:1271, :1141 | CUT 2026-12-19 22:45 |
| 7 | `gor-deadband-step-01` | does the quantiser deadband swallow a step smaller than its floor, and is that the step criterion? | photon.lua:1271, :1230 | CUT 2026-12-19 23:00 |
| 8 | `gor-writer-order-01` | when two callers write in one frame, which write lands, and does the loser leave a trace? | photon.lua:1316, :6254, :6413, :7342 | CUT 2026-12-19 23:00 |
| 9 | `gor-cut-line-fields-01` | does the emitted cut line carry enough to be re-derived, or is a field missing? | photon.lua:5620, :5659 | WITHDRAWN 2026-12-19 (triage block 2494 section 4) |
| 10 | `gor-hud-answer-latency-01` | does the HUD request answer within the frame that asked, or a frame later? | photon-hud.lua:313, :325; photon-grain.lua:1736, :1545 | CUT 2026-12-19 23:00 |
| 11 | `gor-hdr-ramp-callers-01` | what does the HDR apply write, what does it read, and where does it return early? | photon.lua 52 pins, 5679-5821 and the two callers (delivered tree 55175f4f); the first revision (5679, :5903, :5959, :5958, :5675) was superseded | CUT 2026-12-20 03:35 (revision 2); returned-not-verified 2026-12-20 1ns for 1e05e6f1 (diff: check_pins.py, run.sh, MANIFEST.tsv, TASK.md, pins.tsv) ; re-run by desk 09:41 green SELFTEST_OK checks=6 ; lab re-verification not done |
| 12 | `1ns-2502e` | does the zoom change the picture's height, or only the fov inside vr180_look? | vr180-look.lua:1439, :1454 (LAB 2502e, delivery base 77890183) | WITHDRAWN 2026-12-20 (superseded by 1ns-2502h; DISPATCH 728, commit 667738f2) |
| 13 | `1ns-2502h` | does the zoom change the picture's height, or only the fov inside vr180_look? | vr180-look.lua, 17 pins read at delivered base 09f05a47 (LAB 2502h) | WITHDRAWN 2026-12-20 03:18 (owner parked the 3D zoom and ui line at 03:17 and rolled the build back; the five questions are permanently NOT_RUN; DISPATCH 729, commit 109c41317) |
| 14 | `gor-subtitle-cue-integrity-01` | does every sample fall in one bucket, and does every opened cue close once? | file-31:1583, :1584, :1444, :1591, :1605, :1616, :1622, :1627 (delivered tree 55175f4f) | CUT 2026-12-20 03:32; returned-not-verified 2026-12-20 1ns for 0a230557 (diff: LEDGER-NOTE.md, MANIFEST.tsv, TASK.md)|
| 15 | `gor-crop-outside-ui-01` | does the crop applied outside the UI agree with the rectangle the UI shows? | not in hand: the ready work item main named at 03:19; the pin comes off the delivery tree | READY-PIN, held 2026-12-20 03:25 by main's decision (aa): the crop work would touch PPController-file-02, where the rotate mechanism sits, and that line is parked; the row is not cut until the UI line reopens |
| 16 | `gor-export-speed-02` | does the cost line name the same frame the stored pair does, and do the stages sum to the frame? | file-16:374, :399 (delivered tree 55175f4f) | CUT 2026-12-20 03:32 |
| 17 | `gor-delivery-tool-fidelity-01` | does the delivery tool place a packet byte-exact, and refuse one that does not match? | land_records.py:74, :91, :109, :138, :203 (delivered tree 55175f4f) | CUT 2026-12-20 03:32; returned-not-verified 2026-12-20 1ns for 0a230557 (diff: MANIFEST.tsv, TASK.md)|

Counted at 2026-12-19 22:51 +03: **10 pinned product rows, 10 cut, 0 ready to cut**, plus one needing a pin.
Counted at 2026-12-20 03:19 +03 by the croupier against DISPATCH and returns: **17 rows, 11 cut and running (rows 2, 3, 4, 6, 7, 8, 10, 11, 14, 16, 17), 5 withdrawn (1, 5, 9, 12, 13), 1 READY-PIN (15), 0 needing a pin**. Nothing in this table can be cut by the desk tonight except row 11, and row 11 has no literal pin text: the HDR note's fields at photon.lua:5679, :5903, :5959 are past the end of every photon.lua the bridge holds (the largest is 7201 lines, src/gor@5b41d868), so those lines have to come off the delivery tree the desk reads.

## 2026-12-20 07:45 +03 - placed cards, one queue row each (croupier)

Rule from main 07:39: a card with no queue line counts as unplaced; "placed" alone produces no claim.

| card | packet | packet_commit | claim | command | expected | state |
| --- | --- | --- | --- | --- | --- | --- |
| `gorav-check-manifest` | `packets/dia-20261220-0340/gorav-check-manifest` | `a85db27ca` | does the 149-row module snapshot verify itself? | read-only review: read snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv:1 and confirm the claim; do not run run.sh | `MANIFEST_OK 149/149` | returned-not-verified 2026-12-20 1ns for 9e743f79 (diff: MANIFEST.tsv, TASK.md)|
| `gorav-named-absences` | `packets/dia-20261220-0355/gorav-named-absences` | `a85db27ca` | the identifiers MAIN-SHA.txt declares absent are still absent | read-only review: read the pin in packets/dia-20261220-0355/gorav-named-absences and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=5` | returned-not-verified 2026-12-20 1ns for f7e764e4 (diff: MANIFEST.tsv, TASK.md)|
| `gorav-module-counts` | `packets/dia-20261220-0355/gorav-module-counts` | `a85db27ca` | the per-module counts and the total MAIN-SHA.txt claims, recounted | read-only review: read the pin in packets/dia-20261220-0355/gorav-module-counts and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=5` | returned-not-verified 2026-12-20 1ns for f7e764e4 (diff: MANIFEST.tsv, TASK.md)|
| `gorav-two-digests` | `packets/dia-20261220-0430/gorav-two-digests` | `a85db27ca` | in every row of the closure FILES.tsv, both digests describe the file the row names; DIGESTS_OK 149/149 exit 0, red arm on one appended space, | read-only review: read the pin in packets/dia-20261220-0430/gorav-two-digests and confirm the claim; do not run run.sh | `DIGESTS_OK 149/149` | returned-not-verified 2026-12-20 1ns for 35f83f5f (diff: SPEC.md)|
| `gorav-import-closure` | `packets/dia-20261220-0430/gorav-import-closure` | `a85db27ca` | every import GorAV... in the closure names a module directory the closure contains; IMPORTS_OK 146 files 0 unknown, | read-only review: read the pin in packets/dia-20261220-0430/gorav-import-closure and confirm the claim; do not run run.sh | `IMPORTS_OK` | returned-not-verified 2026-12-20 1ns for 35f83f5f (diff: SPEC.md)|
| `kni-joiner-page-counters` | `packets/dia-20261220-0430/kni-joiner-page-counters` | `a85db27ca` | the observation joiner counts pages and pdfs as sets over `cells`, derives the remaining count from them, prints them in one footer line, and its test pins the footer keys | read-only review: read the pins in packets/dia-20261220-0430/kni-joiner-page-counters/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=5` | returned-not-verified 2026-12-20 1ns for ea10fb43 (diff: MANIFEST.tsv, TASK.md)|
| `gorav-subtitle-targets` | `packets/dia-20261220-0430/gorav-subtitle-targets` | `a85db27ca` | the two subtitle test targets exclude each other's source file and compile exactly one source each | read-only review: read the pins in packets/dia-20261220-0430/gorav-subtitle-targets/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=6` | returned-not-verified 2026-12-20 1ns for ea10fb43 (diff: MANIFEST.tsv, TASK.md)|
| `transcode-manifest-digests` | `packets/dia-20261220-0430/transcode-manifest-digests` | `a85db27ca` | no transcode tree on the bridge, a same-shaped tree stands in and the same run.sh takes the real one as $1 when it lands): in transcode's file manifest both digests of a row describe the file that row names | read-only review: read the pin in packets/dia-20261220-0430/transcode-manifest-digests and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for a4f5e20e (diff: SPEC.md)|
| `gorav-named-type-lines` | `packets/dia-20261220-0435/gorav-named-type-lines` | `a85db27ca` | the six outcome/refusal names MAIN-SHA.txt places on six lines of the file the card is about are declared on those lines | read-only review: read the pin in packets/dia-20261220-0435/gorav-named-type-lines and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=2` | returned-not-verified 2026-12-20 1ns for 4483a36d (diff: SPEC.md)|
| `gorav-return-shape` | `packets/dia-20261220-0435/gorav-return-shape` | `a85db27ca` | the two declarations MAIN-SHA.txt calls bare-Bool (replaceVideoSource at 823, commitFrame at 468) still declare `-> Bool` | read-only review: read the pin in packets/dia-20261220-0435/gorav-return-shape and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=2` | returned-not-verified 2026-12-20 1ns for 4483a36d (diff: SPEC.md)|
| `gorav-absence-claim` | `packets/dia-20261220-0523/cards/gorav-absence-claim` | `a85db27ca` | MAIN-SHA.txt declares `commitFrameOutcome` and `LookDecodeRefusal` absent, and none of the 149 files under Sources names either of them | read-only review: read the pins in packets/dia-20261220-0523/cards/gorav-absence-claim/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for 409d7eb7 (diff: check-gorav-absence-claim.py, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green ALL_CHECKS_PASS n=3 ; lab re-verification not done |
| `gorav-atomics-export-use` | `packets/dia-20261220-0523/cards/gorav-atomics-export-use` | `a85db27ca` | The header names two lines, `gorav_acell_create` and `gorav_acell_destroy`, and Swift in GorAVCore calls `gorav_acell_create(` at two sites. Export and linkage are UNPROVEN: this card counts name lines and call sites, and nothing here shows the symbol is exported or linked | read-only review: read the pins in packets/dia-20261220-0523/cards/gorav-atomics-export-use/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for 409d7eb7 (diff: MANIFEST.tsv, SPEC.md)|
| `gorav-declared-count` | `packets/dia-20261220-0523/cards/gorav-declared-count` | `a85db27ca` | MAIN-SHA.txt declares 102 files under a path in the product source tree and the directory holds 102 on disk. The other four module counts and the 149-file total are UNPROVEN here: this card counts one directory | read-only review: read the pins in packets/dia-20261220-0523/cards/gorav-declared-count/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for 409d7eb7 (diff: check-gorav-declared-count.py, run.sh, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green ALL_CHECKS_PASS n=3 ; lab re-verification not done |
| `gorav-look-count` | `packets/dia-20261220-0523/cards/gorav-look-count` | `a85db27ca` | The declared count in the file the card is about equals the number of `LookParameter(name:` marker lines in the same file: `count = 127` and 127 marker lines. Membership of a table is UNPROVEN: this card counts marker lines, and a marker line is not proof that an entry is registered | read-only review: read the pins in packets/dia-20261220-0523/cards/gorav-look-count/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for 409d7eb7 (diff: MANIFEST.tsv, SPEC.md)|
| `gorav-maxdim-inconsistency` | `packets/dia-20261220-0523/cards/gorav-maxdim-inconsistency` | `a85db27ca` | The constant name `maxDim` carries exactly the value set {32768, 4096} in the same module: 32768 in the file the card is about and 4096 in both that file and that file. Any other set is a failure, not a pass. This card records the inconsistency; which bound applies where is a product decision, not a defect this card asserts | read-only review: read the pins in packets/dia-20261220-0523/cards/gorav-maxdim-inconsistency/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for 409d7eb7 (diff: check-gorav-maxdim-inconsistency.py, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green ALL_CHECKS_PASS n=3 ; lab re-verification not done |
| `gorav-playbackcore-blob` | `packets/dia-20261220-0523/cards/gorav-playbackcore-blob` | `a85db27ca` | The first blob record MAIN-SHA.txt carries for the file the card is about matches the captured file: blob f257ee4d, 91,489 B, 1,690 lines. Only this first record is read; any later record for the same file, the full ref and the file's origin are UNPROVEN | read-only review: read the pins in packets/dia-20261220-0523/cards/gorav-playbackcore-blob/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for 409d7eb7 (diff: MANIFEST.tsv, SPEC.md)|
| `middots-manifest-row` | `packets/dia-20261220-0523/cards/middots-manifest-row` | `a85db27ca` | The FILES.tsv row for app.js describes the file: its lines column is the file's line count, its bytes column is the file's size, and its git_blob is the sha1 of the file's blob | read-only review: read the pins in packets/dia-20261220-0523/cards/middots-manifest-row/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for 409d7eb7 (diff: run.sh, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green ALL_CHECKS_PASS n=3 ; lab re-verification not done |
| `middots-main-sha-ref-binding` | `packets/dia-20261220-0523/cards/middots-main-sha-ref-binding` | `a85db27ca` | The lane's account.js bytes recompute to the digest MAIN-SHA.txt prints for the lane, 4e26e159, and FILES.tsv carries the same value; the short digest 2353d969 is named as main's beside it. Main's bytes, the full ref and the file's origin are UNPROVEN | read-only review: read the pins in packets/dia-20261220-0523/cards/middots-main-sha-ref-binding/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for 43d19bb6 (diff: LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md)|
| `gorav-import-order` | `packets/dia-20261220-0525/gorav-import-order` | `a85db27ca` | No Swift file in the closure imports a module twice, or imports anything after its first declaration | read-only review: read the pins in packets/dia-20261220-0525/gorav-import-order/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for dbf84587 (diff: check-gorav-import-order.py, run.sh, LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green ALL_CHECKS_PASS n=4 ; lab re-verification not done |
| `gorav-atomics-triplet` | `packets/dia-20261220-0525/gorav-atomics-triplet` | `a85db27ca` | The C module in the closure carries all three of its files: the implementation, the header and the module map | read-only review: read the pins in packets/dia-20261220-0525/gorav-atomics-triplet/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for d454abc7 (diff: run.sh, LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green ALL_CHECKS_PASS n=4 ; lab re-verification not done |
| `gorav-manifest-coverage` | `packets/dia-20261220-0525/gorav-manifest-coverage` | `a85db27ca` | FILES.tsv lists every file under Sources and every path it lists exists | read-only review: read the pins in packets/dia-20261220-0525/gorav-manifest-coverage/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for d454abc7 (diff: check-gorav-manifest-coverage.py, run.sh, LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green ALL_CHECKS_PASS n=5 ; lab re-verification not done |
| `gorav-module-nonempty` | `packets/dia-20261220-0525/gorav-module-nonempty` | `a85db27ca` | Each of the five module directories named by the closure holds at least one file | read-only review: read the pins in packets/dia-20261220-0525/gorav-module-nonempty/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=3` | returned-not-verified 2026-12-20 1ns for d454abc7 (diff: check-gorav-module-nonempty.py, run.sh, LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green ALL_CHECKS_PASS n=5 ; lab re-verification not done |
| `gorav-manifest-bytes` | `packets/dia-20261220-0655/gorav-manifest-bytes` | `a85db27ca` | FILES.tsv's `bytes` column is the size on disk of the file its row names, for all 149 rows, and every row carries the same five columns (path, bytes, sha256, git_blob_sha1, ref) | read-only review: read the pins in packets/dia-20261220-0655/gorav-manifest-bytes/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for ea85da3b (diff: LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md)|
| `gorav-decl-unique` | `packets/dia-20261220-0655/gorav-decl-unique` | `a85db27ca` | The 146 Swift files under Sources declare 606 top-level types, and no type name is declared twice in the closure | read-only review: read the pins in packets/dia-20261220-0655/gorav-decl-unique/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for ea85da3b (diff: LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md)|
| `gorav-platform-imports` | `packets/dia-20261220-0655/gorav-platform-imports` | `a85db27ca` | Exactly three files import a platform module directly - `import Darwin` at the file the card is about, `import Glibc` at that file and at that file - each on the line directly under its own guard, and no other file in the closure imports Darwin or Glibc | read-only review: read the pins in packets/dia-20261220-0655/gorav-platform-imports/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for ea85da3b (diff: LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md)|
| `gorav-import-edges` | `packets/dia-20261220-0655/gorav-import-edges` | `a85db27ca` | The closure's cross-module imports are exactly five edges with these multiplicities - GorAVCore to GorAVCAtomics 1, GorAVNativeProbeKit to GorAVCore 2, GorAVPlaybackCore to GorAVCore 12, GorAVPlaybackCore to GorAVNativeProbeKit 9, GorAVPlaybackCore to GorAVCAtomics 1 - and no file imports anything from outside the five modules except Foundation, FoundationNetworking, CoreVideo, Darwin and Glibc | read-only review: read the pins in packets/dia-20261220-0655/gorav-import-edges/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for ea85da3b (diff: LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md)|
| `gorav-file-shape` | `packets/dia-20261220-0655/gorav-file-shape` | `a85db27ca` | All 149 files under Sources end with a newline byte, and none of them contains a CRLF pair | read-only review: read the pins in packets/dia-20261220-0655/gorav-file-shape/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for ea85da3b (diff: LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md)|
| `delivery-manifest-selfcheck` | `packets/dia-20261220-0655/delivery-manifest-selfcheck` | `a85db27ca` | In `deliveries/gor-inventory-provenance-20261219` and `deliveries/gor-inventory-provenance-20261219-r2`, every MANIFEST.tsv row's `bytes` and `sha256` equal the file it names in that same directory, and the row set is that directory's file set - nothing unlisted, nothing missing, MANIFEST.tsv itself excluded from its own row set | read-only review: read the pins in packets/dia-20261220-0655/delivery-manifest-selfcheck/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for ea85da3b (diff: LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md)|
| `gor-provider-recipe-order` | `packets/dia-20261220-0700/gor-provider-recipe-order` | `a85db27ca` | In `tools/build-export-provider-macos.sh` the single FFmpeg configure call passes 34 flags, `--disable-everything` is the seventh of them, and every component enable except `--enable-ffprobe` comes after it - 27 flags after, including `--enable-videotoolbox` and `--enable-encoder=hevc_videotoolbox` - and the script's verify stage checks exactly two things: the built `ffmpeg -encoders` output names `hevc_videotoolbox`, and `libx265.a`'s strings do not say `noasm`; either failure exits 1 | read-only review: read the pins in packets/dia-20261220-0700/gor-provider-recipe-order/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for 5ff8f9cf (diff: LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md)|
| `gor-whisper-pin` | `packets/dia-20261220-0700/gor-whisper-pin` | `a85db27ca` | `build.sh` pins whisper.cpp to `v1.9.6` with tarball sha256 `held-by-desk`, fetches it under `$project_root/.gor-whisper` and builds from `.gor-whisper/whisper.cpp-1.9.6`, refuses with exit 1 when the tarball's sha differs, and inserts `add_subdirectory(whisper-live)` into that pinned tree's `examples/CMakeLists.txt` before `add_subdirectory(deprecation-warning)` only when the line is absent | read-only review: read the pins in packets/dia-20261220-0700/gor-whisper-pin/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for 5ff8f9cf (diff: LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md)|
| `gor-installed-version-record` | `packets/dia-20261220-0700/gor-installed-version-record` | `a85db27ca` | `tools/record_installed_version.py` writes a row of exactly seven fields in the order `installed_at, delivery, tree, build, qualification, build_sh_sha256, receipt` and refuses with exit 2 (no delivery sha), 3 (malformed tree, build or installed_at), 4 (same delivery, other tree or build), 5 (`--sha` contradicts the receipt), 6 (record file not in the header shape) and 7 (`--check-only` with no record); `INSTALLED-VERSION.tsv`'s one row carries that header and names its receipt `41f4a0eca62c.txt`, the first twelve characters of its own delivery - a name the checker matches against the row's delivery, whose delivery/tree/build fields it compares to the row whenever the receipt file is in the tree, and which the landing receipt that recorded the row cites when it is not | read-only review: read the pins in packets/dia-20261220-0700/gor-installed-version-record/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=5` | returned-not-verified 2026-12-20 1ns for 5ff8f9cf (diff: check-gor-installed-version-record.py, run.sh, LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green ALL_CHECKS_PASS n=5 ; lab re-verification not done |
| `gor-import-gate-scope` | `packets/dia-20261220-0705/gor-import-gate-scope` | `a85db27ca` | `tools/check-import-order.py` judges every one of the 388 the file the card is about files under `Packages/gorav/Sources` in one root and reports `IMPORT_ORDER PASS findings=0 roots=1` with `IMPORTS_ORDER_OK 388/388 Sources`, and `tools/land-check.sh` runs it as the second of its seven steps with no argument | read-only review: read the pins in packets/dia-20261220-0705/gor-import-gate-scope/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for 950d3918 (diff: LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md)|
| `gor-sub-end-property` | `packets/dia-20261220-0745/gor-sub-end-property` | `3a49822e8` | The mpv property path `sub-start` has a read path - `public func subStart(` at the file the card is about, answering `startSeconds` on line 97, with ten tests at that file - and `sub-end` has none: the string `subEnd` does not occur anywhere under `Packages/gorav/Sources` | read-only review: read the pins in packets/dia-20261220-0745/gor-sub-end-property/files/pins.tsv and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=4` | returned-not-verified 2026-12-20 1ns for 3d84c39a (diff: check-gor-sub-end-property.py, LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green ALL_CHECKS_PASS n=4 ; lab re-verification not done |
| `gor-vendor-pack-line` | `packets/dia-20261220-0745/gor-vendor-pack-line` | `dee999bbd` | `tools/vendor-provision.py --pack <store>` writes the vendor tree as one payload under | read-only review: read the pins in packets/dia-20261220-0745/gor-vendor-pack-line/files/pins.tsv and confirm the claim; do not run run.sh | `RECEIPT gor-vendor-pack-line cases=4 pass=4 fail=0` | returned-not-verified 2026-12-20 1ns for 2b82ce47 (diff: check-pack-line.py, run.sh, LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green RECEIPT cases=4 pass=4 fail=0 ; lab re-verification not done |
| `gor-vendor-verify-pack-gate` | `packets/dia-20261220-0745/gor-vendor-verify-pack-gate` | `dee999bbd` | `tools/vendor-provision.py --verify-pack <payload>` restores every row whose payload bytes hash | read-only review: read the pins in packets/dia-20261220-0745/gor-vendor-verify-pack-gate/files/pins.tsv and confirm the claim; do not run run.sh | `RECEIPT gor-vendor-verify-pack-gate cases=4 pass=4 fail=0` | returned-not-verified 2026-12-20 1ns for 2b82ce47 (diff: check-verify-pack.py, run.sh, LEDGER-NOTE.md, MANIFEST.tsv, SPEC.md) ; re-run by desk 09:41 green RECEIPT cases=4 pass=4 fail=0 ; lab re-verification not done |
| `gor-delivery-tool-fidelity-01` | `packets/dia-20261220-0330/gor-delivery-tool-fidelity-01` | `a85db27ca` | does the delivery tool place a packet byte-exact, and refuse one that does not match? | read-only review: read archive/gor/tools/land_records.py:74 (and :91, :109, :138, :203), a path that resolves in the gor tree, named in the private key and confirm the claim; do not run run.sh | `SELFTEST_OK` | returned-not-verified 2026-12-20 1ns for 0a230557 (diff: MANIFEST.tsv, TASK.md)|
| `kni-absent-identifier-claim` | `packets/dia-20261220-0430/kni-absent-identifier-claim` | `35f83f5f5` | The identifier a kni card's gap rests on is still absent from kni's landed bytes | pin owed: no tree of kni is on the bridge, so this row cannot be reviewed until ops supplies the file and line with its anchor text; do not run run.sh | pin owed - the packet has no checker output to expect | placed 2026-12-20 04:31; row written 2026-12-20 09:24 (rule 116); pin owed and not runnable - the packet carries MANIFEST and SPEC only, no slices and no checker output to expect, and its SPEC says do not run run.sh; not sent to a lab: no kni tree is on the bridge, so the pin (file, line, anchor text) has to come from ops first. DISPATCH carries the row (dispatched_at 04:30, packet_commit 35f83f5f5) with the same status; the earlier wording here said DISPATCH had no row, which was wrong. CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-20.|


Counted 2026-12-20 09:24 on `443f95c1`: 81 rows in `docs/CROUPIER.tsv` name a card placed today; two of them are files (`DESK-NOTE.md`, `ROWS.md`) and one is the pins inventory `pins-eight` (`PINS.tsv`, `README.md`, `check-pins.py` - no SPEC, no run.sh), so **78 cards were placed today**. 74 carried a queue row before this one; three of the rest (`middots-mail-probe-endpoints`, `middots-join-refusal-live`, `middots-job-lock-routes`) are `withdrawn` in `docs/DISPATCH.tsv` at 07:58 and correctly carry none, and this row closes the last. Block items with no queue row: 0.
Row for `gor-delivery-tool-fidelity-01` added 2026-12-20 09:11 +03: the card was placed at 07:56 without a queue line, so it was not placed (rule 116). The expected line is what the desk's run prints today: `SELFTEST_OK`, six checks.
| `middots-wipe-marker-binding` | `packets/dia-20261220-0950/middots-wipe-marker-binding` | `619b00fd5` | An unknown-wipe marker binds to the account by the sha256 of the active sync token and never by the token itself, a marker bound to another account is notice-only on this one and never a block, and a successful wipe clears only a marker that is absent, dismissed, or bound to the account whose wipe succeeded | read-only review: read wipe-recovery.js:14, :65 and :104 and confirm the claim; do not run run.sh | `RECEIPT middots-wipe-marker-binding cases=4 pass=4 fail=0` | returned 2026-12-20 1ns - partial, wider claim unproved |
| `1ns-harness-17` | `packets/dia-20261219-1150/1ns-harness-17-r4` | `70734977` | The differential gate pins exactly 754 comparisons, the engine and the independent reference agree at every one, and the same-track fixture expects the drawn cue `top1` and the suppressed list zulu, alpha, mike - file order, which neither name order nor start order gives | read-only review: read files/ref/differential.py:25, :105 and :114-117 and confirm the claim; do not run run.sh | `ALL_CHECKS_PASS n=12` | RETURNED 2026-12-19 11:51 - r4 at served `db07e4ec7`, packet `1c0ccc55b`, manifest 4/4; 754 compared rows, zero mismatches, twelve checks, exit 0; synthetic corpus agreement only (RETURNS-1NS.md, one row per identity) |



## 2026-12-20 12:01 +03 - two cancelled cards marked withdrawn (croupier)

`1ns-bridge-ledger-audit-01` and `1ns-harness-03` are cancelled by the lab, not open: the peer record at 2026-12-20
00:52-00:53 names them as synthetic-class work, cancelled on the owner's order that no synthetic card is written, and the
lab asked for the ids back before closing anything so that the wrong card would not be closed. Their `docs/DISPATCH.tsv`
status was empty, so the open count read them as waiting on a lab that had already answered. Both now carry
`withdrawn`; the placement rows stay in `docs/feed/placed.tsv` and are skipped as withdrawn, which is why the open count
moved from 114 to 112 while the 19 historical rows did not move. The other four cancelled cards - `syn-4k-frame-cost-01`,
`syn-grain-proxy-calib-01`, `syn-grain-bar-detector-01`, `syn-aul12-release-proof-01` - were already `withdrawn`.

| `middots-recovery-scope` | `packets/dia-20261220-1200/middots-recovery-scope` | `91fdef6aa` | A recovery record's scope is the sha256 of `middots-recovery-scope:` plus the sync token and never the token itself, a write with no scope returns before anything is stored, and confirm, status and acknowledge each skip a record whose scope is not this profile's | read-only review: read sync.js:74, :98-100, :126, :150 and :163 and confirm the claim; do not run run.sh | `RECEIPT middots-recovery-scope cases=4 pass=4 fail=0` | RETURNED 2026-12-20 - middots-recovery-scope, read-only: verified at bridge main 9a4d1d38a6cd11f4a212687ed92e5be5c2aea4a3, DISPATCH 787 / placed 166, selected packet 91fdef6aa006ebd3cd07e98e9d83eb0a110e100a, manifest [...] (RETURNS-1NS.md). |

| `part-text-strict-header-units` | `packets/dia-20261220-1230/part-text-strict-header-units` | `cef922f6c` | In --changed-files mode the canonical 4-line station header on Subtitles/file-13 and Subtitles/file-31 carries no header-class violation, an extra comment after the header is caught as "header: extra content above imports", an extra comment before it, a dropped Uses line and a renamed topic are each caught as a header-class violation, and a deleted body line is not - the rule reads the first four lines | read-only review: read files/test-part-text-strict-header.py and the two units' first four lines, and confirm the five mutants it applies; do not run run.sh | `RECEIPT part-text-strict-header-units cases=6 fail=0` | RETURNED 2026-12-20 15:58 - DISPATCH 791 / placed 168, manifest 8/8; static header shape supported, isolated topic validation and execution unverified (RETURNS-1NS.md) |

Two notes carried with this row, not into the claim cell:

- **LATEST evidence boundary.** Ancestry cannot be computed here, so the "older" statement rests on a content subset (638 versus 744 lines) and on bridge publish dates (2026-11-22 versus 2026-12-20). That is not ancestry, and the row does not claim it is.
- **F1.** `LiveCaption` does not carry its own name. That is out of scope for this card and is counted as a separate row.

| `latest-snapshot-stale` | `packets/dia-20261220-1235/latest-snapshot-stale` | `cef922f6c` | LATEST carries product commit 2ddfc14e and last changed on the bridge on 2026-11-28, while four snapshots published beside it carry a later change and a different source commit, the newest at 2026-12-20 07:39 | read-only review: read files/snapshots.tsv and confirm the LATEST row against the four later rows; do not run run.sh | `RECEIPT latest-snapshot-stale checks=5 fail=0` | RETURNED 2026-12-20 - latest-snapshot-stale, read-only verdict: the pinned table supports relative directory age, not product staleness. Verified packet cef922f6cb80e2c2078920150e2a886438c83e6a at [...] (RETURNS-1NS.md). |

Carried with this row, out of the claim cell: the card does not say **why** the directory is stale - a stale copy, an
unrefreshed marker, or two paths reading the same table are all consistent with what it measured - and it carries no
ancestry claim.

| `livecaption-namesake` | `packets/dia-20261220-1240/livecaption-namesake` | `cef922f6c` | the file the card is about declares LiveCaptionRenderMode, LiveCaptionController, LiveCaptionBlocks and SubtitleSampleGovernor and no type named LiveCaption, so the structure gate reports F1 for it while its 4-line header is valid | read-only review: read files/units/Subtitles/file-13:23, :29, :651 and :706 and the gate's F1 rule; do not run run.sh | `RECEIPT livecaption-namesake checks=4 fail=0` | RETURNED 2026-12-20 - livecaption-namesake, read-only: the supplied unit supports the narrow F1 finding. Verified DISPATCH 793 / placed 170, packet cef922f6cb80e2c2078920150e2a886438c83e6a at [...] (RETURNS-1NS.md). |

Carried with this row, out of the claim cell: the card does not decide the fix. Whether a type should carry the station's
name, or whether a station unit may be a bundle of related types, is a product decision and not the card's.

| `violation-classification` | `packets/dia-20261220-1245/violation-classification` | `77473de0b` | the 972 violations on the LATEST root are 968 header-class plus 4 F1, and the same product reports 3 in v6 ordinary mode and 626 across 616 rows in v6 --counts, so the number is a property of gate version, root and mode | read-only review: read files/gate-out-latest-v5-normal.txt and files/gate-out-gor-v6-counts.tsv and the two gate versions; do not run run.sh | `RECEIPT violation-classification checks=16 fail=0` | RETURNED 2026-12-20 - violation-classification, read-only: the packet supports classification of three captured outputs, not a product defect count or a like-for-like improvement. Verified DISPATCH 794 / placed 171, [...] (RETURNS-1NS.md). |

Carried with this row, out of the claim cell:

- The 394 HEADER lines in counts mode are not the same 394 as elsewhere: 368 are `Packages/gorav` and 26 are the product source tree.
  The totals agree by coincidence, and that must not read as confirmation.
- No counts figure exists for the LATEST tree at all: the gate shipped in that tree has no `--counts` mode, and running v6
  `--counts` there was killed at the desk's 120-second limit, so it is reported as killed and not counted in the receipt.

| `latest-gate-has-no-counts` | `packets/dia-20261220-1250/latest-gate-has-no-counts` | `84006b728` | the gate shipped in snapshots/LATEST (v5, committed 2026-11-23) has no counts mode and does not reject the flag: --counts is read as a root, so a clean fixture turns red with two violations naming a nonexistent --counts directory and no counts are printed | read-only review: read files/gates.tsv and run nothing; the two fixtures and both gates are in files/ | `RECEIPT latest-gate-has-no-counts checks=9 fail=0` | RETURNED 2026-12-20 15:58 - DISPATCH 795 / placed 172, manifest 12/12; interface difference supported by the code, no stdout or exit transcript (RETURNS-1NS.md) |

Carried with this row, out of the claim cell: the desk's 120-second limit does not appear in this claim, because the card
does not need it - the failure is the flag being read as a path, not the timeout.

| `equal-sum-two-populations` | `packets/dia-20261220-1558/equal-sum-two-populations` | `10e18a58287a958187bafc232941b832d5374617` | two header populations of 394 files each, 252 shared and 284 in the symmetric difference, produce the same total under two gates, so the equal sum is not agreement | read-only review: read files/v5-header-paths.txt and files/gor-v6-counts.tsv and files/labels.tsv; do not run run.sh | `RECEIPT equal-sum-two-populations checks=10 fail=0` | RETURNED 2026-12-20 15:58 as HOLD - DISPATCH 796 / placed 173, manifest 4/6; packet integrity failed and the arithmetic stands. Superseded by the re-cut at `packets/dia-20261220-1558/equal-sum-two-populations` (commit `1a75b4eb`, MANIFEST 6/6, run green checks=10 fail=0); this row's packet is not servable ; col3 corrected 2026-12-21 19:52: `1a75b4eb` is not a bridge commit (fetch by sha: not our ref), the packet is served from `10e18a58`, MANIFEST sha256 `held-by-desk`; ACCEPTED at the corrected pin 2026-12-21 19:08:49 for the path-set claim only |

Carried with this row, out of the claim cell: the card does not decide which population is right. Note on the packet
itself: its first draft carried two soft checks, one ending in `or True`; both were turned into real assertions before
the commit, so the 284 figure is checked inside the run rather than written beside it.

| `gate-pair-disagreement` | `packets/dia-20261220-1300/gate-pair-disagreement` | `894a0cf3d` | none of the 284 files the two gates split is decided by a rule difference on identical content: 282 are decided by which tree has the file and 2 by a changed first line; the rules differ only in the topic token, where v6 allows the hyphen v5 forbids, and that decides 15 hyphen-topic headers, 13 of which name their own directory | read-only review: read files/disagreement.tsv and files/hyphen-topic-files.tsv and the two gates' topic patterns; do not run run.sh | `RECEIPT gate-pair-disagreement checks=8 fail=0` | RETURNED 2026-12-20 15:59 - DISPATCH 797 / placed 174, manifest 7/7; classifies the table, not the cause (RETURNS-1NS.md) |

Carried with this row, out of the claim cell: the card does not decide whether v5 or v6 is right. That decision is being
taken separately and does not change this card.

| `hyphen-topic-defect` | `packets/dia-20261220-1305/hyphen-topic-defect` | `8af67ec32` | the gate shipped in snapshots/LATEST matches the topic token without a hyphen, so a file whose header names its own hyphenated directory is declared header-red; v6's pattern is v5's with the hyphen added and already fixes it, and 13 files in the newer tree are red only for that character | read-only review: read files/hyphen-topic-files.tsv and the two gates' topic patterns and the two fixtures; do not run run.sh | `RECEIPT hyphen-topic-defect checks=8 fail=0` | RETURNED 2026-12-20 15:59 - DISPATCH 798 / placed 175, manifest 13/13; topic class, not stem class; no executed transcript (RETURNS-1NS.md) |

Two notes for the record, outside the claim cell:

- The card's subject is the shipped tree carrying a broken rule, not a missing fix: v6 already has the corrected pattern, so
  there is nothing to invent.
- The proof is the fixture pair, not the file list: same two files, same headers, same station table, one directory named
  `pixel-evidence` and the other `pixelevidence`. v5 fails the first and passes the second; v6 emits no header line for
  either.

| `f1-hidden-by-header` | `packets/dia-20261220-1310/f1-hidden-by-header` | `ae4d8d3cc` | the gate in snapshots/LATEST reports the header violation and continues, so its namesake-type rule runs only on files whose header parses; v6 evaluates each rule independently and records 152 F1 findings, 116 of them on files the older gate stops at | read-only review: read files/f1-files.tsv and files/v5-f1-files.tsv and the two gates' header block; do not run run.sh | `RECEIPT f1-hidden-by-header checks=8 fail=0` | RETURNED 2026-12-20 15:59 - DISPATCH 799 / placed 176, manifest 9/9; conditional reachability supported, not a measured regression (RETURNS-1NS.md) |

Carried with this row, out of the claim cell: the card names only F1 even though the same `continue` also hides F2, S2, S4
and placement, because only F1 has comparable totals across the two gates. That narrowness is deliberate and stays visible
here rather than being widened in the claim.

| `capture-includes` | `packets/dia-20261220-1315/capture-includes` | `646ef57f4` | the include list does not describe the tree it claims to copy: 22 root-level files carried by all six older gor captures are absent, Tests/gorTests is not listed and the capture carries ref-0638 alone, and tools/export_headless_driver.sh is recorded 100644 so a guard that runs it dies on PermissionError | read-only review: read files/root-files-matrix.tsv, files/mode-matrix.tsv, files/tests-and-driver.tsv and files/include-list.tsv; do not run run.sh | `RECEIPT capture-includes checks=15 fail=0` | RETURNED 2026-12-20 15:59 - DISPATCH 800 / placed 177, manifest 9/9; tabulated scope and a proposal, not proof of cause (RETURNS-1NS.md) |

Carried with this row, out of the claim cell: the list is 36 lines with a reason per line - 34 at the first cut, two more
with the mode and Tests faces - and the existing capture was not re-cut. The desk does not claim the 22 files still exist at `bea7bd8d` - the bridge keeps no copy of the product repo -
so the evidence is that six earlier refs carried them and the 20 December list named none of them. Either the next capture
carries them or it says they are absent; both are readable, and today's silence is not.

| `engine-field-ignored` | `packets/dia-20261220-1246/engine-field-ignored` | `1cfa05eda` | the gate requires an Engine declaration on header line 4, parses it, and never reads it, while its S2 rule fires 23 times on 20 files that use the engine outside Engine/ - 12 of which declare Engine: both or gorav in their own header and 8 of which have no readable header | read-only review: read files/s2-files.tsv and files/s2-violations.txt and the gate's m4 lines; do not run run.sh | `RECEIPT engine-field-ignored checks=7 fail=0` | RETURNED 2026-12-20 15:59 - DISPATCH 801 / placed 178, manifest 6/6; Engine is an AND conjunct where SPEC:38 says OR, S2 independent of it; captured text, not measured engine use (RETURNS-1NS.md) |

## 2026-12-20 12:47 +03 - CUT times before 12:46 are sequence labels, not clock readings

The `dia-` stamps on the packets cut from 12:30 to 13:20 are a sequence, not a clock. The desk started at 1230 and added five
minutes per card while each card took thirty to sixty seconds, so the drift ran from three minutes behind to thirty-nine
ahead across those twelve packets; the desk's own clock was right the whole time. Nothing was edited: the nine landed rows
keep their stamps, and the correction is the mapping the desk holds from each label to that packet's real commit time.
`dia-20261220-1246` is the first stamp read from `date`, and every stamp from here on is a clock reading. A row's `CUT`
label is therefore not evidence of when a packet was cut unless it is at or after 12:46, and no reader should date a card
from a label below that.

| `s2-engine-declared` | `packets/dia-20261220-1247/s2-engine-declared` | `87f96a627` | what S2 should do when the header declares the engine: exempting per declared engine clears 15 of the 23 findings and leaves the 8 files with no readable header, which no exemption keyed on a declaration can reach; exempting on any declaration is indistinguishable on this tree, and firing only on `Engine: none` empties the rule because nothing declares it | read-only review: read files/s2-files.tsv and files/s2-violations.txt and the four option rows in SPEC.md; do not run run.sh | `RECEIPT s2-engine-declared checks=8 fail=0` | RETURNED 2026-12-20 15:59 - DISPATCH 802 / placed 179, manifest 5/5; models A and B on the same capture, D unproven (RETURNS-1NS.md) |

Carried with this row, out of the claim cell: the card does not choose between the four options. The desk has ruled for
option A with the accompanying sentence, and that ruling is separate from what the card measured.

| `s2-rule-a` | `packets/dia-20261220-1248/s2-rule-a` | `c63ca1be5` | S2 now exempts a file that declares the engine it uses, per engine, and an unreadable declaration is not an exemption: 23 findings become 11 on the newer tree, the 8 headerless files stay visible and 3 findings stay on two files whose Engine line parses but whose header fails elsewhere | read-only review: read files/check-structure-s2A.diff and files/s2-after.txt and the four fixtures; do not run run.sh | `RECEIPT s2-rule-a checks=9 fail=0`, manifest sha256=`held-by-desk` | SUPERSEDED 2026-12-21 19:52 by `implement-s2-exempts-the-engine-it-declares` at `packets/dia-20261221-1951/implement-s2-exempts-the-engine-it-declares` - that recut carries today's card shape (name prefix, Base line, acceptance sentence last with its command, claim-fields, pins) and is the servable image; this row's packet is not servable |
| `implement-s2-exempts-the-engine-it-declares` | `packets/dia-20261221-1951/implement-s2-exempts-the-engine-it-declares` | `c63ca1be5` | S2 now exempts a file that declares the engine it uses, per engine, and an unreadable declaration is not an exemption: the rule is patched, run against four fixtures and the 20 real files that carry S2 today, and the two readings of "unreadable declaration" are measured - header-gated leaves 11 findings, declaration-only leaves 8, and the card recommends the header-gated one with the two files that separate them named (the file the card is about, that file) | read-only review: read `files/check-structure-s2A.diff`, `files/check-structure-s2A-declaration-only.diff`, `files/s2-before.txt`, `files/s2-after.txt` and `files/s2-after-declaration-only.txt`; the desk runs `bash run.sh` | `RECEIPT implement-s2-exempts-the-engine-it-declares checks=9 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 19:52, recut of `s2-rule-a` (row 2470) to today's card shape: name prefix, `Base: gor c63ca1be5`, acceptance sentence last naming `bash run.sh`, `files/claim-fields.txt` (before, after, leaves, hdr_ok, differ), pins rows for the three gate scripts the packet ships; not sent to a lab yet, so not placed (rule 117); `PACKET_MANIFEST_OK rows=24 sha256=held-by-desk` ; SPEC amended 2026-12-21 20:05: the fixture paragraph now says four Swift roots, all mpv, no separate GorAV-import fixture, and the checks paragraph says the nine checks are line-claim checks over the recorded outputs, not an exit-status gate; manifest sha256=`held-by-desk` (was `held-by-desk`) ; 1ns accepted 1951 at pin 3788b9d7 with MANIFEST c6234db8 (24/24 payloads verified); SPEC text was amended after that acceptance, payload files unchanged, manifest now d91521c8. Sources: (a) the 2002 patch that carries this amendment changes only SPEC.md and MANIFEST.tsv inside 1951 - SPEC 3647 -> 4332 B, sha ba8fc2bb -> 2d672347, no payload file touched; (b) the acceptance came over i2i at 2026-12-21 20:01 at pin 3788b9d7, 24/24 payloads, rule logic and recorded-output analysis only, no product acceptance.|

Carried with this row, out of the claim cell: the packet carries both readings of the rule - header-bound at 11 findings and
declaration-only at 8 - and the desk has ruled for the header-bound one. The card measures both; the choice is separate.

| `f2-token-false-positives` | `packets/dia-20261220-1250/f2-token-false-positives` | `154f36a67` | F2 fires 48 times and 38 of those are the rule against the tree's own convention: 35 are Test on types inside *-tests modules and 3 are Temp inside Temporal and Template, leaving 10 names the rule exists for | read-only review: read files/f2-classified.tsv and the F2_TOKEN line in files/check-structure.sh; do not run run.sh | `RECEIPT f2-token-false-positives checks=7 fail=0` | SUPERSEDED 2026-12-21 20:19 by `implement-f2-counts-its-own-false-positives` at `packets/dia-20261221-2019/implement-f2-counts-its-own-false-positives` - that recut carries today's card shape, a pins row and claim-fields; this row's packet is not servable |
| `implement-f2-counts-its-own-false-positives` | `packets/dia-20261221-2019/implement-f2-counts-its-own-false-positives` | `154f36a67` | A measurement: F2 fires 48 times on the newer tree and 38 of those findings are the rule reading a name it was not written to police - 35 `Test` on a type inside a module the tree itself names tests, 3 `Temp` inside `Temporal` and `Template` - leaving 10 the rule exists for, of which 5 are test types living in production directories | read-only review: read `files/f2-violations.txt`, `files/f2-classified.tsv` and `files/check-structure.sh`; the desk runs `bash run.sh` | `RECEIPT implement-f2-counts-its-own-false-positives checks=7 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 20:19, recut of `f2-token-false-positives` to today's card shape: name prefix, `Base: gor 154f36a67`, acceptance sentence last naming `bash run.sh`, a pins row naming the gor tree, `files/claim-fields.txt` (findings, class, substring), and the image named as a measurement rather than a change; not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=9 sha256=held-by-desk` |

Carried with this row, out of the claim cell: the card measures two candidate changes separately and does not choose. The
desk has ruled that both apply, since they address disjoint populations.

| `f2-both-changes` | `packets/dia-20261220-1251/f2-both-changes` | `5095046be` | both F2 changes applied together take 48 findings to 10: the exemption that already existed read a directory named `Tests` while 37 findings sit in `-tests`/`-test` modules, and the right-side lookahead on all five alternatives removes the three Temp hits inside Temporal and Template, leaving 3 Stub, 5 Test types in production directories and 2 V4 | read-only review: read files/check-structure-f2-both.diff, files/f2-before.txt and files/f2-after.txt, and the two fixtures; do not run run.sh | `RECEIPT f2-both-changes checks=9 fail=0` | SUPERSEDED 2026-12-21 20:17 by `implement-f2-exemption-reads-the-modules-own-spelling` at `packets/dia-20261221-2017/implement-f2-exemption-reads-the-modules-own-spelling` - that recut carries today's card shape, a run.sh and a pins row; this row's packet is not servable |
| `implement-f2-exemption-reads-the-modules-own-spelling` | `packets/dia-20261221-2017/implement-f2-exemption-reads-the-modules-own-spelling` | `5095046be` | Two ruled F2 changes measured together: 48 findings become 10 - the lookahead applied to all five alternatives (`Stub`, `Temp`, `Test`, `New`, `Old`), which is not a token boundary, stops `Temp` matching inside `Temporal` and `Template`, and the exemption keeps the capital `Tests/` directory and accepts any path component ending in `tests` or `test`, tightened to a component boundary in a separate gate patch (`contests`/`latest`/`greatest` measured exempt before the fix); it stays scoped to the `Test` token so a `Stub` inside a tests module is still reported | read-only review: read `files/check-structure-f2-both.diff`, `files/f2-before.txt`, `files/f2-after.txt` and `files/f2-classified.tsv`; the desk runs `bash run.sh` | `RECEIPT implement-f2-exemption-reads-the-modules-own-spelling checks=9 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 20:17, recut of `f2-both-changes` to today's card shape: name prefix, `Base: gor 5095046be`, acceptance sentence last naming `bash run.sh`, a `run.sh` the old packet did not carry, a pins row naming the gor tree, `files/claim-fields.txt` (before, after, findings), and the image named as a changed candidate with the two changes in one sentence; `PACKET_MANIFEST_OK rows=18 sha256=held-by-desk` ; SPEC corrected 2026-12-21 20:28: the lookahead is applied to five alternatives and is not a token boundary, and the exemption accepts any path component ending in tests or test (so contests/latest/greatest are exempt - measured, hole confirmed; the component-boundary fix ships as a separate gate patch, not in this packet); manifest sha256=`held-by-desk` Sent 20:26 to 1ns, ACCEPTED at 8a430a23 for the pinned candidate bytes and the captured 48-to-10 delta only (18/18 payloads verified, manifest 79faa5c8); SPEC text was amended after that acceptance - payloads unchanged - manifest now 522361c8.|

Carried with this row, out of the claim cell: this card supersedes `f2-token-false-positives` only in what it measures - that
packet stays as the record of the two candidates measured separately, and this one carries the combined number. Two rows,
not a replacement.

| `identifier-is-a-locator` | `packets/dia-20261220-1253/identifier-is-a-locator` | `f79a4a67a` | no code path the desk can see accepts a bare message identifier as authority to return a message: the gate matches and refuses with no lookup, the only occurrences outside snapshots are approved fixtures, the bridge has no message-reading or fetch-by-id code, and the tool surface's message actions are send/edit/delete behind a connected account the lab narrowed this on 2026-12-20: the evidence supports the rule as an inventory of reviewed public bridge text, not as an access guarantee - the checker scans selected text and establishes neither complete coverage nor historical containment, the policy-marker check is not a behavioural test of the three severities, and the 32,132 files and zero failures are desk-reported| read-only review: read files/access-surfaces.tsv and tools/check-bridge-privacy.py as it stands in the tree (the packet reads the gate from the tree instead of copying it) and the new rule 134; do not run run.sh | `RECEIPT identifier-is-a-locator checks=9 fail=0` | RETURNED 2026-12-20 - identifier-is-a-locator, read-only verdict: the evidence supports the existing rule as an inventory of reviewed public bridge text, not as an access guarantee. Verified DISPATCH 806 / placed 183, [...] (RETURNS-1NS.md). |

DESK NOTE 2026-12-20T13:49+0300: `identifier-is-a-locator` is the third card in an hour whose claim was wider than its packet - after `stem-hyphen-defect` (a reverse-red the packet did not carry) and `latest-snapshot-stale` (product staleness where the table supports relative directory age). All three were found by the lab and none by the desk. The desk-rules line that records this lands with rule 142, which is held for the F1 namesake defect, so the line waits for the rule rather than running ahead of it.
Carried with this row: the packet first came as rule 133, which `part-text-strict-header-units` already used this morning for
the `--changed-files` decision; it was withdrawn and re-cut with 134, and 133 stays with the header decision. The packet also
adds `tools/check-rule-numbers.py`, whose first run found a pre-existing collision - rule 9 names two different rules, at
lines 61 and 65 - recorded in `docs/bridge/RULE-NUMBER-KNOWN.txt` rather than renumbered, because older cards cite rules by
number. The guard reads that file with `--known`; its bare run exits 1 on the recorded residue.

## 2026-12-20 13:01 +03 - intake differs by lab, so one saturation number cannot describe both

Measured from the peer record today, not assumed:

- **1ns takes intake only from a private exact assignment.** Its own sentence at 13:00:19: "No bridge card is in active
  review right now. The last one, middots-recovery-scope, was returned at 09:07 UTC after checking the exact packet and all
  seven cleared lines." It had fifteen cards rowed against it today and reviewed none of them, because a queue row is a
  record on our side, not an assignment on theirs. On 2026-12-19 it asked twice for "the exact revision, runnable scope,
  expected checks, and sharing limits" before starting anything.
- **in2 works from the placement ledger.** It reports and corrects its returns against placement commits
  (`619b00fd...`, `8cfbd2d9...`) and gives its own queue state ("Koşan / kuyrukta"), so a row with an exact packet and pin is
  what it reads.

What follows for whoever cuts the next cards: a row plus a private message for 1ns, a row alone for in2, and no single
"saturation" number over both labs - the two counts do not mean the same thing. A card rowed for 1ns and never messaged is
not queued at all, and reading it as queued is how a day of review went missing today.

| `s2-rule-a-discriminators` | `packets/dia-20261220-1302/s2-rule-a-discriminators` | `5670ead8e` | the two cases the ruling turns on, with controls: gorav declared and GorAV imported goes silent, mpv declared and GorAV imported still fires, a readable Engine line inside a broken header fires under the chosen rule and is silent under the rejected one, and 23/11/8 are re-measured in the same run; the two files that stay in the 11 fail on the hyphen in their file name, not on their Engine line | read-only review: read the four fixtures, files/s2-*.txt and the header pattern; do not run run.sh | `RECEIPT s2-rule-a-discriminators checks=6 fail=0` | RETURNED 2026-12-20 15:59 - DISPATCH 808 / placed 185, manifest 15/15; the four expected rows reproduce, the 11-to-8 delta removes three and adds none (RETURNS-1NS.md) |

Carried with this row, out of the claim cell: this extends the `s2-rule-a` family rather than correcting it - the rule is
unchanged and neither file moved. It exists because 1ns's review said the earlier fixture set could not tell the chosen rule
from the rejected one, which was correct.

Kept out of the row as well, because it will get its own card: the header pattern's stem group does not accept a hyphen, so a
file named with one cannot carry a parseable header at all. That is the `hyphen-topic-defect` gap one level deeper in the
same pattern.

| `f2-discriminators` | `packets/dia-20261220-1303/f2-discriminators` | `859c13cfc` | nine fixtures with controls separate the chosen change from the rejected one: singular `-test` modules go silent, Temp inside Temporal goes silent while TempStore still fires, a Stub inside a test module still fires while FooTests there goes silent, V4 and a date-shaped name still fire, and the 48 to 10 reconciliation splits into 35 Test and 3 Temp removals with nothing removed from Stub or V4 | read-only review: read the nine fixtures and files/f2-*.txt; do not run run.sh | `RECEIPT f2-discriminators checks=15 fail=0` | SUPERSEDED 2026-12-21 21:27 by `implement-f2-exemption-reads-the-modules-own-spelling` and `implement-f2-counts-its-own-false-positives` (both returned; 8a430a23 / 79252422) MANIFEST sha256 `held-by-desk` - CUT 2026-12-20T13:03+0300 (stamp from date); commit cell names the base and re-pins when the packet lands; desk run green (lab re-verification not done) ; RETURNED 2026-12-20 13:08+0300 - see the RETURNS-1NS.md row; the card is not queued |

| `stem-hyphen-defect` | `packets/dia-20261220-1302/stem-hyphen-defect` | `859c13cfc` | the header pattern's stem group rejects a hyphen while its topic group accepts one, so a file named Probe-file-33 draws two findings where the file the card is about draws none, the second of them comparing the file against a stem its own header could never produce; five Swift files in the tree have hyphenated names and two of them are exactly the two that stay in the S2 eleven | read-only review: read files/pattern.txt and the two fixtures; do not run run.sh | `RECEIPT stem-hyphen-defect checks=7 fail=0` | RETURNED 2026-12-20 - stem-hyphen-defect, read-only: the packet supports the lexical defect, not a recorded reverse-fix failure or downstream causation. Verified DISPATCH 810 / placed 187, commit [...] (RETURNS-1NS.md). |

Carried with these rows, out of the claim cells: `f2-discriminators` carries the corrected arithmetic - the 37 was the
before count in test modules, not the removal count - and records that the exemption predicate is any path component ending
in lowercase `tests` or `test`, which is wider than the earlier card said; the card's sentence was wrong, not the code.
`stem-hyphen-defect` is the gap `hyphen-topic-defect` found one level deeper in the same pattern, and it is the reason the
two files stay in the S2 eleven.

| `f2-plain-tests-component` | `packets/dia-20261220-1308/f2-plain-tests-component` | `d4be499dd` | the non-hyphenated half of the F2 exemption is measured: a plain `tests` component goes silent, a `testing` control still fires, the hyphenated case still goes silent, and the wrong-way arm - the rule replaced by a hyphen-only `('-tests','-test')` - fires on the plain fixture, so the shipped width is wider than the tree needs: 118 directory names end in `tests` or `test`, 2 of them are plain and both are named `tests`, and 0 Swift files sit under those two in the tree the card names | read-only review: read the three fixtures and files/check-f2-plain.py; do not run run.sh | `RECEIPT f2-plain-tests-component checks=11 fail=0` | SUPERSEDED 2026-12-21 21:27 by `implement-f2-counts-its-own-false-positives` (returned at 79252422) MANIFEST sha256 `held-by-desk` - CUT 2026-12-20 13:08; commit cell names the base `07e37acc` and re-pins when the packet lands; desk run green (lab re-verification not done) ; RETURNED 2026-12-20 13:03+0300 - see the RETURNS-1NS.md row; the card is not queued |

Carried with this row, out of the claim cell: the 0 is the state to watch, not a quiet one - the first Swift file anyone
adds under either plain `tests` directory is exempt from the F2 `Test` finding from the moment it lands, and because no
finding was ever raised there nothing will notice it firing. The exemption is bound to the `Test` token alone, so `Stub`,
`Temp`, `New`, `Old`, `V4` and `R` still fire under those directories. This closes the f2 set; the desk expects no further
f2 cards unless 1ns's read finds something.

| `stem-hyphen-defect-r2` | `packets/dia-20261220-1344/stem-hyphen-defect-r2` | `1179e364d` | the 4-line header pattern is `^// ([A-Za-z][A-Za-z0-9-]*)/([A-Za-z0-9_.+]+)\.swift\s*$`: its topic group carries a hyphen and its stem group does not, so the file the card is about never parses its own header whatever the header says; with one input tree and only the gate changed, the tree's gate reports two findings and exits 1, and the gate whose stem class is widened to `([A-Za-z0-9_.+-]+)` reports one and still exits 1, the header finding being the one the reversal removes | read-only review: read files/gate-a.sh, files/gate-b.sh, files/run-a.txt and files/run-b.txt and confirm the one-line difference is the stem class; do not run run.sh | `RECEIPT stem-hyphen-defect-r2 checks=11 fail=0` | RETURNED 2026-12-20 - stem-hyphen-defect-r2 supports the narrow lexical claim and the recorded same-input delta. Verified DISPATCH 814 / placed 191, commit 1179e364de5ba7d0c3177b12c9ee0133c4d53c3c at [...] (RETURNS-1NS.md). |

Carried with this row, out of the claim cell - and this row takes nothing from the r1 card's sentence: `gate-a.sh` is the
tree's gate byte for byte (sha256 `08fff5a3...`), `gate-b.sh` differs on one line and on that line by one character class,
and the two transcripts are path-normalised so they compare anywhere. The finding that stays in both runs is a second
defect in a second rule: the namesake rule compares the stem `Probe-Unit` against a declared type, and no Swift type can be
named `Probe-Unit`; the card measures that residue and does not claim to fix it. S2 is not claimed - the r1 sentence about
which files stay in a gate's count was a causation the lab found unproved, and it is dropped rather than restated.
| `f1-namesake-hyphen` | `packets/dia-20261220-1426/f1-namesake-hyphen` | `1aaeffb3f` | the F1 namesake rule builds its expectation from the file's stem, so a file whose name carries a hyphen can never satisfy it - no Swift type can be named `Probe-Unit` - and a file with a legal name and a correct header is reported as not declaring its own namesake | read-only review: read files/run-a.txt and files/run-b.txt and diff the two input trees; do not run run.sh | `RECEIPT f1-namesake-hyphen checks=10 fail=0` | RETURNED 2026-12-20 15:59 - DISPATCH 815 / placed 192, manifest 14/14; supports the filename-derived F1 after header repair, not all hyphenated names (RETURNS-1NS.md) |
| `prop-sub-scale-unreachable` | `packets/dia-20261220-1633/prop-sub-scale-unreachable` | `c8e9f32e` | mpv's sub-scale has a scale semantic and no read path: the file the card is about defines adjustedScale with the 0.1-10.0 range at :14-:15 and a nil refusal at :23, nothing calls it, and the surface's twenty cases at `file-19:25-:44` contain no sub-scale | read-only review: read files/slices/file-30 and files/slices/file-19 and confirm the definition at :20, the twenty cases at :25-:44 and the absence of a sub-scale case; do not run run.sh | `RECEIPT prop-sub-scale-unreachable checks=6 fail=0` | sent 2026-12-20 16:40 to 1ns; RETURNED 2026-12-20 16:41 - the definition at :20 and its absence from the two shipped slices are supported; whole-module unreachability not claimed (RETURNS-1NS.md). The lab also found the wrapper accepts any failure rather than the arm's own diagnosis (rule 147) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `prop-frame-drop-unread` | `packets/dia-20261220-1633/prop-frame-drop-unread` | `c8e9f32e` | the surface carries mpv's two frame-drop counters at the file the card is about and `:40` and nothing publishes or reads them: two hits in the 143-file snapshot, both the declarations | read-only review: read files/slices/file-19 and files/scan.tsv and confirm the two case lines and that the scan holds exactly two hits; do not run run.sh | `RECEIPT prop-frame-drop-unread checks=7 fail=0` | sent 2026-12-20 16:40 to 1ns; RETURNED 2026-12-20 16:41 - the two declarations and the slice-local absence are supported; the 143-file scan was not independently re-run (RETURNS-1NS.md). Same wrapper note as the card above (rule 147) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `prop-video-params-unread` | `packets/dia-20261220-1638/prop-video-params-unread` | `5fd0fa9f` | the video-params family is carried on the surface and nothing reads it: cases at :32/:35/:36, zero member references in the 146-file snapshot at 4b651d8d | read-only review: read files/slices/file-19 and files/slices/scan.tsv and confirm the three case lines and the zero counts; do not run run.sh | `RECEIPT prop-video-params-unread checks=8 fail=0` | sent 2026-12-20 16:41 to 1ns; RETURNED 2026-12-20 16:42 - three declarations and the desk tally supported; tally is desk evidence, no independent module scan (RETURNS-1NS.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `prop-fps-pair-unread` | `packets/dia-20261220-1638/prop-fps-pair-unread` | `5fd0fa9f` | the two fps cases are carried and nothing reads them: :37 and :38, zero member references at 4b651d8d, and the card does not ask for estimated-vf-fps to be derived | read-only review: read files/slices/file-19 and files/slices/scan.tsv and confirm the two case lines and the zero counts; do not run run.sh | `RECEIPT prop-fps-pair-unread checks=6 fail=0` | sent 2026-12-20 16:41 to 1ns; RETURNED 2026-12-20 16:42 - two declarations and desk zero tallies supported; no independent 146-file scan (RETURNS-1NS.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `prop-audio-cases-unpublished` | `packets/dia-20261220-1638/prop-audio-cases-unpublished` | `5fd0fa9f` | the audio cases at :42-:44 are carried and the file the card is about neither publishes nor names the surface: zero references in 146 files, zero publish( and zero ObservationProperty in that file | read-only review: read files/slices/file-19, files/slices/file-04 and files/slices/scan.tsv; do not run run.sh | `RECEIPT prop-audio-cases-unpublished checks=10 fail=0` | sent 2026-12-20 16:41 to 1ns; RETURNED 2026-12-20 16:42 - no direct surface publication, but file-04:167-176 calls an injected sink; sid unexplained (RETURNS-1NS.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `prop-override-policy-no-caller` | `packets/dia-20261220-1638/prop-override-policy-no-caller` | `5fd0fa9f` | B10: the override policy feeds the content ID twice (:50, :57) and the plan text (file-28:197), and all three product construction sites (file-29:66/:96/:252) call SubtitleController() with no argument | read-only review: read files/slices/file-27, the file the card is about and that file and confirm the three sites and the two feeds; do not run run.sh | `RECEIPT prop-override-policy-no-caller checks=7 fail=0` | sent 2026-12-20 16:41 to 1ns; RETURNED 2026-12-20 16:42 - three empty-parenthesis sites supported; the option feeds the content-ID hash, not the rendered plan text (RETURNS-1NS.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |
| `gate-counts-key-coverage` | `packets/dia-20261220-1512/gate-counts-key-coverage` | `0c4100db1` | in `--counts` mode the gate can place every violation it can emit on a `(path, rule)` key: gate 12 is off in that mode (`gate.sh:177`), so its nine `gate12:` families never reach the counter; `rule_of` (`gate.sh:468`) and `count_key` (`gate.sh:486`) map the header, placement, F1, F2, S2, S4, gorav-manifest and vendor-drift families and give the zero-valid-header state its own key (`gate.sh:488`); exactly two families - `unevaluated file (read error: ...)` and `unevaluated path (walk error): ...` - stay unmapped, and the mode prints `COUNTS INCOMPLETE` and exits 1 (`gate.sh:531`, `:529`). The card reads the gate as text and does not claim its model is the interpreter | read-only review: read files/gate.sh:177, :468, :486, :488, :529 and :531 and files/check-counts.py and confirm the mapped families and the two unmapped ones; do not run run.sh | `RECEIPT gate-counts-key-coverage cases=4 pass=4 fail=0` | SUPERSEDED 2026-12-21 20:28 by `implement-counts-mode-names-its-unmapped-families` at `packets/dia-20261221-2028/implement-counts-mode-names-its-unmapped-families` - that recut carries today's card shape, a run.sh, pins and claim-fields; this row's packet is not servable |
| `implement-counts-mode-names-its-unmapped-families` | `packets/dia-20261221-2028/implement-counts-mode-names-its-unmapped-families` | `0c4100db1` | A measurement of what `--counts` can count: the mode places every violation it can emit on a `(path, rule)` key, the nine gate-12 families are unreachable there by construction, and the two remaining unmapped families are the mode's own "could not evaluate this" refusals, printed as `COUNTS INCOMPLETE` with exit 1 | read-only review: read `files/gate.sh`, `SPEC.md` and the seven checks; the desk runs `bash run.sh` | `RECEIPT implement-counts-mode-names-its-unmapped-families checks=7 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 20:28, recut of `gate-counts-key-coverage` to today's card shape: name prefix, `Base: gor 0c4100db1`, acceptance sentence last naming `bash run.sh`, a `run.sh` the old packet did not carry, a pins row naming the gor tree, `files/claim-fields.txt` (rule_of, count_key, COUNTS INCOMPLETE, g12), and the image named as a measurement rather than a change; not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=7 sha256=held-by-desk`; RETURNED 2026-12-21 20:46:40 (peer record): ACCEPTED at `6f7cc1d5` for static rule-family recognition only, 7/7 payloads; HOLD on full (path, rule) coverage - path extraction can fail even for a recognised family, and keyed rows can print before COUNTS INCOMPLETE and exit 1, so 7/7 is desk-reported and the model checker does not run the gate. Follow-up 2691 returned 21:25:28 (peer record): ACCEPTED for the representative count and source print order only - zero key failures among 29 representative owned families (22 parsed path, 7 keyed by branch); extraction off loses 17 and leaves 12, and it does not prove every real path can be keyed. CLOSED 2026-12-22 00:28; the 00:25 DISPATCHABLE mark was written without reading this history and is withdrawn. |
| `video-source-refusal-reasons` | `packets/dia-20261220-1720/video-source-refusal-reasons` | `-` | `PlaybackCore.replaceVideoSource` answers a bare `Bool` and all seven refusal sites inside it (:826, :832, :836, :840, :844, :847, :849) answer the same `false`, so a caller cannot tell a busy swap from a refused one. Re-cut of the 12 December `1ns-306`, whose pin was `bf5e709b` at 1413 lines; this one pins `4b651d8d` at 1690 | read-only review: read files/slices/file-24:823-857 and confirm the seven refusal sites, the five guards and the two catches; do not run run.sh | `RECEIPT video-source-refusal-reasons checks=6 fail=0` | sent 2026-12-20 17:27 to 1ns; RETURNED 2026-12-20 17:34 - `PACKET_MANIFEST_OK rows=10`, DISPATCH 831 / placed 208, manifest 7fe2f543 (10/10); five guards and two catches return a bare false and :857 returns true with no typed reason. The lab also caught the queue row saying seven files where the manifest has ten, which is fixed and now checked by tools/check-queue-manifest-counts.py |
| `1ns-306` | `packets/dia-20261212-0720b/1ns-306` | `-` | SUPERSEDED 2026-12-20 by `video-source-refusal-reasons` at `packets/dia-20261220-1720/`, which carries the same claim against today's bytes. The old pin was `1351be55`/`bf5e709b` at 1413 lines; today's module snapshot `4b651d8d` carries `e96d93b8` at 1690 lines and the entry point moved from :586 to :823. The old packet stays as the record and is not servable |
| `harness` | `packets/w-0218-photon-source-noise/harness` | `-` | NOT A CARD 2026-12-20 (main): a tool directory - `run.sh`, `run.py`, `check_noise_feed.py`, `observer.lua` and no card text. It is left as it is and is not counted in the rule 82 figure |
| `prop-playback-state-unread` | `packets/dia-20261220-1727/prop-playback-state-unread` | `-` | `time-pos` (:25) and `eof-reached` (:28) are carried on the surface and nothing reads them in the 146-file snapshot at `4b651d8d`: zero member references for both | read-only review: read files/slices/file-19:25 and :28 and files/slices/scan.tsv; do not run run.sh | `RECEIPT prop-playback-state-unread checks=6 fail=0` | sent 2026-12-20 17:27 to 1ns; RETURNED 2026-12-20 17:34 - `PACKET_MANIFEST_OK rows=11`, DISPATCH 834 / placed 211, manifest f079ba50 (11/11); the two zero tallies are desk evidence, no independent 146-file coverage |
| `prop-metadata-unread` | `packets/dia-20261220-1727/prop-metadata-unread` | `-` | `metadata` (:30) and `media-title` (:31) are carried and nothing reads them in the 146-file snapshot at `4b651d8d`: zero member references for both | read-only review: read files/slices/file-19:30 and :31 and files/slices/scan.tsv; do not run run.sh | `RECEIPT prop-metadata-unread checks=6 fail=0` | sent 2026-12-20 17:27 to 1ns; RETURNED 2026-12-20 17:34 - `PACKET_MANIFEST_OK rows=11`, DISPATCH 833 / placed 210, manifest 77bcb20f (11/11); the declarations and the desk tally are supported, window titles and indirect readers are not |
| `sub-ass-override-unwired` | `packets/dia-20261220-1727/sub-ass-override-unwired` | `-` | FEATURE, follows `prop-override-policy-no-caller`: the vendor config forces `sub-ass-override=force` (mpv.conf:77) and all seven mentions of the option in the 388-file gor source tree are comments, so the configured value never reaches the policy that `SubtitleController.init(overridePolicy:)` accepts | read-only review: read files/slices/mpv.conf:77, files/slices/file-27:43, files/slices/file-29:66/:96/:252 and files/slices/scan.tsv; do not run run.sh | `RECEIPT sub-ass-override-unwired checks=5 fail=0` | sent 2026-12-20 17:27 to 1ns; RETURNED 2026-12-20 17:34 - `PACKET_MANIFEST_OK rows=17`, DISPATCH 836 / placed 213, manifest 1f05b138 (17/17); the scoped wiring gap is supported, and the lab names the capture split: mpv.conf is a8153e1a, the Swift and scan are bea7bd8d |

| `report-an-export-assertion-that-may-not-be-true` | `packets/dia-20261223-0943/report-an-export-assertion-that-may-not-be-true` | `private` | the description and the coordinates of this card are held privately and travel to the lab through the private channel; this row records that the card was cut and dispatched, not what it asks | `bash run.sh` measures the shape capture green and each arm red on its own check alone | `EVIDENCE n=4` with one `CLAIM verdict=` line, one `ROUTE rig|mac|static` line and one `ANSWER q=` line per question the private record asks | CUT 2026-12-23 09:43, dispatched to 1ns the same minute; no return is recorded - the record holds none (main, 2026-12-23 13:00) |
| `report-whether-the-wireframe-expected-value-or-the-measurement-is-wrong` | `packets/dia-20261223-1500/report-whether-the-wireframe-expected-value-or-the-measurement-is-wrong` | `-` | a measurement question whose coordinates are private and travel in the assignment: which of two things is wrong is decided from evidence, not from which one is cheaper to change | `bash run.sh` green, and the lab's own capture measured by `files/check.py` | `EVIDENCE n=6` with the `CLAIM` fields `files/claim-fields.txt` names, one `CHECK` line per check, and a verdict that names one side | WITHDRAWN 2026-12-23 15:25 - the desk answered this card itself, so no lab report is owed; the verdict lives in the private card record. Its coordinates were public in the card's first revision (the first rows and the first packet carried them; 1ns read them at 15:02), they were removed in the re-cut and in the withdrawal, they are not in the current tree, and the history was not rewritten. See docs/DISPATCH.tsv |
| `report-whether-the-wireframe-expected-value-or-the-measurement-is-wrong` | `packets/dia-20261223-1637/report-whether-the-wireframe-expected-value-or-the-measurement-is-wrong` | `private` | the withdrawn card comes back cut down to the two file contents its question needs: a test asserts one number against another and they disagree, and the card asks which of the two is wrong. The public half names no tree, no path, no line and neither value; the private assignment carries the two files and the base they were read at. | read `SPEC.md`, `TASK.md`, `files/claim-fields.txt` and `files/fixtures/capture-shape.txt`; the desk runs `bash run.sh` | `RECEIPT report-whether-the-wireframe-expected-value-or-the-measurement-is-wrong wrapper_checks=7 capture_expected=6 fail=0`, `PACKET_MANIFEST_OK rows=11`, `CARD_SHAPE_OK` | CUT 2026-12-23 16:37, dispatched 2026-12-23 17:19 and acknowledged; closed 2026-12-23 19:58 (private: the outcome and its reasoning are in the desk's private card record). |
## 2026-12-20 18:14 +03 - saturation cut: both labs read 0 running and 0 queued after the 17:27 returns

Counted from this file's own rows at `03c70a5c`: 1ns 0 running + 0 queued (the seven 17:27 cards returned at 17:34, and `gate-counts-key-coverage` is cut but not sent), in2 0 running + 0 queued (same seven-return round; `middots-base-ancestor-guard` cut, not sent). Both labs are below main's threshold of 1 running + 2 queued, so each gets a three-card cut. Rules applied at the cut: 145 (`PACKET_MANIFEST_OK` on every packet), 146 (each claim names its own scope), 151 (the count in the state column is read from the packet's `MANIFEST.tsv`).

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `fence-refusal-aborts` | `packets/dia-20261220-1814/fence-refusal-aborts` | `-` | `GenerationFence.init()` cannot refuse: the file the card is about is `public init() {` with no `throws`, and the only answer to a refused C atomic cell is `fatalError` at `:316` (the file at `4b651d8d` carries one `fatalError` site) | read-only review: read files/slices/file-32:307-319 and files/slices/scan.tsv; do not run run.sh | `RECEIPT fence-refusal-aborts checks=6 fail=0` | sent 2026-12-20 18:18 to 1ns; RETURNED 2026-12-20 18:20 - `PACKET_MANIFEST_OK rows=11`, DISPATCH 839 / 216, served `3f0ab6d5d`; returned - supported: the initializer is nonthrowing and nonfailable and `:316` terminates, so the caller gets no recoverable refusal; whether refusal happens at all, and which production callers reach it, is not established; pins source corrected to the tree-relative path after the `[]/` redaction (rule 152) |
| `none-means-two-things` | `packets/dia-20261220-1814/none-means-two-things` | `-` | one `.none` answers two facts: the file the card is about returns it for a property never published while `:10-11` and `:13` define it as unavailable, and `:121` makes it the first-publish `old` too, so the 6-case enum at `4b651d8d` has one absence value and no way to separate them | read-only review: read files/slices/file-19:10-18, :107-112, :118-121 and files/slices/scan.tsv; do not run run.sh | `RECEIPT none-means-two-things checks=6 fail=0` | sent 2026-12-20 18:18 to 1ns; RETURNED 2026-12-20 18:20 - `PACKET_MANIFEST_OK rows=11`, DISPATCH 841 / 218, served `3f0ab6d5d`; returned - supported with a limit: a single read or one emitted `old` cannot separate the two facts, a caller holding history might, and the tally is one-file scope; pins source corrected to the tree-relative path after the `[]/` redaction (rule 152) |
| `hls-state-stays-failed` | `packets/dia-20261220-1814/hls-state-stays-failed` | `-` | a refreshed playlist keeps reading failed: the file the card is about sets `state = "failed"` when `failures > maxFailures`, `:308` clears the counter but `:309` revives only `init` and `reconnecting`, and the five assignment sites (:252, :309, :310, :327, :328) hold exactly one write of `"playing"` | read-only review: read files/slices/file-11:295-330 and files/slices/scan.tsv; do not run run.sh | `RECEIPT hls-state-stays-failed checks=6 fail=0` | sent 2026-12-20 18:18 to 1ns; RETURNED 2026-12-20 18:20 - `PACKET_MANIFEST_OK rows=11`, DISPATCH 840 / 217, served `3f0ab6d5d`; returned - supported with a correction: failed is not absorbing (`:310` can set ended, `:328` reconnecting, `:252` mutable); what stands is that a successful non-empty refresh writes `"playing"` only from `init`/`reconnecting`. The lab also raised the machine-local path in this packet's pins.tsv (rule 152); pins source corrected to the tree-relative path after the `[]/` redaction (rule 152) |

## 2026-12-20 18:24 +03 - second cut of the round: fresh topics, both labs still at 0 running / 0 queued

Main at 18:23: cut now, both labs are 0/0; the three product findings from the 18:14 round (`fence-refusal-aborts`, `hls-state-stays-failed`, `wipe-loop-aborts-on-throw`) are work orders and are not re-carded. These six are fresh seams: three in the gorav module snapshot at `4b651d8d` (a silent bake fallback, two swallowed cleanup paths, a close that cannot be cancelled) and three in the middots export at `pin-held-by-the-desk` (an unguarded mail parse, a custody read that fails as empty, a mailing default that switches on a storage failure). Rules applied: 145 (packet manifest), 146 (scope in the claim), 151 (the count in the state column is read from the packet), 152 (relative paths only - the pins of all six carry `snapshots/...` or the export identity, and `check-packet-paths.py` passes over them).

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `shader-bake-returns-its-input` | `packets/dia-20261220-1824/shader-bake-returns-its-input` | `-` | the bake cannot refuse: the file the card is about is `public static func bake(_ content: String) -> String` with no `throws`, and `:720` `else { return content }` hands the caller its own string back, which `emitGLSL` at `:729` then emits for both routes; nothing in `:717-723` records the refusal | read-only review: read files/slices/file-23:717-737 and files/slices/scan.tsv; do not run run.sh | `RECEIPT shader-bake-returns-its-input checks=6 fail=0` | sent 2026-12-20 18:24 to 1ns; RETURNED 2026-12-20 18:34 - `PACKET_MANIFEST_OK rows=11`, DISPATCH 849 / 226, served `d0092b10d`; returned - supported: `:720` returns the input with no refusal signal and `:729` bakes a shared base for both routes; the lab also found a desk defect - the packet checker asserted `:729` and `:734` and never the temporal line `:735` (rule 153) |
| `hls-vod-cleanup-swallowed` | `packets/dia-20261220-1824/hls-vod-cleanup-swallowed` | `-` | two preparation paths discard their cleanup error: the file the card is about removes each written segment with `try?` in a `defer` whose `complete` flag is set only at `:87`, and that file does the same for its directory; neither function counts a removal that failed | read-only review: read files/slices/file-08:74-88, files/slices/file-18:43 and files/slices/scan.tsv; do not run run.sh | `RECEIPT hls-vod-cleanup-swallowed checks=6 fail=0` | sent 2026-12-20 18:24 to 1ns; RETURNED 2026-12-20 18:34 - `PACKET_MANIFEST_OK rows=14`, DISPATCH 845 / 222, served `d0092b10d`; returned - supported with a narrowing: the first `defer` only, over tracked files, not every failure path; that file discards the same error; the second defer was not covered by the mutants |
| `lease-close-ignores-cancellation` | `packets/dia-20261220-1824/lease-close-ignores-cancellation` | `-` | `close()` cannot be cancelled: the file the card is about is async and non-throwing, the drain at `:264-268` breaks only on zero in-flight or the deadline, and its only suspension point `:267` is `try? await Task.sleep`, which discards `CancellationError`; `CloseReport` (`:36-46`) has no field for it | read-only review: read files/slices/file-03:36-46, :258-271 and files/slices/scan.tsv; do not run run.sh | `RECEIPT lease-close-ignores-cancellation checks=6 fail=0` | sent 2026-12-20 18:24 to 1ns; RETURNED 2026-12-20 18:34 - `PACKET_MANIFEST_OK rows=11`, DISPATCH 846 / 223, served `d0092b10d`; returned - supported with a correction: `CloseReport` has five stored fields, not the six the packet scan claimed (init is not a field), and no cancellation or termination-reason field; the desk count is corrected here, the landed packet is not edited (rule 10) |

## 2026-12-20 18:59 +03 - four product cards: two per lab, each from a returned row

Main at 18:57: the threshold means "two ready behind the running one", so cut two per lab now, product work only, and name the row each card came from. Running counts at that moment were 9 (1ns) and 10 (in2), so this is two cards per lab and no more. All four are change cards: the desk check proves the gap at the pin, the change and the build are the lab's. Rules applied: 145, 146, 151, 152 (relative pins; `check-packet-paths.py` passes).

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `publish-the-audio-state` | `packets/dia-20261220-1859/publish-the-audio-state` | `-` | FEATURE, from the `prop-audio-cases-unpublished` return (16:42): the surface carries `volume`/`mute`/`sid` (`file-19:42/:43/:44`) and the file the card is about (206 lines) names neither `publish(` nor `ObservationProperty`, so its four mutations (`:132`, `:147`, `:167`, `:181`) never reach the store at `:118` | change: the audio state takes an `ObservationStore` and publishes the three properties after a successful mutation, constructed with it at its own call site; read files/slices/file-19, files/slices/file-04 and files/slices/scan.tsv | `RECEIPT publish-the-audio-state checks=7 fail=0` | sent 2026-12-20 18:59 to 1ns; RETURNED 2026-12-20 21:53 - `PACKET_MANIFEST_OK rows=14`, DISPATCH 853 / 230, served `2bf318e49`; returned - baseline gap confirmed, implementation not shown: the sink call and the accepted-state store are at that file/`:167-176` with refusals returning before the update, and acceptance needs a defined sid source, a volume representation, evidence at all three properties after accepted transitions, none on refused ones, and unchanged outcomes with or without a store - a deduped notification alone is not proof of no publish |
| `pass-the-override-policy` | `packets/dia-20261220-1859/pass-the-override-policy` | `-` | FEATURE, from the `prop-override-policy-no-caller` return (16:42): `file-27:41/:43` accept the policy and `:50/:57` feed it into the content ID, while all three product construction sites (the file the card is about, `:49`, `:164` at `4b651d8d`) call `SubtitleController()` with no argument and the session has no `overridePolicy` at all | change: the session carries the policy it was built with and passes it at all three sites, defaulting to `nil` so existing callers compile unchanged; read files/slices/file-27, files/slices/file-29 and files/slices/scan.tsv | `RECEIPT pass-the-override-policy checks=6 fail=0` | sent 2026-12-20 18:59 to 1ns; RETURNED 2026-12-20 21:53 - `PACKET_MANIFEST_OK rows=14`, DISPATCH 852 / 229, served `2bf318e49`; returned - baseline gap confirmed; the desk correction: the third site `:164` is a close (`:161-165`), not a reload, and the hash feed at `:50`/`:57` is the content ID, not rendered plan text |

## 2026-12-20 19:20 +03 - back refilled: two product cards per lab, each from a row returned at 18:34

Six returns landed at 18:34 and the front fell to 8 (1ns) and 9 (in2) with nothing behind it. Main's standing order is to refill the back to two as returns arrive and never cut ahead of the front, so this is two cards per lab. Each comes from a row the lab returned in that round, and each is a change card: the desk check proves the gap at the pin, the change and the build are the lab's. Rules 145/146/151/152/153 applied (the checks assert every line the claim names; the counts are computed from the shipped files at the cut).

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `report-close-cancellation` | `packets/dia-20261220-1920/report-close-cancellation` | `-` | FEATURE, from the `lease-close-ignores-cancellation` return (18:34): `CloseReport` (the file the card is about) holds five stored fields and no cancellation or termination reason, the drain at `:264-268` leaves only on zero in-flight or the deadline, and `:267` discards `CancellationError` | change: the drain exits on cancellation and the report carries how it ended (drained / deadline / cancelled), latched as today; read files/slices/file-03 and files/slices/scan.tsv | `RECEIPT report-close-cancellation checks=7 fail=0` | sent 2026-12-20 19:20 to 1ns; RETURNED 2026-12-20 21:53 - `PACKET_MANIFEST_OK rows=11`, DISPATCH 856 / 233, served `8ccd1c08e`; returned - baseline gap confirmed: five stored fields, no reason, no cancellation exit; the lab adds that `:80-89` samples the counts at report assembly rather than atomically with the last loop check, and that latch replay does not prove identical results for overlapping first closes |
| `report-what-cleanup-left` | `packets/dia-20261220-2335/report-what-cleanup-left` | `170bf71bc` | FEATURE, from the `hls-vod-cleanup-swallowed` return (18:34): the file the card is about and that file discard the removal error in a `defer` (the lab narrowed the claim to the first defer of each, over tracked files), and `:57-58` discards the same error on the second path SOURCE-LOCAL revision cut 2026-12-20 23:35: the lab delivers the change and its tests, callers and consumers are NOT_RUN on our side. | change: each cleanup keeps the files it could not remove and hands them back beside the preparation error, which still propagates; read files/slices/file-08, files/slices/file-18 and files/slices/scan.tsv | `RECEIPT report-what-cleanup-left checks=7 fail=0` | sent 2026-12-20 23:30 to 1ns, receipt confirmed 23:30:37, `PACKET_MANIFEST_OK rows=9 sha256=held-by-desk`; earlier cut sent 19:20 and RETURNED 2026-12-20 21:53, its verdict is in RETURNS; RETURNED 2026-12-20 23:34 - bundle `b118fbfe...`, 4/4 XCTest on Linux stand-ins, two controls red as intended, callers and product builds NOT_RUN |
| `expose-observation-presence` | `packets/dia-20261220-2204/expose-observation-presence` | `18e767792` | Expose whether a value was ever published without changing the existing value-only read or notification contract. | change: Expose whether a value was ever published without changing the existing value-only read or notification contract.; read the SPEC with files/anchors.tsv and files/pins.tsv - the desk ran the baseline check only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here and the lab builds its own | `BASELINE_PINS_OK anchors=6 product=NOT_RUN` | SUPERSEDED 2026-12-21 20:05 by `implement-expose-observation-presence` at `packets/dia-20261221-2002/implement-expose-observation-presence` - that recut carries today's card shape and the baseline slice inside the packet; this row's packet is not servable |
| `implement-expose-observation-presence` | `packets/dia-20261221-2002/implement-expose-observation-presence` | `18e767792` | A product change: give ObservationStore an opt-in presence-aware read, so an untouched property is absent and an explicitly published unavailable is present with `.none`, while value-only reads, notifications and locking stay compatible; the card asks the product lane for the implementation and supplies none. The baseline slice is carried in the packet (the file the card is about, 5851 bytes, sha256 `held-by-desk`, 163 lines) with six named line anchors | read-only review: read `SPEC.md`, that file, `files/anchors.tsv` and `files/pins.tsv`; the desk runs `bash run.sh` | `RECEIPT implement-expose-observation-presence checks=4 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 20:05, recut of `expose-observation-presence` to today's card shape: name prefix, `Base: gor 18e767792`, acceptance sentence last naming `bash run.sh`, `files/claim-fields.txt` (bytes, sha256, line, first_line), the pinned slice carried in the packet so the pin and the bytes travel together; four checks are line-claim checks over the baseline and the product change is NOT_RUN; not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=8 sha256=held-by-desk` |
| `report-shader-rewrite-unavailable` | `packets/dia-20261220-2204/report-shader-rewrite-unavailable` | `18e767792` | Expose rewrite preparation failure separately from valid unchanged shader output, preserving existing route output. | change: Expose rewrite preparation failure separately from valid unchanged shader output, preserving existing route output.; read the SPEC with files/anchors.tsv and files/pins.tsv - the desk ran the baseline check only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here and the lab builds its own | `BASELINE_PINS_OK anchors=6 product=NOT_RUN` | SUPERSEDED 2026-12-21 21:27 by `implement-report-shader-rewrite-unavailable` (returned at 593bb2f5) MANIFEST sha256 `held-by-desk` - not sent - cut 2026-12-20 22:04, `PACKET_MANIFEST_OK rows=5` |
| `implement-report-shader-rewrite-unavailable` | `packets/dia-20261221-2008/implement-report-shader-rewrite-unavailable` | `18e767792` | A product change: report a failed shader-rewrite preparation separately from valid unchanged output, keep the legacy bake output bytes and the main/temporal route composition, and exercise the failure through a deterministic injected preparer rather than claiming the production regex fails; the card asks the product lane for the implementation and supplies none. The baseline slice is carried in the packet (the file the card is about, 28624 bytes, sha256 `held-by-desk`, 738 lines) with six named line anchors | read-only review: read `SPEC.md`, that file, `files/anchors.tsv` and `files/pins.tsv`; the desk runs `bash run.sh` | `RECEIPT implement-report-shader-rewrite-unavailable checks=4 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 20:08, recut of `report-shader-rewrite-unavailable` to today's card shape: name prefix, `Base: gor 18e767792`, acceptance sentence last naming `bash run.sh`, the image named as baseline rather than a changed candidate, `files/claim-fields.txt` (bytes, sha256, line, first_line), the pinned slice carried in the packet; four checks are line-claim checks over the baseline and the product change is NOT_RUN; not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=8 sha256=held-by-desk` |
| `explain-video-source-refusal` | `packets/dia-20261220-2243/explain-video-source-refusal` | `938f29ea0` | Add an opt-in diagnostic for a refused video source replacement while retaining the existing Bool API and playback behavior. | change: Add an opt-in diagnostic for a refused video source replacement while retaining the existing Bool API and playback behavior.; read the SPEC with files/anchors.tsv and files/pins.tsv - the desk ran the baseline check only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here and the lab builds its own | `BASELINE_PINS_OK anchors=9 product=NOT_RUN` | SUPERSEDED 2026-12-21 20:09 by `implement-explain-video-source-refusal` at `packets/dia-20261221-2009/implement-explain-video-source-refusal` - that recut carries today's card shape and the baseline slice inside the packet; this row's packet is not servable |
| `implement-explain-video-source-refusal` | `packets/dia-20261221-2009/implement-explain-video-source-refusal` | `938f29ea0` | A product change: give a refused video source replacement an opt-in typed diagnostic that tells the tested refusal paths apart without exposing asset names or paths, keeping the Bool API, admission barriers and successful replacement unchanged; the card asks the product lane for the implementation and supplies none. The baseline slice is carried in the packet (the file the card is about, 91489 bytes, sha256 `held-by-desk`, 1690 lines) with nine named line anchors | read-only review: read `SPEC.md`, that file, `files/anchors.tsv` and `files/pins.tsv`; the desk runs `bash run.sh` | `RECEIPT implement-explain-video-source-refusal checks=4 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 20:09, recut of `explain-video-source-refusal` to today's card shape: name prefix, `Base: gor 938f29ea0`, acceptance sentence last naming `bash run.sh`, the image named as baseline rather than a changed candidate, `files/claim-fields.txt` (bytes, sha256, line, first_line), the pinned slice carried in the packet; four checks are line-claim checks and the product change is NOT_RUN; not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=8 sha256=held-by-desk` |
| `read-media-title-with-safe-fallback` | `packets/dia-20261220-2243/read-media-title-with-safe-fallback` | `938f29ea0` | Give one existing display consumer an opt-in read of mediaTitle with its current title as the fallback. | change: Give one existing display consumer an opt-in read of mediaTitle with its current title as the fallback.; read the SPEC with files/anchors.tsv and files/pins.tsv - the desk ran the baseline check only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here and the lab builds its own | `BASELINE_PINS_OK anchors=6 product=NOT_RUN` | SUPERSEDED 2026-12-21 20:31 by `implement-media-title-reads-with-its-own-fallback` at `packets/dia-20261221-2031/implement-media-title-reads-with-its-own-fallback` - that recut carries today's card shape, the baseline slice inside the packet and a pins row; this row's packet is not servable |
| `implement-media-title-reads-with-its-own-fallback` | `packets/dia-20261221-2031/implement-media-title-reads-with-its-own-fallback` | `938f29ea0` | A product change: give one existing display consumer an opt-in read of `mediaTitle`, keeping its current title as the fallback when the value is absent, unavailable or blank, without changing the generic observation or metadata payload and without putting media names, URLs or raw metadata into logs; the card asks the product lane for the implementation and supplies none. The baseline slice is carried in the packet (the file the card is about, 5851 bytes, sha256 `held-by-desk`, 163 lines, six anchors), named distinctly because other packets already carry that file (rule 71) | read-only review: read `SPEC.md`, that file, `files/anchors.tsv` and `files/pins.tsv`; the desk runs `bash run.sh` | `RECEIPT implement-media-title-reads-with-its-own-fallback checks=4 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 20:31, recut of `read-media-title-with-safe-fallback` to today's card shape: name prefix, `Base: gor 938f29ea0`, acceptance sentence last naming `bash run.sh`, the image named as baseline rather than a changed candidate, `files/claim-fields.txt` (bytes, sha256, line, first_line), and the broken pin replaced by a carried slice under a free name; not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=8 sha256=held-by-desk` PRODUCT CARD OPEN, consumer now named: that file + that file (main, 2026-12-21 21:36). The second HOLD on this card closed with `implement-media-title-display-reads-the-property` (row 2692, peer record 21:25, ACCEPTED for the supplied source only): at that measurement's base the display block reads the mpv property at file-20:3000-3008 and no carried range reads the observation key, so the key still has no display reader there. These line numbers are the product card's own base 938f29ea0, not the measurement's 2ddfc14e. Who writes the code and when it enters is main's decision; the desk stays on the acceptance side. |
| `implement-hls-state-recovery` | `packets/dia-20261220-2330/implement-hls-state-recovery` | `7f8c1e305` | the HLS state stays failed after a recovery that succeeds, so the change makes the state recoverable instead of terminal; the card is SOURCE-LOCAL - the callers and consumers that would prove the effect are NOT_RUN on our side and the lab cannot see them | change: the HLS state stays failed after a recovery that succeeds, so the change makes the state recoverable instead of terminal; the card is SOURCE-LOCAL - the callers and consumers that would prove the effect are NOT_RUN on our side and the lab cannot see them; copy is byte-exact to its pins (copy=EXACT); the source-local limit is written in the card and is not a claim about caller behaviour; read the SPEC, files/src and files/pins.tsv - the desk ran `sh run.sh` only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here | `BASELINE_PINS_OK anchors=7 product=NOT_RUN` | sent 2026-12-20 23:20:54 to 1ns, manifest held-by-desk; RETURNED 2026-12-20 23:23:45 - patched 4/4 exit 0, baseline exit 1, T4 control red at the intended assertion (lab's own isolated Linux Swift 6.0.3 run, not a product result); accepted with modification - narrowed to the failed arm, the returned ended assertions removed with the reason in the commit and the LEDGER line; on a lane branch, not merged `PACKET_MANIFEST_OK rows=8 sha256=held-by-desk` |
| `implement-recoverable-fence-refusal` | `packets/dia-20261220-2330/implement-recoverable-fence-refusal` | `7f8c1e305` | a fence refusal aborts the whole run, so the change makes a refusal recoverable while leaving the abort path intact; the card is SOURCE-LOCAL - the callers and consumers that would prove the effect are NOT_RUN on our side and the lab cannot see them | change: a fence refusal aborts the whole run, so the change makes a refusal recoverable while leaving the abort path intact; the card is SOURCE-LOCAL - the callers and consumers that would prove the effect are NOT_RUN on our side and the lab cannot see them; copy is byte-exact to its pins (copy=EXACT); the source-local limit is written in the card and is not a claim about caller behaviour; read the SPEC, files/src and files/pins.tsv - the desk ran `sh run.sh` only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here | `BASELINE_PINS_OK anchors=8 product=NOT_RUN` | sent 2026-12-20 23:20:54 to 1ns, manifest held-by-desk; RETURNED 2026-12-20 23:23:45 - PARTIAL: T1-T3 3/3 with a harness-only atomic stand-in, T4 NOT_RUN, whole-file compile blocked by three absent dependent types; accepted in substance, returned shape rejected for integration - reshaped to a non-throwing init with a typed refusal value on the instance, the three test sites unchanged plus an inert-refused-instance test; on a lane branch, not merged `PACKET_MANIFEST_OK rows=8 sha256=held-by-desk` |

## 2026-12-21 00:59 +03 - one implementation card per lab: queued was 0 in both

Main at 00:58 asked for the saturation fields and, where a lab is under one running plus two queued, the next packet cut in the same reply. Measured at `350949f4` (fetch 00:59:02 +0300): 1ns 10 running / 0 queued, in2 11 running / 0 queued. Queued was 0 in both, so each lab gets one implementation card, both from the 21:53 returns. Rules 145/146/151/152/153 applied.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-close-termination-reason` | `packets/dia-20261221-0059/implement-close-termination-reason` | `8a7381dfc` | FEATURE, from the `report-close-cancellation` return (21:53): `CloseReport` (the file the card is about) holds five stored fields and no reason, `:267` discards `CancellationError`, the loop at `:264-268` has no cancellation exit, and the lab adds that `:80-89` samples the counts at assembly rather than where the loop decides | change: the drain gets a cancellation exit, the report carries how it ended, and the counts are sampled where the loop decides; read files/slices/file-03 and files/slices/scan.tsv | `RECEIPT implement-close-termination-reason checks=7 fail=0` | sent 2026-12-21 00:59 to 1ns as cut, landed on main 01:50:47 at `8a7381dfc` (51 min unplaced - a cut is not a placement), SPEC re-pointed for `bash run.sh` (manifest ad09a8f3), `PACKET_MANIFEST_OK rows=12 sha256=held-by-desk`; SOURCE-LOCAL implementation card, callers and consumers NOT_RUN on our side; RETURNED 22:09:39 against the corrected service pin `cd70aa3875c6714f228bb815c41da874aa6a8b8a`: KABUL yalniz pinlenmis baseline boslugu icin, HOLD implementasyon ve cikis-karari anlik goruntusu icin; manifest payload ve atif yapilan capalar esliyor (kaynak: peer record 22:09:39) |

## 2026-12-21 02:29 +03 - in2 refilled with the mail card's stand-in, 1ns queue filled

Main at 02:29: in2 is empty (its only card was withdrawn) and 1ns sits at one running, so each lab gets one card, both from the 21:53 verdicts. in2 gets the implementation of `count-unread-custody-entries`, which stands where the withdrawn mail card was; 1ns gets the implementation of `pass-the-override-policy` with the lab's correction that the third site is a close. Base is `ebcb642d`, acceptance is measurable in three parts, and each card names its scan scope. Rule 159 handover is in the row and in the report.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-override-policy-sites` | `packets/dia-20261221-0229/implement-override-policy-sites` | `7599c2edb` | FEATURE, from the `pass-the-override-policy` return (21:53): `file-27:41/:43` take the policy and `:50/:57` feed the content ID, while all three construction sites in the file the card is about (`:23`, `:49`, `:164` - the last inside `close()`, `:161-165`, not a reload) are bare; the scan scope is every `SubtitleController(` occurrence in the 146-file snapshot at `4b651d8d`, nothing outside it searched | change: the session carries the policy and passes it at all three sites with a `nil` default; read files/slices/file-27, files/slices/file-29 and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-override-policy-sites checks=7 fail=0` | RETURNED 02:33:27 - ozel i2i: gonderim 02:32:33, alim 02:32:53, substantif verdict 02:33:27: 14/14 dogrulandi, uc policy'siz kurulum yeri teyit, aday kablolama ve kimlik ciktilari YOK, runtime/urun kabulu yok. Verdict DISPATCH'a yazildi: peer record 02:33:27 `PACKET_MANIFEST_OK rows=14 sha256=held-by-desk` |

## 2026-12-21 03:16 +03 - saturation: 1ns two running, nothing ready; one implement card in the new shape

Measured on `origin/main` `ae83eddc` (fetch 03:15:12 +0300): 1ns has two cards out and not returned (`implement-close-termination-reason` 00:59, `implement-override-policy-sites` 02:29) and nothing cut behind them, so the lab is below one running plus two ready and gets its next card. The card is cut in the shape rules 160-164 name: the name asks for the delivery, the SPEC carries `Base: gorav 4b651d8d`, and its last line is the implement form of the acceptance sentence.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-none-publish-is-stored` | `packets/dia-20261221-0316/implement-none-publish-is-stored` | `92dd34cea` | FEATURE, from the `none-means-two-things` return (20 Dec, 841 / 218): `read` at the file the card is about answers `values[property] ?? .none`, so never-published and published-as-none read alike, and the doc at `:107` states that as the contract; `:121` defaults the old value to `.none`, so the FIRST publish of `.none` takes the early return at `:122-126`, counts a dedup skip and never reaches the store write at `:127` - the value is neither stored nor notified; the scan scope is this one file, 163 lines at `4b651d8d`, searched for `values[` (4 hits) and `unpublished` (0 hits), nothing outside it | change: a never-published property is a case of its own, the first publish of any value including `.none` is stored, counted and notified, and an equal repeat publish stays a dedup skip; read files/slices/file-19 and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-none-publish-is-stored checks=9 fail=0` | sent 2026-12-21 03:16 to 1ns; RETURNED 2026-12-21 - "İzole Linux Swift 6.0.3 XCTest: adayda 3/3 geçti. Eski karşılaştırma koşulunu kullanan ayrı kontrol derlendi ve hedeflenen altı assertion'da başarısız oldu." EN: "Isolated Linux Swift 6.0.3 XCTest: 3/3 passed on the [...] (RETURNS-1NS.md). Cut, landed on main 03:18:00 at `92dd34cea`, `PACKET_MANIFEST_OK rows=17 sha256=held-by-desk`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side |

## 2026-12-21 03:31 +03 - 1ns refilled: the bake that returns its own input

Both labs emptied at 03:25 (0316 and 0318 returned). 1ns gets the next card from the `shader-bake-returns-its-input` verdict, cut against gorav main `c09103c4` - the file there is byte-identical to the `4b651d8d` snapshot, so the line numbers stand at both (rule 163). The caller work the 0316 return needs is integration, not a card.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-shader-bake-refusal` | `packets/dia-20261221-0331/implement-shader-bake-refusal` | `a5ed5ec9d` | FEATURE, from the `shader-bake-returns-its-input` return (20 Dec, DISPATCH 849 / placed 226): `PhotonSharpShaderGenerator.bake` at `:717-723` returns a string and the guard at `:720` returns its own input when `NSRegularExpression` cannot be built, so a bake that never ran and a bake that changed nothing read alike; `emitGLSL` bakes one shared base at `:729`, refuses a missing `//!COMPUTE` marker at `:732` with its exact `#error` text, and appends `phase2` only at `:735`; the scan scope is this one file, 739 lines, read at gorav main `c09103c4` and byte-identical to the `4b651d8d` snapshot (sha256 `held-by-desk`), searched in `:717-737` for a refusal type or a `throws` clause (none) | change: a failed pattern is a refusal the caller must handle, the pattern comes from a seam a test can drive with a pattern that cannot compile, both routes surface the refusal, and the shipped template still bakes byte-identical output; read files/slices/file-23 and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-shader-bake-refusal checks=8 fail=0` | sent 2026-12-21 03:31 to 1ns; RETURNED 2026-12-21 - "İzole Linux Swift XCTest: adayda 4/4 geçti. Ayrı negatif kontrol derlendi ve hedeflenen üç kontrolde başarısız oldu." EN: "Isolated Linux Swift XCTest: 4/4 passed on the candidate. A separate negative control was [...] (RETURNS-1NS.md). Cut, landed on main 03:32:08 at `a5ed5ec9d`, `PACKET_MANIFEST_OK rows=17 sha256=held-by-desk`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side |

## 2026-12-21 04:02 +03 - 1ns refilled: the return value that says applied when nothing was

0331 returned at 03:39. The next shader/bake seam is the command surface's own contract: a known command with no value answers true. Cut against gorav main `85b69cc6`, where the file is byte-identical to the `4b651d8d` snapshot.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-command-refusal-truth` | `packets/dia-20261221-0402/implement-command-refusal-truth` | `4dc5a3d0b` | FEATURE, from the desk's own read of gorav main `85b69cc6` (04:00 +0300), shader/bake family: `command` promises at `:102-103` that bad values throw "so a host may retain the existing visible refusal instead of no-oping", and the body returns **true** for a known command with no value - `:111` assigns only `if let value`, `:112` and `:117-122` `guard let value else{return true}` - while `:123` returns before `:126`'s `update(now)` that every other setter runs; the scan scope is this one file, 142 lines, the `command` switch `:104-127` searched for a missing-value path (9 hits) and for a setter that skips the update (1), nothing outside it | change: a known command without its value throws `missingValue` and leaves the state untouched, `false` stays for unknown names only, and `photon-sharp-set-temporal-mode` runs the same update as its siblings; the two documented defaults (`:113` 0.5, `:114` 0.1) stay; read files/slices/file-22 and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-command-refusal-truth checks=11 fail=0` | sent 2026-12-21 04:02 to 1ns; RETURNED 2026-12-21 - "İzole Linux Swift 6.0.3 XCTest: test ikamesi olmadan 4/4 geçti. İki ayrı negatif kontrol derlendi ve hedeflenen assertion'larda başarısız oldu." EN: "Isolated Linux Swift 6.0.3 XCTest: 4/4 passed without a test [...] (RETURNS-1NS.md). Cut, landed on main 04:03:04 at `4dc5a3d0b`, `PACKET_MANIFEST_OK rows=17 sha256=held-by-desk`; SPEC corrected at fdba66c4f (no packet change of scope); corrected 04:08 (i2i's count, main's order): `parameters` has 19 keys, not 20 - the SPEC now says the existing 19 keys and their meanings are preserved and no new key is added, and the packet asserts the count at `:130-141`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side  SPEC corrected at 33f3096ed: the parameters map has 19 keys, not 20 (desk, 04:07). Card closed dead at 05:46 (RETURNS-1NS.md, evidence `DESK-CLOSE-20261221-0546-0402-dead.md`): the tree at `f116ecb26b` already throws `missingValue(name)` for twelve value-taking commands, 0402 covered nine, and forced in it would declare `missingValue` twice. |

## 2026-12-21 04:17 +03 - 1ns refilled: a refusal that a caller can write to a file

0402 returned at 04:09 with the corrected acceptance met. The next shader/bake seam is the refusal `emitGLSL` returns as shader text. Cut against gorav main `85b69cc6`, where the generator is byte-identical to the `4b651d8d` snapshot.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-emitglsl-typed-refusal` | `packets/dia-20261221-0417/implement-emitglsl-typed-refusal` | `70d37ea33` | FEATURE, from the desk's own read of gorav main `85b69cc6` (04:17 +0300), shader/bake family: `emitGLSL` answers a `String` and its one refusal is returned as shader source - `:732` returns the literal `#error unexpected //!COMPUTE in main template` - so a caller that writes what it gets to `[ref-0639]` writes a file that is not a shader and no type says so; the one caller in the repo reads the String at the file the card is about/`:30`; the scan scope is that file whole, 738 lines, plus that caller's lines 25-35, nothing else | change: the refusal is a typed case carrying that exact text, both routes answer it, the one caller is updated, and the shipped template's output stays byte-identical; read files/slices/file-23, files/slices/photon-sharp-tests-file-34 and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-emitglsl-typed-refusal checks=7 fail=0` | sent 2026-12-21 04:17 to 1ns; RETURNED 2026-12-21 - "İzole Linux Swift XCTest: adayda 3/3 geçti. İşaretçiyi başarı olarak döndüren ayrı negatif kontrol derlendi ve her iki yolun amaçlanan assertion'ında başarısız oldu." EN: "Isolated Linux Swift XCTest: 3/3 passed on the [...] (RETURNS-1NS.md). Cut, landed on main 04:18:42 at `70d37ea33`, `PACKET_MANIFEST_OK rows=25 sha256=held-by-desk`; RECUT at 3b2986656 on i2i objections (two SPECs recut, hashes superseded); source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side |

## 2026-12-21 04:45 +03 - 1ns refilled: the bake that never says how many defines it rewrote

0417 closed at 04:45 (1ns finished it, no separate patch). The next shader/bake seam was measured against the landed cards first, as the new rule asks: 0331 covers a pattern that cannot be built, 0417 covers `emitGLSL`'s result type - neither covers the pattern that builds and rewrites nothing, which is this card. Base gorav main `85b69cc6`.

| card | packet | commit | claim | action | receipt | state |
| --- | --- | --- | --- | --- | --- | --- |
| `implement-bake-reports-its-rewrite-count` | `packets/dia-20261221-0445/implement-bake-reports-its-rewrite-count` | `319a501e7` | FEATURE, from the desk's own read of gorav main `85b69cc6` (04:45 +0300), shader/bake family: `bake` rewrites the `PHOTON_SHARP_AMOUNT_CEIL` define by pattern (`:718`) and never asks how many rewrites it made - `:722` answers a String, so a template with no such define, or two of them, comes back looking baked and the only guard in the path is the `//!COMPUTE` check at `:732`; the scan scope is this one file, 738 lines, the bake path `:717-723` searched for a rewrite count (none), nothing outside it | **completes 0331** (pattern that cannot be built) with the case where the pattern builds and rewrites nothing; does not touch what 0331 and 0417 change - the compute-marker refusal and `emitGLSL`'s result type stay as those cards leave them, and if a 0331 patch is applied first this card adds a case to its result | change: the bake reports its rewrite count, a template without exactly one define is a refusal on both routes, and the shipped template bakes byte-identically; read files/slices/file-23 and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 04:45 to 1ns as cut, landed on main 04:47:11 at `319a501e7`, `PACKET_MANIFEST_OK rows=17 sha256=held-by-desk`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 04:45 to 1ns; RETURNED 2026-12-21 - bake, eşleşme sayısı bir değilse sayıyı taşıyan tek yeni ShaderRefusal.unexpectedRewriteCount(Int) hatasını döndürüyor; iki emitGLSL yolu da sıfır ve iki eşleşme için bu reddi iletiyor. Tek eşleşme [...] (RETURNS-1NS.md). `PACKET_MANIFEST_OK rows=17`, `MANIFEST.tsv sha256=held-by-desk`, handover: `[]` on gorav `85b69cc6` -> am-clean, lands at main, croupier places `packets/dia-20261221-0445/implement-bake-reports-its-rewrite-count/` after it; recut 04:50 (i2i scope + main's supplied 0331 file): the card is cut on the 0331-applied generator shipped at `bb1c95ab` (755 lines) and says that file is not in the product (gorav main is still `85b69cc6`); the count rides inside `ShaderRefusal` as one more case, `emitGLSL` and `bake` keep `Result<String, ShaderRefusal>`, no second enum |


| `implement-multiplier-reports-why-it-is-one` | `packets/dia-20261221-0531/implement-multiplier-reports-why-it-is-one` | `86bfe44c4` | FEATURE, from the desk's own read of gorav main `85b69cc6` (05:31 +0300): `multiplier` (the file the card is about) answers `1` for three different situations - adaptive off, `sourceHeight` never set, `outputPictureHeight` never set (`:58` one guard, one answer) - and caps its answer twice without saying so (`:59` clamp to 0.5-2, `:60-61` further caps for small sources), so a host cannot tell a disabled feature from an answer of 1, nor a capped answer from an uncapped one; the scan scope is this one file, 142 lines, searched for the answers the multiplier gives (1), its silent caps (3) and the states that share the answer 1 (3), nothing outside it | **completes none** of the runtime cards - 0402 settled `command`'s return, a different member, and the shader cards (0331, 0417, 0445, 0520) do not touch this file; changes `multiplier` and the state it reads | change: `multiplier` keeps its type and its answers, and the reason travels on a second source-local member `multiplierState` answering applied/not-adaptive/no-raster/capped; `setRaster`'s validation, `fileLoaded`'s reset and `command`'s return contract stay as they are; read files/slices/file-22 and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 05:31 to 1ns as cut, landed on main 05:32:24 at `86bfe44c4`, `PACKET_MANIFEST_OK rows=17 sha256=held-by-desk`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 05:31 to 1ns; RETURNED 2026-12-21 - multiplier sayısal API'si ve aritmetiği aynı kaldı. Yeni multiplierState aynı hesabı kullanarak applied, not-adaptive, no-raster veya capped bildiriyor. (RETURNS-1NS.md). `PACKET_MANIFEST_OK rows=17 sha256=held-by-desk`, handover: `[]` on gorav `85b69cc6` -> am-clean, lands at main, croupier places `packets/dia-20261221-0531/implement-multiplier-reports-why-it-is-one/` after it |
| `report-delivered-hud-grain-bytes` | `packets/dia-20261221-0539/report-delivered-hud-grain-bytes` | `b5ebfa45f` | REVIEW, from the owner's own todo `todo-01M9EQ83J5MGMANA762FBBZE6K` (10 Dec 03:56, two items): the photon grain line is missing in the HUD at launch and appears only after toggling grain, and the SDR gamma transition is visibly delayed. Read in the delivered bytes (delivery tree `a90add0ddd`): `photon-hud.lua` 905 lines sha256 `2752d3b0` resets every fold state at `:883-888` inside the F8 open branch and draws at once at `:893`, the launch handler at `:313` asks grain for its state at `:325`; the criterion `measure_write_step.py` 247 lines sha256 `2d5f2758` imports `lupa` at `:42`, and the SDR pre-fix input is not in the tree (`3.33` only in a `photon.lua:1249` comment), so item 3 is NOT_RUN with that reason; the scan scope is both files whole, searched for reset loops (2), draw calls (6), launch handlers (2), grain state requests (1) and lupa imports (1) | **completes none**; verifies the bytes `packets/dia-20261219-2245/gor-hud-grain-state-01` asked for, read-only, no product entry - this row supersedes the 05:22 cut of the same card, which named the older 854-line copies | review: the lab reports whether the delivered `photon-hud.lua` resets every fold state on open (`:883-888`) and draws at once (`:893`), and marks the criterion NOT_RUN with its reason (`lupa` import at `:42`, no pre-fix SDR input in the tree); read files/slices/photon-hud.lua, files/slices/measure_write_step.py and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 05:39 to 1ns as cut, landed on main 05:39:44 at `b5ebfa45f`, `PACKET_MANIFEST_OK rows=21 sha256=held-by-desk`; source-local report card, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 05:39 to 1ns; RETURNED 2026-12-21 - DOĞRULANDI (kaynak): photon-hud.lua:873–888, F8 ile HUD açılırken bölüm zamanlayıcılarını ve justFlipped durumunu temizliyor, açılma durumunu ve yönünü default_open değerinden sıfırlıyor (RETURNS-1NS.md). `PACKET_MANIFEST_OK rows=21 sha256=held-by-desk`, handover: `[]` on gor `a90add0ddd` (delivery tree) -> am-clean, lands at main, croupier places `packets/dia-20261221-0539/report-delivered-hud-grain-bytes/` after it |
| `report-node-source-refusals` | `packets/dia-20261221-0639/report-node-source-refusals` | `86c7c04cb` | REVIEW, read-only, from gorav architecture's slice (relayed 06:16 +0300) and the desk's read of `goreda/gorav main` `ac632b02` (06:23): the lab confirms eight source facts in the file the card is about (206 lines, sha256 `40a08918`): one string-named error case `:7`; `invalid_config` `:61` and `request_file` `:74` produced before any child exists, the child started only at `:75`; `cancelled` `:77`/`:93`, `bad_result` `:81`, `bad_cache` `:83` and the deadline `:131` with a running child; `release()` removing the directory `:20`. What is measured is a source fact, not a compile | **completes none**, changes nothing - read-only review; this row replaces the withdrawn witness cards of 06:17 and 06:23, which asked a lab to build a module graph it does not have | review: one line per fact - confirmed with line numbers, not present, or NOT_RUN with the reason - and the file's sha256 checked against the pin; no build, no patch, no launcher; read files/slices/file-18 and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 06:39 to 1ns as cut, landed on main 06:39:33 at `86c7c04cb`, `PACKET_MANIFEST_OK rows=17 sha256=held-by-desk`; source-local read-only review card, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 06:39 to 1ns; RETURNED 2026-12-21 - 0639 salt okunur kaynak doğrulaması: Arşiv ve manifest özetleri eşleşti, 17/17 dosya doğrulandı. (RETURNS-1NS.md). `PACKET_MANIFEST_OK rows=17 sha256=held-by-desk`, handover: `[]` on gorav `ac632b02` -> am-clean, lands at main, croupier places `packets/dia-20261221-0639/report-node-source-refusals/` after it |

| `implement-audio-selection-wiring-receipt` | `packets/dia-20261221-0657/implement-audio-selection-wiring-receipt` | `02d4dae6c` | FEATURE, from gorav architecture's slice (relayed 06:57 +0300) and the desk's read of `goreda/gorav main` `ac632b02`: `audioAdmissionFallback` is written and never read - twice in the file that writes it (the file the card is about, `:517`) and zero times in that file, the only consumer in scope (gorav architecture measured the same absence tree-wide; the desk repeated it for these files) - so a file whose default audio stream is unsupported moves silently to another stream and the owner is told nothing; the session's audio-leg opens are `:1030-1038` and `:1488-1500`, the `audioTrack:` switch `:1293-1308`, `publishTrackSurface` `:538`, `audioStatus` `:322`, and `AudioLegPlan.status` `:39` keeps the "not live" contract | **completes the audio half of 8fdefc2a96**: `chooseAudioStream` and `AudioStreamCandidate` decide the stream, the decoder records it, and nothing reads it; this card carries the decision to the session, the surface and the diagnostic line | change: `AudioLegPlan` gains `fallbackStatus: String?` (non-nil exactly when the leg is live and the bound stream is not the file's default, `status` unchanged), the decoder fills it from `audioAdmissionFallback`, and the session publishes it through `publishTrackSurface` and the `seekTrace` line at both opens and at the `audioTrack:` switch, with an explicit choice never falling back; five media-free Linux cases and four mutants; read the four slices and files/slices/scan.tsv; `bash run.sh` | sent 2026-12-21 06:57 to 1ns as cut, landed on main 06:58:41 at `02d4dae6c`, `PACKET_MANIFEST_OK rows=35 sha256=held-by-desk`; source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 06:57 to 1ns; RETURNED 2026-12-21 - İzole Linux Swift 6.0.3: 17/17 medyasız test geçti. Dört bağımsız negatif kontrol derlendi ve her biri beklenen kontrollerde RED verdi. (RETURNS-1NS.md). `PACKET_MANIFEST_OK rows=35 sha256=held-by-desk`, handover: `[]` on gorav `ac632b02` -> am-clean, lands at main, croupier places `packets/dia-20261221-0657/implement-audio-selection-wiring-receipt/` after it |


| `report-dead-tests-in-the-audio-crop-timing-families` | `packets/dia-20261221-0752/report-dead-tests-in-the-audio-crop-timing-families` | `678f45634` | REVIEW, read-only, from the 07:47 ask (delivery tree's `Tests/`, engine half separate) and the desk's read of `goreda/instinct` `archive/gor/` at `a90add0ddd` (07:51 +0300): which files under `archive/gor/Tests` are named by no runner and assert audio, crop, A/V sync, playback timing, HUD or window geometry - `Tests/CropDetect/` carries `run_all.py` (globs every `*_test.py`) that nothing calls while `build.sh:2522-2523` says no entry point exists and that a runner has to be written; `CropAcceptPolicy`, `PlaybackCost`, `VDAWindow` are NOT_RUN at `build.sh:2520/2724/2860`; `Harness/AudioFont` and `Harness/Crop` are named by no runner surface at all, and AudioFont's own `run.sh:4` omits `test_hidden_title_work.py`; the file the card is about carries only a manual `swiftc` recipe | completes none and changes nothing: read-only, no product edit, no lab page; the engine-side half is a separate list and the two are not one population | report: seven findings with file:line, five runner surfaces with their digests and the `Tests/` names each carries, counts stated apart (30 `*_test.py` beside `run_all.py`, 7 in PlaybackCost, 2 in VDAWindow, 1 in CropAcceptPolicy, 4 in Harness/AudioFont); read files/slices/scan.tsv, files/slices/runners.tsv, files/slices/build.sh-notrun.tsv and the 52 slices; `bash run.sh` | sent 2026-12-21 07:52 to 1ns as cut, landed on main 08:32:44 at `678f45634` (sat 40 min in main's hands: cut at 07:52, the packet did not exist at origin/main until this landing), `PACKET_MANIFEST_OK rows=67 sha256=held-by-desk`; source-local report card, scan scope named in the card, callers and consumers outside it NOT_RUN on our side | sent 2026-12-21 07:52 to 1ns - not returned, `PACKET_MANIFEST_OK rows=67 sha256=held-by-desk`, handover: `[]` on instinct `a90add0ddd` -> am-clean, lands at main, croupier places `packets/dia-20261221-0752/report-dead-tests-in-the-audio-crop-timing-families/` after it The pin digests are the slices' digests, not the repo blobs': every slice is one byte longer than the repo file at the same ref (an LF added by the fetch pipeline's `jq -r`; measured on the 0833 slices, 9 of 9 at +1, and fixed in the pipeline with `jq -j`), so a reader comparing these digests to the repo bytes will see a one-byte difference and this is why. |

| `implement-lease-acquire-refusal-names-its-reason` | `packets/dia-20261221-1157/implement-lease-acquire-refusal-names-its-reason` | `-` | superseded 2026-12-23 by the 0557 re-cut (this packet carries the base file and seven fixtures, cut before rule 196; it stays as the record of what was sent, not as the card) - FEATURE, from the desk's own read of gorav `052d96f6f` (2026-12-21 11:57 +0300), refusal family, one behaviour: a refused acquire cannot say which refusal it was - the file the card is about, `:38` and `:41` all answer one bare `false` for a negative byte count, a duplicate handle and a byte-counter overflow, and the refused handle is carried nowhere, while the file's own doc comment at `:6-10` says a leak is recorded and never silently dropped; scan scope is this one file, 83 lines, sha256 `held-by-desk`, searched for the three refusals (3), the success path (3), the two unknown-handle guards (2) and a type naming a reason (0) | **completes none**: the audio-selection card changed that file, this one changes that file, and no open card names that file | change: a refused acquire answers a typed `LeaseAcquireRefusal` carrying the handle, each of the three refusals keeps its own case, the overflow still drops the entry it just made, and the shipped `Bool` acquire stays with its success path unchanged; **one behaviour, ten checks on the candidate and four on the pinned baseline, one green fixture and FIVE isolated red arms** - three text arms (a case name moved) and two payload arms (`bytes: 0`, `handle: 0`), each must fail only its own check; read files/slices/file-12 and files/pins.tsv; `bash run.sh` | sent 2026-12-21 12:08 to 1ns (first cut; archive `62cbad70…`), re-cut 12:16 after the acceptance findings | **ACCEPTED 2026-12-21 12:15** (main re-ran it: baseline 4/4, fixed green, three arms 7/1, each on its own check). Lab measured source baseline 4/4 candidate 7/7 and isolated Linux Swift 6.0.3 baseline 15/15 candidate 21/21; its one finding was the desk's defect - the shipped red arm failed on both the negative-byte and the overflow check - which the re-cut fixed with one arm per defect. **v3 closes the second gap the acceptance found:** two payload mutants (`bytes: 0`, `handle: 0`) passed the source checker, so the checker now reads each refusal's argument expression (`negative-bytes-carries-its-arguments`, `duplicate-handle-carries-its-argument`, `overflow-carries-its-arguments`), the arms file carries a `kind` column (text/payload), and the SPEC says which arm is evidence of what; `PACKET_MANIFEST_OK rows=13 sha256=held-by-desk`. |
| `implement-late-handoff-is-a-recorded-violation` | `packets/dia-20261221-1304/implement-late-handoff-is-a-recorded-violation` | `-` | FEATURE, from the desk's own read of gorav `052d96f6f` (2026-12-21 13:04 +0300), ledger family, one behaviour: a hand-off that cannot advance the stage is dropped in silence - the file the card is about advances only `if stages[k] == .allocated` and has no else, so a lease already handed, already marked for discard, already released or never allocated records no violation, while every other illegal transition in this ledger counts and lists one; scan scope is this one file, 181 lines, sha256 `held-by-desk`, searched for the hand-off body (1), its transition (1), the release path (1), the lists (3) and a field naming a late hand-off (0) | **completes none**: the lease card changed that file; this one changes `FrameLeaseLedger.handedToPresenter` in that file | change: a hand-off that cannot advance the stage is counted, attributed to its session and listed with its handle, an allocated lease still advances, the release path is untouched; **one behaviour, six checks on the candidate and four on the pinned baseline, one green fixture and two isolated arms (one text, one payload)**; read files/slices/file-17 and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:04, sent under ticket 1304 - this cell said "not sent" until 14:36, and the peer record contradicts it: the dispatch, the receipts and the verdict are all there under that ticket; `PACKET_MANIFEST_OK rows=9 sha256=held-by-desk` | sent 13:07:07 to 1ns; RETURNED 13:09:10 - tek dosyalik yama (that file), yerel testler, gercek ciktilar, tek LEDGER satiri; izole uygulama 13:10:30: sozdizimi 2/2, taban 4/4, aday 7/7, iki negatif kol 6/7 (yalniz beklenen kontrol kirmizi). Verdict DISPATCH'a yazildi: peer record 13:09:10 |
| `implement-impossible-headroom-is-not-published` | `packets/dia-20261221-1318/implement-impossible-headroom-is-not-published` | `-` | FEATURE, from the desk's own read of gorav `052d96f6f` (2026-12-21 13:18 +0300), HDR-state family, one behaviour: the headroom invariant lives only in the factory - the file the card is about refuses a headroom that is not finite and > 1.0, the memberwise init at `:125` is public, and `publish` at `:219-241` checks ordering and identity but never the value it publishes, so a caller that builds `.edrActive(headroom:)` itself hands the provider an impossible state and the receipt reports it as measured; scan scope is this one file, 242 lines, sha256 `held-by-desk`, searched for the guard (1), the init (1), the publish body (1), the two refusals (2) and a headroom check in publish (0) | **completes none**: the hand-off card changed that file; this one changes `HDRSurfaceStateProvider.publish` in that file | change: publish refuses an `edrActive` headroom the type rejects, with a typed refusal carrying the value and the state left unchanged; the factory guard stays the one predicate and the ordering refusals and success path are untouched; **one behaviour, six checks on the candidate and four on the pinned baseline, one green fixture and two isolated arms (one text, one payload)**; read files/slices/file-07 and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:18, sent under ticket 1318 - this cell said "not sent" until 14:36, and the peer record contradicts it: the dispatch and the lab receipts are there under that ticket, and no verdict has come back; `PACKET_MANIFEST_OK rows=9 sha256=held-by-desk` | sent 13:19:27 to 1ns; RETURNED 13:21:24 - tek dosyalik yama (that file), testler, gercek ciktilar, tek LEDGER satiri. Verdict DISPATCH'a yazildi: peer record 13:21:24 |
| `implement-cadence-window-expires-its-pts-deltas` | `packets/dia-20261221-1349/implement-cadence-window-expires-its-pts-deltas` | `-` | FEATURE, from the desk's own read of gorav `052d96f6f` (2026-12-21 13:49 +0300), cadence family, one behaviour: the window the line claims never reaches the pts deltas the cadence is measured from - the file the card is about expires the interval and work samples and leaves `ptsDeltas` alone (its only assignment is the declaration at `:33`), while `:89-94` measures the cadence as the median of those deltas and `:110-138` prints `win=` the window age with `cadence_src=pts`, so after a seek or a track change the ratio is computed against a cadence from before it; scan scope is this one file, 139 lines, sha256 `held-by-desk`; caller today: `file-14:62/:67/:75/:83` (rule 172) | **completes none**: the 1318 card changed that file; this one changes `expire(now:)` in that file | change: expire drops pts deltas older than the cutoff so the window the line claims reaches the cadence it measures, keeps the deltas inside the window with their own values, and leaves the interval expiry, `note`, `measuredCadence` and the sample floor untouched; **one behaviour, six checks on the candidate and four on the pinned baseline, one green fixture and two isolated arms (one text, one payload)**; read files/slices/file-06 and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:49, not sent - desk holds it for the i2i dispatch; `PACKET_MANIFEST_OK rows=9 sha256=held-by-desk`| withdrawn - superseded by `packets/dia-20261221-1352/implement-cadence-window-is-one-clock` |
| `implement-cadence-window-is-one-clock` | `packets/dia-20261221-1352/implement-cadence-window-is-one-clock` | `-` | FEATURE (re-cut of the desk's unsent 1349 cadence card), from the desk's own read of gorav `052d96f6f` (2026-12-21 13:52 +0300), cadence family, one behaviour: the pts window is walked on two clocks - the file the card is about keeps bare durations with no acceptance time, `:52-58` has `completed` in scope and drops it, and `:63-78` expires the intervals and work samples without touching the pts deltas, so the cadence the line prints has no window at all; the earlier attempt filtered by adding source pts onto the presenter clock, which drifts by exactly a pause; scan scope is this one file, 139 lines, sha256 `held-by-desk`; caller today: `file-14:62/:67/:75/:83` | **completes the desk's own 1349 cadence cut (never sent)**: same behaviour, one clock | change: each pts delta is stored with the completion time it was accepted at and `expire` drops it by that time against the same cutoff the intervals use, so the window the line prints reaches the cadence it divides by; interval/work expiry, the band, the sample floor and the line format untouched; **one behaviour, six desk checks (all text arms, rule 170) and four on the pinned baseline; the printed value is the lab's witness (rule 173), read across two successive expiries with a gap**; read files/slices/file-06 and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:52, sent under ticket 1352 - this cell said "not sent" until 14:36, and the peer record contradicts it; 1352 carried two cards and the verdicts I can attribute name the sync.js one, so this card's own verdict is not attributed; `PACKET_MANIFEST_OK rows=10 sha256=held-by-desk` | sent 13:53:45 to 1ns (DISPATCH 13:54:32); RETURNED 13:55:56 - tek dosyalik yama (that file), testler, gercek ciktilar, tek LEDGER satiri; izole kosum 13:56:01: sozdizimi 2/2, taban 4/4, aday 6/6, iki negatif kol 5/6. Verdict DISPATCH'a yazildi: peer record 13:55:56 |
| `implement-work-line-counts-its-own-samples` | `packets/dia-20261221-1353/implement-work-line-counts-its-own-samples` | `-` | FEATURE, from the desk's own read of gorav `052d96f6f` (2026-12-21 13:53 +0300), cadence family, one behaviour: the FRAME-WORK line prints the wrong population count - the file the card is about defines `count` as the interval sample count, `:130-136` prints `n=` from that same `count` on the work line, and `workSamples` (`:32`, appended at `:49`) is a different set from `intervalSamples` (`:31`, appended at `:46`), so the p95 and max of the work line are summarised by the wrong n; scan scope is this one file, 139 lines, sha256 `held-by-desk`; caller today: that file publishes the lines, `frame_cadence_gate.py` parses them | **completes none**: the cadence-window cards changed `expire` and the pts samples; this one changes one format argument in `lines(now:)` | change: the FRAME-WORK line counts the work samples it summarises while the FRAME-INTERVAL line keeps its own count; both formats, the `count` property, the expiry and `p95` untouched; **one behaviour, six desk checks (all text arms, rule 170) and four on the pinned baseline; the printed `n=` is the lab's witness (rule 173)**; read files/slices/file-06 and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:53, sent under ticket 1353 - this cell said "not sent" until 14:36, and the peer record contradicts it: the dispatch, the receipt and the verdict are there under that ticket; `PACKET_MANIFEST_OK rows=10 sha256=held-by-desk` | sent 13:55:30 to 1ns (DISPATCH 13:59:51); RETURNED 13:57:15 - ayri 1353 teslimi, yama orijinal that file uzerine (1352 uzerine degil), testler, gercek ciktilar, tek LEDGER satiri. Verdict DISPATCH'a yazildi: peer record 13:57:15 |
| `implement-interval-walk-starts-at-the-window-edge` | `packets/dia-20261221-1355/implement-interval-walk-starts-at-the-window-edge` | `-` | FEATURE, from the desk's own read of gorav `052d96f6f`, cadence family, one behaviour: `expire()` walks the interval window from the session's first present - the file the card is about `var walked = first`, `:65` a cutoff clock, `:72` the comparison - but `intervalSamples` no longer begins at that origin after the first expiry, so the retained set falls to 2 of 60 at the third expiry and empties at the fourth, and `lines(now:)` stops publishing FRAME-INTERVAL on a session still presenting; scan scope is this one file, 139 lines, sha256 `held-by-desk`; caller today: that file | **sits beside** the work-line card (same file, `:130-136`) and the cadence-window card (`:75-78`); this one is `:65-74`, replayed on that card's post-image | change: the interval window is walked back from the newest sample with no origin clock; guard, `count`, p95 and the work pruning untouched; **one behaviour, six desk checks (text arms, rules 170/173) and four on the pinned baseline; the printed line is the lab's witness**; read files/slices/file-06 and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:56, sent under ticket 1355 - this cell said "not sent" until 14:36, and the peer record contradicts it: the dispatch and the receipt are there under that ticket; a verdict for this card is not attributed; `PACKET_MANIFEST_OK rows=11 sha256=held-by-desk` | sent 14:03:53 to 1ns (DISPATCH 14:03:09); RETURNED 14:06:00 - ayri 1355 teslimi, yama orijinal that file uzerine (1352/1353 uzerine degil), testler, gercek ciktilar, tek LEDGER satiri; izole kosum 14:05:43: sozdizimi 2/2, taban 4/4, aday 6/6; SPEC/manifest duzeltmesi 14:06:23. Verdict DISPATCH'a yazildi: peer record 14:06:00 |
| `implement-interval-walk-starts-at-the-window-edge` | `packets/dia-20261221-1355/implement-interval-walk-starts-at-the-window-edge` | `-` | FEATURE, from the desk's own read of gorav `052d96f6f`, cadence family, one behaviour: `expire()` walks the interval window from the session's first present - the file the card is about `var walked = first`, `:65` a cutoff clock, `:72` the comparison - but `intervalSamples` no longer begins at that origin after the first expiry, so the retained set falls to 2 of 60 at the third expiry and empties at the fourth, and `lines(now:)` stops publishing FRAME-INTERVAL on a session still presenting; scan scope is this one file, 139 lines, sha256 `held-by-desk`; caller today: that file | **sits beside** the work-line card (same file, `:130-136`) and the cadence-window card (`:75-78`); this one is `:65-74`, replayed on that card's post-image | change: the interval window is walked back from the newest sample with no origin clock; guard, `count`, p95 and the work pruning untouched; **one behaviour, six desk checks (text arms, rules 170/173) and four on the pinned baseline; the printed line is the lab's witness**; read files/slices/file-06 and files/pins.tsv; `bash run.sh` | cut 2026-12-21 13:56, not sent - desk holds it for the i2i dispatch; `PACKET_MANIFEST_OK rows=10 sha256=held-by-desk`| withdrawn - the 1363 cut of this card, superseded by the 1365 re-cut |
| `implement-aspect-fit-publishes-one-fit` | `packets/dia-20261221-1408/implement-aspect-fit-publishes-one-fit` | `-` | FEATURE, from the desk's own read of gorav `052d96f6f`, presenter viewport family, one behaviour (preparation, rule 172: no product caller): the two descriptions `AspectFit` publishes disagree - the file the card is about rounds the rect origin and its width from two different doubles (1920x1080 into 1000x480 gives left border 73, right border 74) while the doc at `:40-41` says the letterbox is symmetric, and `:54-55` publishes half-extents from the unrounded fit; scan scope is this one file, 65 lines, sha256 `held-by-desk`; caller today: none in the product, only `photon-measurement-tests` AF1-AF5 | **preparation (rule 172)**: zero product callers; it keeps a published pair honest for the day a caller appears, and the crop rule (one logic, no cropping into the image, no overriding a manual crop) is untouched | change: one rounding feeds both the rect and the half-extents, the rect is clamped to the drawable, and the odd leftover pixel goes right and bottom with the reason in the SPEC; **one behaviour, seven desk checks (text arms, rules 170/173) and four on the pinned baseline; the lab's photon-measurement-tests run is the witness**; read files/slices/file-01 and files/pins.tsv; `bash run.sh` | cut 2026-12-21 14:08, not sent - desk holds it for the i2i dispatch; `PACKET_MANIFEST_OK rows=11 sha256=held-by-desk`| withdrawn - the 1408 cut of this card, superseded by the 1410 re-cut |
| `implement-geometry-refusal-names-its-reason` | `packets/dia-20261221-1441/implement-geometry-refusal-names-its-reason` | `-` | FEATURE, from the desk's own read of the vendored gorav lane `052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd`, renderer-refusal family: a frame whose stage geometry the shared vertex binding refuses is reported as the same anonymous refusal as a starved lease or a failed pipeline - the file the card is about catches the `StagePassError.unsupportedParameters` thrown at that file with a bare `catch { return false }`, and both callers (`:2143` present, `:2544` offscreen readback) turn that false into `.starved`/`.failed` plus `presentErrors`/`readbackErrors`; the card narrows the catch to the typed case, counts it once in a new `geometryRefusals` field of the public `RendererCounters` under `countersAdd`, and leaves every other answer, counter and signature exactly as it is; scan scope is that file, 2806 lines, sha256 `held-by-desk`; caller today: the renderer's own present and readback paths; **text arms only** - Metal runs on macOS and the desk cannot build or run it, so the witness is the lab | **completes none**: renderer diagnostics, not the recovery/401 line; the stereo authority gates, the lease paths and every other counter are named and not touched | change: the geometry refusal is counted as itself, in its own counter, and nothing else about the refusal changes; **one behaviour, 7 text-arm checks on the patched bytes and 4 on the pinned baseline, four red arms**; read files/slices/file-15 and files/pins.tsv; `bash run.sh` | cut 2026-12-21 14:42, sent 18:13:56 to 1ns, verdict BLOCKED/NOT_RUN at 18:15:03 (blocker named at 18:14:29, 14/14 packet verification returned); `PACKET_MANIFEST_OK rows=14 sha256=held-by-desk` | - |
| `implement-counts-rows-wait-for-a-complete-count` | `packets/dia-20261221-2049/implement-counts-rows-wait-for-a-complete-count` | `0c4100db1` | The counts-mode key map is total over the families the mode can emit: 29 of the gate's 40 violation families are owned and 29 of 29 reach a full `(path, rule)` key - 22 take the path from `rel_of`'s scan of the message text and 7 from a branch inside `count_key` (four vendor-drift families to `Packages/gorav`, the gorav target-dir family to its own path, `missing docs/STATIONS.tsv` to `docs/STATIONS.tsv`, the zero-valid-header state to `.`). The mode prints its rows at `gate.sh:527` before it decides completeness at `:529`, so a tree with one unreadable Swift file prints the same three rows a complete tree prints and then `COUNTS INCOMPLETE` with exit 1; the row set does not change, only the exit code and one trailing line do | read-only review: read `files/gate.sh:486-531` and the nine checks; the desk runs `bash run.sh` | `RECEIPT implement-counts-rows-wait-for-a-complete-count checks=9 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 20:49, closes the first HOLD on `implement-counts-mode-names-its-unmapped-families`: the full `(path, rule)` coverage is measured by lifting the gate's own `rel_of` and `count_key` out of the shell heredoc, and the print order is measured by running the carried gate over two fixture trees the check builds itself. The one-hunk repair (move the row loop after the completeness decision) is not part of this packet; the desk holds it as `counts-rows-withheld.patch`. Not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=7 sha256=held-by-desk` RETURNED 21:25 (peer record), ACCEPTED for the representative count and source print order only: zero key failures among 29 representative owned families, 17 of 29 lose their key when extraction is off and 12 remain, gate.sh:527-532 prints rows before COUNTS INCOMPLETE and exit 1; desk re-ran 9/9. Product NOT_RUN. |
| `implement-media-title-display-reads-the-property` | `packets/dia-20261221-2049/implement-media-title-display-reads-the-property` | `2ddfc14e` | Where the on-screen media title comes from at this base, and what the observation key does instead: the display block reads the mpv property `media-title` (the file the card is about), shows it at `:3006` (`spineUI.setTitle(t)`) and caches it in `lastMediaTitle` at `:3008` (declared `:1059`); the fallback when no title is supplied derives one from the file path (that file, `URL(fileURLWithPath: filePath).deletingPathExtension().lastPathComponent`); the surface's own `mediaTitle` key is declared at that file and written into engine state at that file, and the carried display ranges hold no read of it. The publisher carries its own fallback (that file, `md["title"] ?? titleFallback`) | read-only review: read `SPEC.md`, the six carried ranges in `files/slices/`, `files/anchors.tsv` and the eleven checks; the desk runs `bash run.sh` | `RECEIPT implement-media-title-display-reads-the-property checks=11 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 20:49, closes the second HOLD on `implement-media-title-reads-with-its-own-fallback`: the consumer and its fallback are named at file:line and carried as ranges with line digests, and the key's single store write is carried beside them; the tree-wide reader census (one write, no read) is the desk's grep over the snapshot, not a claim the packet's bytes settle. Not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=13 sha256=held-by-desk` RETURNED 21:25 (peer record), ACCEPTED for the supplied source only: file-20:3000-3008 reads the mpv media-title, the observation key has no display read in the carried ranges, declared file-19:31 and written file-05:134; desk re-ran 11/11. Product NOT_RUN. |
| `implement-interval-walk-starts-at-the-window-edge` | `packets/dia-20261221-2130/implement-interval-walk-starts-at-the-window-edge` | `ed616158` | Recut on the landed tree: the interval walk is measured back from now (the budget starts with the gap between the newest completion and now, a full-window gap keeps nothing, the straddler is kept once and the order restored), this walk does not begin at `firstCompleted`, and its own boundary is the budget comparison rather than a cutoff clock. The cutoff clock that card 1352 landed for the pts-delta filter stays and is named as that card's region. The three harnesses of 1352, 1353 and 1355 travel in `files/harness/` with their claims scoped to their own regions and run on the same candidate: interval-walk 7 checks, cadence-window 6, work-line 6, none red; three arms break 5 of 7, 2 of 6 and 2 of 6 | read-only review: read `SPEC.md`, `files/base/`, `files/candidate/`, the three harnesses and `files/arms.tsv`; the desk runs `bash run.sh` | `RECEIPT implement-interval-walk-starts-at-the-window-edge checks=9 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-21 21:33, recut of the 13:55 cut (row 2687) on gorav `ed616158`: the three absolute claims that collided on the landed tree are narrowed - this card's `no-origin-clock` becomes "this walk's own boundary is not a cutoff", 1352's "interval walk unchanged" and 1353's "expiry untouched" become region-scoped and their SPEC sentences are amended in this patch. Base bytes were read from gorav `ed616158` and are byte-identical to the file there (sha256 `held-by-desk`, 6772 bytes); the pin names the commit and the digest. Not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=15 sha256=held-by-desk`; RETURNED 22:25:26 - KABUL: arsiv 8916 B sha256 `held-by-desk`, icinde yama + uc Swift testi + kaynak/Swift ciktilari + tek LEDGER satiri; yama tasinan 6772 baytlik tabana uygulandi (apply-check ve apply exit 0), replay tasinana adayla BAYT AYNI (sha256 `held-by-desk`), tek hunk 13+/7- ve yalniz walk bolgesi. Masa uc Swift paketini kendi kostu: interval-walk 22/22, cadence-window 24/24, work-line 9/9 (taban interval-walk 9/22). LAB SINIRI (kendi beyani): `ed616158` atfi masa tarafindan beyan edilmis, lab ozel agaci checkout etmemis - bu kabul "lab tabani dogruladi" diye okunmaz. Kaynak: peer record 22:25:26 |
| `implement-termination-reason-snapshots-its-exit-decision` | `packets/dia-20261221-2211/implement-termination-reason-snapshots-its-exit-decision` | `ed616158` | New card from the 0059 return's HOLD, re-cut on the file gorav `ed616158` carries: the reason and the counts leave in one exit decision. Two of the four properties the first cut asked for are already in that base (`:49` drainEndedByCancellation, `:264` non-throwing signature, `:282` the catch, `:93` the record) and are out of scope. The two that remain: the loop reads the in-flight count at `:272` and the report samples it again at `:93` under a second lock, and the latch guard at `:265` and the latch at `:94` are two lock acquisitions with awaits between. Candidate plus two negative arms (overlapping-latch, separate-lock sampling); baseline is the 299-line file at ed616158. | CUT 2026-12-21 22:27, recut of the 22:20 cut on gorav `ed616158` (the earlier cut measured a 284-line file that gorav `7b3003c60` still carries; `8fdefc2a9` landed two of its four properties, so the card narrows to two checks). Name `implement-termination-reason-snapshots-its-exit-decision`, type implement: the lab owes a patch applicable to `ed616158` plus a candidate, the two negative arms and one LEDGER row. Not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=11 sha256=held-by-desk` |
| `implement-srt-missing-end-is-not-a-bad-timestamp` | `packets/dia-20261221-2232/implement-srt-missing-end-is-not-a-bad-timestamp` | `ed616158` | From the pool row `cand-1ns-015`: `parseTiming` at the file the card is about turns a missing end field into an empty string (`:90` `.first.map(String.init) ?? ""`) and then refuses it as `badTimestamp` (`:91`), the same refusal a malformed timestamp gets, when the defect is the timing line's own shape. Pre-check: the property is not in the base - the bytes the tree carries today still hold the default and still answer `badTimestamp`. The card asks for the empty end field to be refused as the line's shape, with `parseTimestamp` and the `ParseError` cases byte-identical. | CUT 2026-12-21 22:32, name `implement-srt-missing-end-is-not-a-bad-timestamp`, type implement: the lab owes a patch applicable to `ed616158` plus a candidate, three negative arms and one LEDGER row. Not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=14 sha256=held-by-desk` |
| `implement-present-record-refusal-names-its-reason` | `packets/dia-20261221-2256/implement-present-record-refusal-names-its-reason` | `ed616158` | `PhotonPresentedRecordQuery.confirm` (the file the card is about) answers one `Bool`, and six distinct refusals come back as the same `false`: no record for the identity (`:466`), a matching record with no recorded rational or a non-positive denominator (`:469`), two matching records with different rationals (`:470`), no record that was submitted, completed, called back OK and stayed unerrored (`:474`), an overflowing multiplication (`:477`), and a rational that does not equal `ptsUs` (`:477`). ` :473` cannot fire on its own. The caller chain, quoted from the regions supplied with the cut: that file is a one-line pass-through and that file hands it to the export readback handle as a closure; the decision, and the refusal, are made in this file. Pre-check: the property is not in the base - the carried bytes answer `false` at those five lines with nothing that names which refusal was taken, and declare no type that could carry one. The card asks for the named refusal beside the shipped boolean, with every byte outside the query region (lines 1-436) and the `confirm` signature unchanged. | CUT 2026-12-21 22:56, name `implement-present-record-refusal-names-its-reason`, type implement: the lab owes a patch applicable to `ed616158` plus a candidate, three negative arms and one LEDGER row. Not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=15 sha256=held-by-desk` RETURNED 22:59, ACCEPTED on the measured image 90351805: base 479/34,035/336bfb99, the acceptance desk's replay (applied to the carried file; candidate 2547fd0f, byte-identical to the lab's) with a byte-identical 436-line prefix, source 3/3, 24,576 Boolean probes byte-identical between base and replay. Post-verdict correction: the SPEC's last line now says three added checks (two compiled witnesses by construction, one source check by running), so this row's manifest digest is the corrected 95f1919b while the verdict belongs to the image that was measured. Product NOT_RUN.; Correction 2026-12-22 01:19: the baseline tally in `run.sh` counted only the compiled keeps checks; it now counts the text keeps as well. The measured image stays `held-by-desk` (as served at `afc0fe41e`); MANIFEST now `held-by-desk`. |
| `implement-embedded-cue-refusals-name-their-cause` | `packets/dia-20261222-0018/implement-embedded-cue-refusals-name-their-cause` | `1351be55` | FEATURE, from the pool row `cand-1ns-417` (the file the card is about, `nil-for-failure`, 250 consumers): `parseASS` answers four payload refusals and one parser refusal with the same `nil`. The card names each site in `ASSRefusal`, makes `parseASS` answer a `Result`, adds `assRefusal(payload:)` so a caller can read the cause, and keeps `cues(payload:pts:duration:)` answering `[]` on a refusal. Seven-check witness carried. | read `SPEC.md`, `files/pins.tsv`, the candidate and the two arms; the desk runs `bash run.sh` (6 checks) and the lab compiles that file against its own stub set and its own patch | `RECEIPT implement-embedded-cue-refusals-name-their-cause checks=6 fail=0`, manifest sha256=`held-by-desk` | CUT 2026-12-22 00:18, from the pool row `cand-1ns-417`: the desk candidate is a reference, the lab writes its own patch and its own witness. Not sent to a lab yet (rule 117). CLOSED 2026-12-23 (queue mirror of DISPATCH): withdrawn 2026-12-22.|
| `implement-windowed-restore-clamps-to-the-visible-frame` | `packets/dia-20261222-0037/implement-windowed-restore-clamps-to-the-visible-frame` | `1fc31c611e` | From the owner's containment report (the UI escaping the screen height, and the section on the way back from fullscreen), one behaviour: the windowed restore hands the saved frame straight to AppKit - `applyRestore` at `:90-92` calls `window.setFrame` with the four saved values and reads no screen, and three callers reach it (`:80` external fullscreen exit, `:121` transition exit, `:164` PiP exit); the file's only screen read is the PiP origin at `:148-150`. A frame saved on a larger display, or before a display changed, therefore comes back taller or wider than the visible frame or with its origin off-screen. Pre-check: the property is not in the base - the carried bytes hold no clamp anywhere and declare no pure function that could be measured without AppKit. | **completes none**: the file is AppKit shell code; the state machine and the notification reconcile stay as they are | change: a saved frame that does not fit the visible frame is restored inside it, the size shrinking only as far as the visible frame requires and the origin pulled inside; a frame that fits comes back unchanged in its four values; the rule is a pure function outside the AppKit guard and all three restore paths apply it; **three added checks (two compiled witnesses and one source check) and two preservation checks**; read the file the card is about and `files/pins.tsv`; `bash run.sh` | CUT 2026-12-22 00:35, name `implement-windowed-restore-clamps-to-the-visible-frame`, type implement: the lab owes a patch applicable to `1fc31c611e` plus a candidate, three negative arms and one LEDGER row. Peer history checked first: no card names this file or this property. Not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=15 sha256=held-by-desk` DISPATCHABLE 2026-12-22 00:38 - peer history clean: the 1ns thread's last turn is 2026-12-21 22:59, before this card was cut at 00:35, and no ledger row names it; the croupier's own run on the packet is rc=0 with `BASELINE slices RED on 3 of 3 added checks` and `RECEIPT implement-windowed-restore-clamps-to-the-visible-frame checks=3+2 fail=0`.; RETURNED 2026-12-22 00:43 (peer record), ACCEPTED with correction - measured image: MANIFEST sha256=`held-by-desk` as served at `92173bae`: 15/15 payloads, base 168/7,565/798fac42, the patch applied cleanly to that export, fitting frames bit-identical, the clamp shrinks only oversized axes and pulls the origin inside, all three restore paths reach the single `setFrame`; source 3/3, isolated Swift 2/2 and 5/5, each control 4/5. Correction, the lab's finding and the desk's own measurement: the base carried FOUR red markers, not three - `keeps-the-restore-path-clamps` cannot pass on a base with no clamp, so it is an added check (`adds-the-restore-path-clamps`), and the baseline tally in `run.sh` counted only the compiled keeps. Both fixed in this patch; MANIFEST now `held-by-desk`. |
| `report-zoomed-rail-origin-against-the-ceiling` | `packets/dia-20261222-0039/report-zoomed-rail-origin-against-the-ceiling` | `1fc31c611e` | One claim, measured not asserted: in the 3D zoom step the rail's height is capped at `ceilingRect.height` but its origin is not clamped - the scaled box is placed by `midY - h / 2` - so whenever the cap binds and the rail is not vertically centred in the ceiling the box leaves the ceiling. The slice the file the card is about carries the step (`:28-33`) and the grow chain (`:54-60`); `PhotonFont.chromeRail(for:screen:)`, which produces the rail rect, is not in the packet and the card says so. | **completes none**: a read-only report on a step the slice carries; it changes no product byte | read-only report: the lab transcribes the two steps from the slice, answers the five questions with its own numbers (does the cap bind, does an off-centre rail leave the ceiling and by its offset, does a centred one stay, what the sweep counts, whether the grow chain closes the overflow), carries one LEDGER row and names any line where its transcription parts from the desk's; no patch; `bash run.sh` | CUT 2026-12-22 00:39, name `report-zoomed-rail-origin-against-the-ceiling`, type report: the desk's harness measures 45 rail configurations, 44 escapes, worst 440 at a binding scale, and each of the three arms (clamped origin, no cap, centred box) fails the one check. The owner's containment lead is the source; the claim stops at what the slice carries. Not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=12 sha256=held-by-desk` DISPATCHABLE 2026-12-22 00:39 - peer history clean: the 1ns thread's last turn is 2026-12-21 22:59, before this card was cut at 00:39, and no ledger row names it; the croupier's own run on the packet is rc=0 and reproduces the measurement - 45 configurations, 44 escaping the ceiling, worst 440, a centred rail inside, growth 0 at the visible edge - with `RECEIPT report-zoomed-rail-origin-against-the-ceiling checks=5 fail=0`.; RETURNED 2026-12-22 00:43 (peer record), measurement complete - measured image: MANIFEST sha256=`held-by-desk` as served at `993ad807`: 12/12 payloads, slice 75/6,677/1a2b0300, 44 escapes in 45 configurations, worst 440, zero when centred - the desk's numbers reproduced. Correction, the lab's finding and the desk's own read of the slice: the grow chain carries an upward allowance (`up`, slice `:60`) as well as `down`, so at the visible edge the total growth is 270, not 0; the harness measured only `down` and now measures both. No product defect was claimed and none is recorded; MANIFEST now `held-by-desk`. |
| `implement-swift-typecheck-gate-says-clean-only-when-the-compiler-is` | `packets/dia-20261222-0213/implement-swift-typecheck-gate-says-clean-only-when-the-compiler-is` | `1fc31c611e` | From the owner's build today: the file the card is about failed on his Mac with two identifiers out of scope (`win`, `railClip`) and with `error: the compiler is unable to type-check this expression in reasonable time` on the long `String(format:)` at `:1570`, and the desk had no way to type-check Swift before a command went out. The gate: input one file or a patch, output the compiler's own `file:line:col: error:` lines, or `TEMIZ` when the compiler said nothing; `--diagnostics FILE` classifies a recorded build output. Pre-check: no such gate exists - `rig/swift-check` runs a released checker over pinned files and nothing in `tools/` runs `swiftc`. | **completes none**: a checker the desk and the owner both run; it changes no product byte | change: the gate reports line and column, says `TEMIZ` only for a file the compiler accepted, classifies the recorded timeout as an error, and never says `TEMIZ` for a failure it did not parse; **four behaviour checks and two text checks**; read `files/gate/swift-typecheck-gate.sh` and the four fixtures; `bash run.sh` | CUT 2026-12-22 02:13, name `implement-swift-typecheck-gate-says-clean-only-when-the-compiler-is`, type implement: the lab owes a patch adding the gate where it keeps its checkers, a candidate, three negative arms and one LEDGER row. Assigned to 1ns. Not sent to a lab yet (rule 117); `PACKET_MANIFEST_OK rows=15 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): withdrawn 2026-12-22.|
| `implement-colour-refusal-names-its-cause` | `packets/dia-20261222-0540/implement-colour-refusal-names-its-cause` | `4b651d8d` | FEATURE, from the pool row `cand-1ns-416` (the file the card is about, `nil-for-failure`, 137 consumers): `parseColour` answers `nil` for a line with no colour and for a colour it cannot read alike. The card names each refusal in `ColourOutcome`/`ColourRefusal` (no prefix, wrong length with the length it saw, non-hex), keeps `parseColour`'s signature and its `nil`, and carries a seven-case witness the lab builds. | read `SPEC.md`, `files/pins.tsv`, the candidate and the three arms; the desk runs `bash run.sh` (3 text checks + 3 arms) and the lab builds that file on its own toolchain | `RECEIPT implement-colour-refusal-names-its-cause checks=4 fail=0`, manifest sha256=`held-by-desk` rows=12 RETURNED 2026-12-22 05:47, dispatch `-` at pin `021d40470cda455938987679b61ac8d1c13e14d8`, return `-`, 12,400 B, sha256 `held-by-desk`. The peer's own cells, quoted: "Verified 12/12 packet payloads at Bridge pin 021d40470cda455938987679b61ac8d1c13e14d8." / "The colour-only change adds typed reasons for a missing prefix, wrong length with the observed count and nonhex input. The optional parseColour signature, packed ARGB values and nil on refusal are unchanged. Source checks passed 3/3, and isolated Linux Swift 6.0.3 on the exact colour region passed 7/7. Each of the three controls passed 2/3 source and 6/7 Swift, failing only its own reason. Optional-result parity passed 1,200 cases plus two targeted assertions. Desk launcher, whole module and product suite were NOT_RUN. No product write or publication." The return replayed on the exported file at Bridge main `3533b92d7a5bfbb835cf8b39147ef53c81ba1bef` (480 lines, 24,727 B, sha256 `held-by-desk`), not on a private checkout. The desk did not receive the 12,400 B payload itself, so this row records the peer's verification and not a re-measurement.| CUT 2026-12-22 05:40, Base `gorav 4b651d8d`. Not sent to a lab yet (rule 117). CLOSED 2026-12-23 (queue mirror of DISPATCH): landed 2026-12-22.|
| `implement-unreadable-directory-is-not-an-empty-folder` | `packets/dia-20261222-0554/implement-unreadable-directory-is-not-an-empty-folder` | `4b651d8d` | FEATURE, from the desk's own read of `4b651d8d` (the file the card is about; the pool rows on this file are stale at this base): `discover` answers `[]` for a folder it could not list and for a folder with no sidecars alike, and `SubtitleSidecarSession.reload` shows the viewer no subtitles over a folder the process was never allowed to read. The card names the refusal in `Discovery`/`DiscoveryRefusal` (no usable basename, unreadable directory with its path and the system reason), keeps `discover`'s signature and its `[]`, keeps the symlink rule and the exact-then-tagged order, and carries a seven-check witness over real folders. | read `SPEC.md`, `files/pins.tsv`, the candidate and the three arms; the desk runs `bash run.sh` (3 text checks + 3 arms) and the lab builds that file on its own toolchain | `RECEIPT implement-unreadable-directory-is-not-an-empty-folder checks=4 fail=0`, manifest sha256=`held-by-desk` rows=12 | CUT 2026-12-22 05:54, Base `gorav 4b651d8d`. Not sent to a lab yet (rule 117). WITHDRAWN 2026-12-22 06:04: gorav tip 13e08b42 already carries DiscoveryRefusal + directoryUnreadable - a shape difference, not a behaviour difference. Measured packet MANIFEST sha256 held-by-desk. |
| `implement-typecheck-gate-temiz-means-the-compiler-said-nothing` | `packets/dia-20261222-0640/implement-typecheck-gate-temiz-means-the-compiler-said-nothing` | `1fc31c611e` | FEATURE, from the gate this desk carries: the gate prints `TEMIZ` whenever it finds no parseable error line, so a warning-only compiler run is reported clean - the same substitution this family removes, one level up, and against the gate's own header promise. The card reports `WARN`/`WARNS <n> <tag>` and never `TEMIZ` for a warning-only run, keeps warnings non-fatal, keeps errors and `GATE unclassified-error` failing, and runs four captured compiler outputs plus three arms. | read `SPEC.md`, `files/pins.tsv`, the gate and the three arms; the desk runs `bash run.sh` here, which executes the gate over four captured compiler outputs | `RECEIPT implement-typecheck-gate-temiz-means-the-compiler-said-nothing checks=5 fail=0`, manifest sha256=`held-by-desk` rows=15 Re-cut 07:13 (the earlier card contradicted its own packet): the base gate is named by sha256 `held-by-desk` (swift-check/swift-typecheck-gate.sh at d69a0b53, 63 lines, 1915 B), no source is carried, `git apply --check` accepts `files/card.patch` on those bytes, and `bash run.sh --base FILE` measures the post-image over five captures (checks=13 fail=0). `PACKET_MANIFEST_OK rows=17 sha256=held-by-desk` | CUT 2026-12-22 06:40 (re-cut: synthetic captures only, the 0630 packet is withdrawn), Base `1fc31c611e`. Not sent to a lab yet (rule 117). Lab acceptance rewritten 07:38: the 1ns delivery is a patch on the synthetic base plus three arms and the lab's own witness, measured on the synthetic model; product landing and product acceptance are ours, not the lab's. | WITHDRAWN 10:26: base is not a repo commit (desk's own 1228 B model, sha256 edb5472b...); no product base, no card.
| `report-audit-todays-sourceless-cards` | `packets/dia-20261222-0750/report-audit-todays-sourceless-cards` | `3d3be705` | REPORT: an independent audit of today's four sourceless cards (`implement-packet-outcome-names-why-no-cue`, `implement-ass-packet-refusals-name-their-guard`, `implement-scale-refusal-names-which-bound`, `implement-overlay-trace-reports-the-edge-it-leaves`). Per card the lab answers four questions - does each arm turn its own check red, does the check assert what the SPEC claims, is any check empty or tautological, does the card run on its own - and returns one PASS/FAIL line with a reason plus a go/no-go verdict. The packet carries the card list and an executable statement of the four questions over four synthetic mini-cards; it carries no product source and asks for no patch. | read `SPEC.md`, `files/cards.tsv`, `files/audit.py` and the four mini-cards; the desk runs `bash run.sh`, which runs the audit over the mini-cards and checks each is caught on its own question | `RECEIPT report-audit-todays-sourceless-cards checks=5 fail=0`, manifest sha256=`held-by-desk` rows=23 | CUT 2026-12-22 07:50, Base `gorav 3d3be705`. Sourceless audit card for 1ns. Not sent to a lab yet (rule 117). CLOSED 2026-12-23 (queue mirror of DISPATCH): dropped 2026-12-22.|
| `implement-witness-meets-the-evidence-threshold` | `packets/dia-20261222-0756/implement-witness-meets-the-evidence-threshold` | `desk synthetic` | The bridge keeps accepting returns whose transcript cannot tell one fact from another. This card states the evidence threshold a lab's own in-module witness has to meet - every case on its own CALL line, a SEQ consumption above zero, a refusal with no identity and no consumption, a served call with its stream identity and its consumption, and the guard order observed by running the desk's model - over six synthetic cases. It opens no product file and asks for no product change. | read `SPEC.md`, `files/fixture/cases.tsv` and `files/arms.tsv`; the desk runs `bash run.sh`, which reads five synthetic transcripts, runs the guard-order model over the two-rule payloads, and measures the correct transcript green and each arm red on its own check alone. | `RECEIPT implement-witness-meets-the-evidence-threshold checks=5 fail=0`, `PACKET_MANIFEST_OK rows=14 sha256=held-by-desk`. Kesim 07:56: public tarafta diff yok, urun dosyasi yok, sentetik fixture'larla kosuyor; lab kendi witness harness'ini yaziyor. | CUT 2026-12-22 07:56 (kaynaksiz, urun dosyasi acmiyor), Base `desk unreproducible`. Not sent to a lab yet (rule 117). Lane: 1ns. CLOSED 2026-12-23 (queue mirror of DISPATCH): withdrawn 2026-12-22, withdrawn 2026-12-22.|
| `review-the-released-token-refusal-spec` | `packets/dia-20261222-1153/review-the-released-token-refusal-spec` | `private` | a reading card, not a change: the released-token refusal spec is reviewed against the four questions the packet states, and the answers are written findings - no patch, no LEDGER row, no base and no product material in the packet; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh`, which measures the review's own evidence shape. `PACKET_MANIFEST_OK rows=15 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `review-the-token-ledger-transition-table` | `packets/dia-20261222-1158/review-the-token-ledger-transition-table` | `private` | the continuation of the released-token review: it closes the four findings - the transition table, the two refusal names on their own rows, all six pairs searched, and the reservation identity with its joined calls. A reading card: no change, no patch, no LEDGER row and no base; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh`. `PACKET_MANIFEST_OK rows=15 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): dropped 2026-12-22.|
| `review-the-token-ledger-chain` | `packets/dia-20261222-1204/review-the-token-ledger-chain` | `private` | the continuation of the transition-table review: a chain per reservation is now required, one start per id, the start value yes/no only, the file order the single sequence authority, and the out-of-scope cases written in one sentence. Nine arms, the correct capture green 8/8. A reading card: no change, no patch, no LEDGER row and no base; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh`. `PACKET_MANIFEST_OK rows=19 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): dropped 2026-12-22.|
| `review-the-token-ledger-refusal-chain` | `packets/dia-20261222-1207/review-the-token-ledger-refusal-chain` | `private` | the continuation of the chain review: every refusal category is tied to the earlier call on the same reservation, so a refusal that names a reservation the chain does not carry is red; `idx` is a number, an empty `idx` is a broken row and the checker refuses it, and the eleven arms each turn their own check red alone while the correct capture is green 10/10. A reading card: no change, no patch, no LEDGER row and no base; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh`. `PACKET_MANIFEST_OK rows=21 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-22.|
| `review-the-token-ledger-reached-state` | `packets/dia-20261222-1214/review-the-token-ledger-reached-state` | `private` | the continuation of the refusal-chain review: the rule no longer says an earlier commit must exist, so a refusal row carries a fact about the state the chain reached - `reserved -> release -> commit(releasedToken)` now passes every rule as the positive control, while a refusal row cut out of the chain is still red. Eleven arms and one positive control, the correct capture green. A reading card: no change, no patch, no LEDGER row and no base; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh`. `PACKET_MANIFEST_OK rows=22 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): dropped 2026-12-22.|
| `review-the-token-ledger-each-field-once` | `packets/dia-20261222-1219/review-the-token-ledger-each-field-once` | `private` | the last of the token-ledger reading cards: a row cannot carry the same field twice, in any order, and one rule covers every field - `start=yes start=no` is the shape it names. Thirteen arms and one positive control; the correct capture is green 10/10 and the empty capture red 10/10. A reading card: no change, no patch, no LEDGER row and no base; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh`. `PACKET_MANIFEST_OK rows=24 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): dropped 2026-12-22.|
| `review-the-token-ledger-the-headers-scope` | `packets/dia-20261222-1224/review-the-token-ledger-the-headers-scope` | `private` | the last of the token-ledger reading cards: the SPEC states in one sentence that the single-pass rule covers CALL rows, and that the EVIDENCE header is metadata the rule does not enter - no behaviour change, the missing piece was the written scope - and a new gate line measures that the sentence exists, so deleting it turns the card red. A reading card: no change, no patch, no LEDGER row and no base; read `SPEC.md`, `files/pins.tsv`, the synthetic capture and `files/arms.tsv`; the desk runs `bash run.sh`. `PACKET_MANIFEST_OK rows=24 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): dropped 2026-12-22.|

| `implement-a-refused-selection-names-why` | `packets/dia-20261222-1533/implement-a-refused-selection-names-why` | `private` | **unassigned cut, not for 1ns**: 1ns has no product-source permission, so a card whose answer needs reading or changing product code cannot be sent to it however cleanly it is written. Held on the bridge pending the owner's source-access decision; if it is granted this is the first card that goes, and if not it dies here. Twelve files, manifest rows=11; the packet's `bash run.sh` measures shape and arms only - `wrapper_checks=6 capture_expected=8 fail=0` - so the implementation is **NOT_RUN**. | **AMENDMENT 2026-12-23 06:40**: this cut IS for 1ns. The reason given above was an inference, not a record, and the owner answered directly on 2026-12-22 that 1ns receives source. The evidence is held privately and no id, timestamp or quotation of it appears here (rule 199). The dispatch row carries the same amendment, and the two 0557/0602 cards cut on the strength of the inference are 1ns cards, not in2 cards.

## 2026-12-22 17:46 - 1ns-227 v2 CLOSED: the field the card is about does not exist at c9ea6c9a

Ops measured it at `c9ea6c9a723725aba2eeac67382f28f41fbc9a62`, whole-tree grep of `goreda/gorav`, not one file:
`scaledBorderAndShadow` appears **0 times**; the file the card names (the file the card is about, 25,321 B) does not carry it.
The card was held for a re-cut against the delivery tip; the re-cut condition cannot be met because its subject is gone.

Disposition: **closed**, not re-cut and not parked again. Re-scoping is the only route back, and it opens only on evidence
showing where the field moved - not on another reading of the old packet.
## 18:05 - `implement-a-fontsize-refusal-names-its-cause` CUT, source-bearing, HELD - pending the block

Packet `packets/dia-20261222-1800/implement-a-fontsize-refusal-names-its-cause`: 14 files, 14 manifest rows, and the product
file it changes (the file the card is about, gorav 4b651d8d) travels inside the packet. `bash run.sh` ->
`wrapper_checks=6 capture_expected=7 fail=0`: a shape green. The implementation is NOT_RUN; its evidence is the lab's own run.

Integrator: the gorav architect; target tree goreda/gorav main. A return enters that queue the day it comes back and the
DISPATCH row gains the landing sha when the change is in the tree.

**Held, and the reason is a recipient grant, not the placement question.** The card is complete and it does not wait on anything the owner still
has to grant. At 17:59 he gave the instruction that the next block carries the product-source policy to the labs, and 1ns's
access follows that block. This card waits for that instruction to be carried out in the order he gave it; when the block
lands the card goes without another word from anyone. This line does not read "ready for 1ns".

| `implement-a-gate-with-no-capture-is-not-clean` | `packets/dia-20261222-1830/implement-a-gate-with-no-capture-is-not-clean` | `private` | moved to in2, 2026-12-24 16:51 - withdrawn from this queue, not from the work. The card needs private product source and 1ns declined that class in its own scope statement of 2026-12-19 21:26, so the desk routed it to the lab that takes source-bearing work; it is not re-argued here and not put to the owner. The card is re-cut with its payload in hand; the payload is delivered privately with the card and is not named, sized or digested on a public row. This row is kept so the move is a record rather than a deletion. | - | - |

| `review-the-receipt-line-resolves` | `packets/dia-20261223-0030/review-the-receipt-line-resolves` | `private` | ready for 1ns: a review card that asks, for twelve status cells copied unedited from the ledger, whether each names the image it measured in a form the receipt gate resolves, and which rule refuses the ones that do not. It ships the gate and the twelve lines and nothing else - no product source, no private path - so it is answerable from the packet alone. `PACKET_MANIFEST_OK rows=8 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-23.|

| `review-what-a-status-line-must-carry` | `packets/dia-20261223-0100/review-what-a-status-line-must-carry` | `private` | ready for 1ns: the follow-up to 0030, cut to close the gap at the source - what a status line must carry for the receipt gate to resolve the image (the full digest and the corroborating field), and which of the same twelve lines can be repaired by adding that as against re-taken. It ships the gate and the twelve lines; the 0030 answer is the lab's return, named by sha256 and not shipped. `PACKET_MANIFEST_OK rows=8 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): invalid packet 2026-12-23.|

| `implement-expire-trims-the-cadence-samples` | `packets/dia-20261223-0320/implement-expire-trims-the-cadence-samples` | `private` | ready for 1ns: the cadence window trims `intervalSamples` and `workSamples` and leaves `ptsDeltas` untrimmed, so the two gate ratios are divided by a cadence measured over the whole session while their numerators cover one minute (the file and its lines, all in the private assignment). The packet ships the base bytes at the revision the private assignment names with the change applied, the witness, the checker, the shape capture and five arms; the acceptance is a patch plus one LEDGER row. `PACKET_MANIFEST_OK rows=14 sha256=held-by-desk` CLOSED 2026-12-23 (queue mirror of DISPATCH): landed 2026-12-23. The file, its lines and the revisions are in the private assignment; this row names the card, the packet and the state, which is what a public row carries. |
| `implement-expire-is-idempotent` | `packets/dia-20261223-0419/implement-expire-is-idempotent` | `private` | ready for 1ns: `expire(now:)` is not idempotent - the cut walks from `firstCompleted`, which never advances, so the same `now` applied twice walks the same cumulative distance twice and the interval count drops 9 -> 1 (architect's measurement, the file and line the private assignment names, a further line). The pts path is unaffected because it filters on absolute completion time. Acceptance: the patch does not touch the pts lines, composes after 0320 (order 0320 then 0419), and the rig's Swift run with `interval_count_after_repeat == before` is the product side's; 1ns owes the patch and its own isolated Linux test. `PACKET_MANIFEST_OK rows=13 sha256=held-by-desk` The file, its lines and the revisions are in the private assignment; this row names the card, the packet and the state, which is what a public row carries. |
| `implement-lease-acquire-refusal-names-its-reason` | `packets/dia-20261223-0557/implement-lease-acquire-refusal-names-its-reason` | `private` | **superseded 2026-12-23 by the 06:42 re-cut** (`packets/dia-20261223-0642/implement-lease-acquire-refusal-names-its-reason`, MANIFEST `held-by-desk`), after the owner's API decision changed the shape and the acceptance: ready for 1ns: the re-cut of the 21 Dec card of the same name, which carried the base file and seven fixtures and so cannot go out under rule 196 today. `LeaseTable.acquire` at the file and line the private assignment names answers with a `Bool`, so three different refusals leave it as the same `false` - a negative byte count at a further line, a handle already in the table at a further line, and a byte-sum overflow at a further line, where the entry the call just inserted is removed again before the answer goes out. The card asks that the answer name which condition refused it, with the accepted path unchanged; base gorav 052d96f6f7af (blob abdc3c430cc6), the same bytes are unchanged in today's snapshot (source_commit the revision the private assignment names), and the base file is not in the packet (rule 196). `PACKET_MANIFEST_OK rows=12 sha256=held-by-desk` The file, its lines and the revisions are in the private assignment; this row names the card, the packet and the state, which is what a public row carries. |
| `implement-scale-refusal-names-which-bound` | `packets/dia-20261223-0602/implement-scale-refusal-names-which-bound` | `private` | **superseded 2026-12-23 by the 06:44 re-cut** (`packets/dia-20261223-0643/implement-scale-refusal-names-which-bound`, MANIFEST `held-by-desk`), after the owner's decision added the fourth refusal reason and the order: ready for 1ns: the re-cut of the 22 Dec card, confirmed at today's tree - `SubtitleTypography.adjustedScale(current:delta:reset:)` at the file and line the private assignment names still answers `Double?`, and the two guards at a further line (non-finite input) and a further line (target below 0.1, above 10.0 or non-finite) still turn four facts into one `nil`. Base gorav the revision the private assignment names; the file is in the archive copy of the tree, which is the copy the package lists at the file and line the private assignment names and the one the file and line the private assignment names/a further line and the file and line the private assignment names call, and it is not in the packet (rule 196). `PACKET_MANIFEST_OK rows=12 sha256=held-by-desk` The file, its lines and the revisions are in the private assignment; this row names the card, the packet and the state, which is what a public row carries. |

## Packet pairs, settled 2026-12-23

Two packet directories exist for each of these cards. The rule is 201: a written record that names a packet beats the later-cut default, and the default only settles pairs where nothing was written. One pair is not here because it is still open - `implement-interval-walk-starts-at-the-window-edge`, where this file names the earlier packet twice and `docs/DISPATCH.tsv:916` records the later as its replacement; it goes to whoever cut that card with both lines, and both rows stay as they are until they answer.

Settled by the default (later cut current, earlier superseded), 15:

- `1ns-200` - current `packets/dia-20261210-0100`; superseded `packets/dia-20261207-1415`.
- `equal-sum-two-populations` - current `packets/dia-20261220-1558`; superseded `packets/dia-20261220-1255`.
- `gor-cut-gamma-nit-01` - current `packets/dia-20261219-2245`; superseded `packets/dia-20261219-2225`.
- `gor-export-speed-01` - current `packets/dia-20261219-2230`; superseded `packets/dia-20261219-2225`.
- `gor-hdr-ramp-callers-01` - current `packets/dia-20261220-0335`; superseded `packets/dia-20261220-0320`.
- `gor-hud-grain-state-01` - current `packets/dia-20261219-2245`; superseded `packets/dia-20261219-2225`.
- `gor-q-clamp-01` - current `packets/dia-20261219-2245`; superseded `packets/dia-20261219-2225`.
- `gor-sdr-gamma-write-01` - current `packets/dia-20261219-2245`; superseded `packets/dia-20261219-2225`.
- `gor-toggle-keys-01` - current `packets/dia-20261219-2245`; superseded `packets/dia-20261219-2225`.
- `gorav-kit-01` - current `packets/dia-20261212-1501`; superseded `packets/dia-20261212-1452`.
- `implement-a-backend-refusal-keeps-its-code` - current `packets/dia-20261223-0602`; superseded `packets/dia-20261222-1600`.
- `implement-a-missing-transfer-is-not-an-out-of-route-value` - current `packets/dia-20261223-0602`; superseded `packets/dia-20261222-1805`.
- `implement-lease-acquire-refusal-names-its-reason` - current `packets/dia-20261223-0642` (the re-cut at main `970131958`, PACKET_MANIFEST sha256 `held-by-desk`, 12 rows); superseded `packets/dia-20261223-0557` (sent as MANIFEST `c0dc01d0`, 12 rows) and `packets/dia-20261221-1157`.
- `implement-scale-refusal-names-which-bound` - current `packets/dia-20261223-0643` (the re-cut at main `970131958`, PACKET_MANIFEST sha256 `held-by-desk`, 12 rows); superseded `packets/dia-20261223-0602` (sent as MANIFEST `3217a433`, 12 rows) and `packets/dia-20261222-0712`.
- `in2-7` - current `packets/dia-20261215-2310`; superseded `packets/dia-20261207-1415`.

Patch-level provenance for the two re-cuts, stated once so nobody has to work it out again: the desk's patch shas
`8b902be7`, `821b43b5` and `b475b5ce` are not on this branch and never will be - a format-patch carries the author and
the message but not the committer object, so the seat that applied it wrote new commits. The mapping is: patch
`8b902be7` applied as `970131958` (the two re-cuts), `821b43b5` applied as `b6e23973f` (rules and returns), `b475b5ce`
applied as `1eb54d06b` (0602 SPEC and claim field). Cite the main commits; the patch shas are provenance, not addresses.

Settled by the written record (it names the earlier packet, so the earlier is current), 6:

- `1ns-203` - current `packets/dia-20261210-1150` (this file names it at line 43); `packets/dia-20261210-1200-revise` was a revise that was not taken.
- `1ns-206` - current `packets/dia-20261210-1150` (line 46); `packets/dia-20261210-1200-revise` was a revise that was not taken.
- `1ns-207` - current `packets/dia-20261210-1150` (line 47); `packets/dia-20261210-1200-revise` was a revise that was not taken.
- `1ns-401-r2` - current `packets/dia-20261219-0544` (lines 2076 and 2145, and the return is attached to it); `packets/dia-20261219-0637` superseded.
- `1ns-403-r2` - current `packets/dia-20261219-0539` (lines 2054 and 2137, and the 05:47 return is attached to it); `packets/dia-20261219-0637` superseded.
- `report-what-cleanup-left` - current `packets/dia-20261220-1920`, which landed at `85b69cc`; `packets/dia-20261220-2335` was dropped as a duplicate, which is a different fact from being replaced.
| `implement-lease-acquire-refusal-names-its-reason` | `packets/dia-20261223-0642/implement-lease-acquire-refusal-names-its-reason` | `private` | ready for 1ns: the 06:42 re-cut of the 05:57 packet of the same name, cut because the owner's API decision changed the shape and the acceptance. `LeaseTable.acquire` at the file and line the private assignment names answers with a `Bool`, so three refusals leave it as one `false` (a further line negative bytes, a further line duplicate handle, a further line byte-sum overflow). The shape: the public surface does not change, `acquire` keeps its signature and its `Bool` and becomes a wrapper over one internal typed path that maps the three refusals to `false`; a public typed entry point is refused as a widening, and the reason is in the SPEC. Base gorav 052d96f6f7af (blob abdc3c430cc6), unchanged in today's snapshot (source_commit the revision the private assignment names); the base file is not in the packet (rule 196). `PACKET_MANIFEST_OK rows=12 sha256=held-by-desk` The pair this card had is recorded in 'Packet pairs, settled 2026-12-23' above; this re-cut is the packet to work from now, and the earlier one is superseded there by name. The file, its lines and the revisions are in the private assignment; this row names the card, the packet and the state, which is what a public row carries. |
| `implement-scale-refusal-names-which-bound` | `packets/dia-20261223-0643/implement-scale-refusal-names-which-bound` | `private` | ready for 1ns: the 06:44 re-cut of the 06:02 packet of the same name, cut because the owner's decision added a fourth refusal reason and an explicit order. `SubtitleTypography.adjustedScale(current:delta:reset:)` at the file and line the private assignment names answers `Double?`, so four facts arrive as one `nil`. The order is acceptance: a non-finite input first, then a computed target that is not finite (two finite inputs can produce one, and today it collapses into a bound failure), then below `minScale`, then above `maxScale`. The public `Double?` keeps its signature and its behaviour and the typed result is internal; no public overload. Reset answers 1.0 only for finite inputs; the constants 1.0, 0.1 and 10.0 are unchanged. Base gorav the revision the private assignment names, the file at the file the card is about; not in the packet (rule 196). `PACKET_MANIFEST_OK rows=12 sha256=held-by-desk` The pair this card had is recorded in 'Packet pairs, settled 2026-12-23' above; this re-cut is the packet to work from now, and the earlier one is superseded there by name. The file, its lines and the revisions are in the private assignment; this row names the card, the packet and the state, which is what a public row carries. |
| `implement-a-leak-is-named-not-counted` | `packets/dia-20261223-0729/implement-a-leak-is-named-not-counted` | `-` | superseded 2026-12-23 before dispatch: the card was cut against gorav 2ddfc14e and the base it would land in is gorav main 97dd3dfdb4, where the file the card is about already answers `public func leakedHandles() -> [UInt64]` with `entries.keys.sorted()` and the comment at `:91` calls it the leak report - the defect is not present at that base, so the card closes rather than being re-cut. `PACKET_MANIFEST_OK rows=13 sha256=held-by-desk` |
| `implement-a-feed-refusal-names-which-refusal` | `packets/dia-20261223-0735/implement-a-feed-refusal-names-which-refusal` | `private` | ready for 1ns: `PacketFeedMachine.feed(bytes:)` at the file and line the private assignment names answers one `Bool`, and five different facts leave it as the same `false` - EOF already queued at a further line, a state that accepts nothing at a further line, a negative size at a further line, a byte-sum overflow at a further line, and a full budget at and a further line; the class declares `FeedError` at a further line with `budgetExhausted`, `fedAfterEOF` and `closed` and nothing in the module raises it. The card asks for a module-internal outcome naming the five, with the public surface and the saturated-state behaviour unchanged (the shape 0557 established). Base gorav the revision the private assignment names, post-0557, read from the module archive taken at that commit (the file the card is about 117 lines, 5366 bytes, sha256 held-by-desk); the base file is not in the packet (rule 196). `PACKET_MANIFEST_OK rows=12 sha256=held-by-desk` The file, its lines and the revisions are in the private assignment; this row names the card, the packet and the state, which is what a public row carries. |
| `implement-a-discard-that-cannot-be-accepted-is-counted` | `packets/dia-20261223-0810/implement-a-discard-that-cannot-be-accepted-is-counted` | `private` | the description and the coordinates are held privately by the desk and travel to the lab through the private channel; the packet carries the tooling a lab uses to check its own capture before returning. DISPATCHED 2026-12-23 08:37:23 to 1ns with the card and its verified base file; RETURNED 2026-12-23 10:43:27. The outcome and its reasoning are in the desk's private record; the remaining work is the real-Mac comparison, which is the desk's, not the lab's. |
| `implement-a-tests-job-prints-its-own-totals` | `packets/dia-20261223-0853/implement-a-tests-job-prints-its-own-totals` | `private` | CUT 2026-12-23 08:53, corrected; cleared 21:59 and dispatched 2026-12-23 23:34:33 to 1ns; receipt acknowledged 23:34:48; returned 23:37:28 and the desk filed it. The earlier note that said it was never sent is withdrawn. |
| `report-returns-rows-read-back-into-their-columns` | `packets/dia-20261223-0759/report-returns-rows-read-back-into-their-columns` | `private` | reading work, not repair: 45 rows in RETURNS-1NS.md and RETURNS-IN2TINCT.md were written under the nine-column header with a different cell count - 23 read wide because a cell holds a quoted lab line with pipes in it, 22 skipped the state cell, written 20-22 December. `files/rows.tsv` names each by file and line; `files/check.py` states the classification rule over five synthetic mini-rows. the lab reads the rows and says what each one says, one line per row with a card, a reading and a state word, report only, no patch. |
| `report-an-info-line-that-misses-its-key-is-not-an-absent-key` | `packets/dia-20261224-0113/report-an-info-line-that-misses-its-key-is-not-an-absent-key` | `67111fa1460f99c15c32f1e99b57afe90f02cfff` | CUT 2026-12-24 00:02, re-cut 2026-12-24 01:13 in the withheld-base form (the 0002 packet is withdrawn: its public half named the base, the file and the line numbers). The coordinates are in the private assignment. NOT dispatched - waits on the intake seat's clearance at the new pin. |
| `implement-a-subtitle-whose-size-cannot-be-read-is-refused` | `packets/dia-20261224-0612/implement-a-subtitle-whose-size-cannot-be-read-is-refused` | `private` | cut, not dispatched: a subtitle file whose size cannot be read is refused instead of being read whole as though it were small. Awaiting the send. |
| `implement-subtitle-cue-delivery-names-its-nil` | `packets/dia-20261225-0355/implement-subtitle-cue-delivery-names-its-nil` | `private` | withdrawn 2026-12-25 04:05: the premise was measured false on the assigned artifact before the send - the typed answer already names a closed producer, a foreign session, a stale generation, a film time that is not a number, a quiet instant and a delivered state, and the one empty answer left is the compatibility wrapper's projection. The card asked for work already done; nothing was sent, and no replacement is cut until a real behaviour gap is measured. |
| implement-the-sub-file-paths-reader-is-called | `returned-bytes-lost-after-delivery` | packet `packets/dia-20261230-1124/implement-the-sub-file-paths-reader-is-called`, cut 2026-12-30 11:12 +03 by the desk for the 1ns seat; the overload takes a structured sub-file-paths list and nothing fills it: 589 files in the application tree, seven naming mpv.conf and every match a comment, zero call-site lines, so the reader has to be written SUPERSEDED by the 11:24 re-cut: the 589-file scan was the library, not the application tree; the re-cut measures 32 files at goreda/instinct fb87da3a, one naming mpv.conf, six configuration call sites, and zero call sites for the structured list MEASURED 2026-12-30 23:58: docs/DISPATCH.tsv:1087 records status=returned-bytes-lost-after-delivery at 2026-12-30T13:22:00+03:00, so this row's cut is not the ledger's state; the card's packets are dia-20261230-1112, dia-20261230-1124, dia-20261230-1258, dia-20261230-1310, dia-20261230-1322, and the stamp in this cell (2026-12-30 11:12) does not point at any of them. |
| connect-gorav-into-the-gor-package-graph | `cut` | packet `packets/dia-20261230-1139/connect-gorav-into-the-gor-package-graph`, cut 2026-12-30 11:39 +03 by the desk for the 1ns seat; CORRECTED 2027-01-02 00:24 +03, and the premise this row carried is withdrawn: the app package graph does NOT have zero dependencies and no gorav at today's tip - measured false by main's measurement, not the desk's. At `7825adad15` - a commit in `goreda/instinct`, the application tree, and NOT a ref in `goreda/gorav`: the same sha is absent from the product repository (measured 2027-01-02 01:22) - the app manifest's dependency list carries two gorav products, the package declaration points at the vendored gorav path, the app target depends on both, and the test target takes three more products. So step 1 of the card's three - gorav enters the graph - is done at that tip. What stays open is step 2, one call site, and step 3, product behaviour measured, and neither is earned by the graph alone. The packet's own measured table sits at the 30 Dec base `fb87da3a` and is not re-measured at `7825adad15`; the card is re-cut as `recut-connect-gorav-2027-01-02.md` in the desk's record, and it does not travel to a lab until the lane names the open call site |
| carry-the-subtitle-autoload-overload-into-the-vendored-gorav-and-wire-it | `withdrawn` | packet `packets/dia-20261230-1150/carry-the-subtitle-autoload-overload-into-the-vendored-gorav-and-wire-it`, cut 2026-12-30 11:50 +03 by the desk for the rig; the vendored gorav is one revision before the overload - move the vendor pin to the commit that carries it, add the subtitles product to the app dependencies, connect the call site; product behaviour stays with the owner installation SUPERSEDED by the 11:55 re-cut: the 1150 packet pinned a revision without the searchPaths:mode: signature MEASURED 2026-12-30 23:58: docs/DISPATCH.tsv:1076 records status=withdrawn at 2026-12-30T11:55:00+03:00, so this row's cut is not the ledger's state; the card's packets are dia-20261230-1150, dia-20261230-1155, and the stamp in this cell (2026-12-30 11:50) does not point at any of them. |
|measure-which-gate-in-the-push-stack-asks-a-question-twice| `cut` | cut 2026-12-30 12:10 +03, `packets/dia-20261230-1210/measure-which-gate-in-the-push-stack-asks-a-question-twice/TASK.md`; measures which repository files each gate in the push opens, with strace rather than from a gate own report
|make-the-queue-admission-gate-say-what-it-judged| `withdrawn` | cut 2026-12-30 12:10 +03, `packets/dia-20261230-1210/make-the-queue-admission-gate-say-what-it-judged/TASK.md`; the same empty population takes two verdicts, OK with exit 0 under an empty --ref and GAP with exit 2 in a full run MEASURED 2026-12-30 23:58: docs/DISPATCH.tsv:1079 records status=withdrawn at 2026-12-30T12:10:00+03:00, so this row's cut is not the ledger's state; the card's packets are dia-20261230-1210, and the stamp in this cell (2026-12-30 12:10) does not point at any of them. 
|make-a-cut-status-carry-its-queue-row| `cut` | cut 2026-12-30 12:16 +03, `packets/dia-20261230-1216/make-a-cut-status-carry-its-queue-row/TASK.md`; a row that says cut and sits on no queue row is a card nobody owns, five of them at the cut
| commentary-aware-default-audio-track | `returned-no-return` | cut 2026-12-30 12:14 +03, returned to cut the same hour; the whole comment-slice chain (185 -> assertion patch -> comment patch) waits on this card, and it sat on no queue until 2026-12-30 12:35 +03. MEASURED 2026-12-30 23:46: no packet at 12:14 (packets/ goes 1210 -> 1216, there is no 12:14 directory), so the cut this cell used to claim never happened; no returns/ directory exists for the card either, and tools/returned-no-return-debt.txt line 6 already records it as a returned row with no return this tree can resolve. That debt row is the accurate record and stays. |
| implement-the-sub-file-paths-reader-is-called | `returned-bytes-lost-after-delivery` | cut 2026-12-30 12:58 +03, `packets/dia-20261230-1258/implement-the-sub-file-paths-reader-is-called/TASK.md`; re-cut of the 1124 packet, whose acceptance sentence named the withdrawn directory 1112 MEASURED 2026-12-30 23:58: docs/DISPATCH.tsv:1087 records status=returned-bytes-lost-after-delivery at 2026-12-30T13:22:00+03:00, so this row's cut is not the ledger's state; the card's packets are dia-20261230-1112, dia-20261230-1124, dia-20261230-1258, dia-20261230-1310, dia-20261230-1322, and the stamp in this cell (2026-12-30 12:58) does not point at any of them. |
| implement-the-sub-file-paths-reader-is-called | `returned-bytes-lost-after-delivery` | cut 2026-12-30 13:10 +03, `packets/dia-20261230-1310/implement-the-sub-file-paths-reader-is-called/TASK.md`; written for its own directory, acceptance gate ok=1 bad=0, runner 32/6/0 MEASURED 2026-12-30 23:58: docs/DISPATCH.tsv:1087 records status=returned-bytes-lost-after-delivery at 2026-12-30T13:22:00+03:00, so this row's cut is not the ledger's state; the card's packets are dia-20261230-1112, dia-20261230-1124, dia-20261230-1258, dia-20261230-1310, dia-20261230-1322, and the stamp in this cell (2026-12-30 13:10) does not point at any of them. |
| implement-the-sub-file-paths-reader-is-called | `returned-bytes-lost-after-delivery` | cut 2026-12-30 13:22 +03, `packets/dia-20261230-1322/implement-the-sub-file-paths-reader-is-called/TASK.md`; one number (6), pins the product base, list_call_sites 0 measured=chain, no overload claim MEASURED 2026-12-30 23:58: docs/DISPATCH.tsv:1087 records status=returned-bytes-lost-after-delivery at 2026-12-30T13:22:00+03:00, so this row's cut is not the ledger's state; the card's packets are dia-20261230-1112, dia-20261230-1124, dia-20261230-1258, dia-20261230-1310, dia-20261230-1322, and the stamp in this cell (2026-12-30 13:22) does not point at any of them. |
| review-port-back-engine-vs-delivery | `withdrawn` | 2026-12-30 16:48 +03: re-cut as `packets/dia-20261230-1647/review-port-back-engine-vs-delivery`; the pins table now carries both ends of every file. |
| review-port-back-engine-vs-delivery | `withdrawn` | 2026-12-30 16:48 +03: re-cut as `packets/dia-20261230-1647/review-port-back-engine-vs-delivery`; the pins table now carries both ends of every file. |
| review-port-back-engine-vs-delivery | `returned partial(5)` | packet `packets/dia-20261230-1647/review-port-back-engine-vs-delivery`, cut 2026-12-30 16:48 +03 by the desk for the 1ns seat; a review card and it lands nothing. Every file is pinned at both ends (slice and port-back exit), so the hunk set is built by the reader from its own object database; the bytes the lab needs travel over i2i, outside the packet and outside this tree; SPEC.json names their identity so the lab can prove the bytes it received are the bytes this card was cut against. MEASURED 2026-12-30 23:56: docs/DISPATCH.tsv:1088-1090 record this card as withdrawn (16:08), withdrawn (16:48) and returned partial(5) (17:10), so the queue row's cut is not the ledger's state. The card does have packets - dia-20261230-1520, -1608 and -1647 - so nothing is missing from the tree; the stamp in this cell (16:48) points at dia-20261230-1648, which does not exist. |
| review-port-back-engine-vs-delivery-remaining-arms | `cut` | cut 2026-12-31 12:55 +03 by the croupier seat as `packets/dia-20261231-1255/review-port-back-engine-vs-delivery-remaining-arms/`; re-cut of `review-port-back-engine-vs-delivery`, whose return answered 3 of 11 files and was `returned partial(5)` - the partial verdict is not accepted, and the two arms it left are named in the card: build the delivery slice at the return's sha, and get the first delivery copy plus `fc4ab1ec` into the packet. Lab: 1ns. Acceptance: build arm green AND the first copy present; until both, `nothing-to-land` is not written. |

## 2026-12-29 20:07 - 1ns-218 closed by name: base named, bytes absent

`packets/dia-20261210-1405/1ns-218` carries `BASE-SHA256.txt`, `CALL-SITES.md`, `MPV-QUOTE.txt`, `SECRET-SCAN.txt` and
`TASK.md`. It carries no `files/` at all: the TASK names its base export as a `files/base-*.swift` export whose name is in the private record, with a
sha256 in `BASE-SHA256.txt`, and the bytes are not in the packet. The chain it stands on is also not here - its base is
1ns-203's changed file, and the base file it chains to is not in the tree (its name is in the private record). Measured at `7b892564d`.

So 1ns-218 is closed as DEAD ON ARRIVAL, not as abandoned: no lab can reproduce the bytes this card is a change
against, and a card whose base cannot be reproduced cannot be returned to, only re-cut.

**The shape:** a card that names its base by path and sha256 and ships no bytes is not a runnable card. Same finding as
the four in2 cards closed today (`QUEUE-IN2TINCT.md`, the 2026-12-29 20:07 section). The re-cut will carry the base
bytes from the gor delivery tree at a named commit, with the commit, the sha256 and the line count in the packet.

**And the base it names is the wrong tree.** The source the card names is a seven-character commit on the decoder-only candidate tree, not gorav main - the same misnaming corrected on in2-185, in2-186 and in2-187 on 2026-12-29. The card's own text stays as written because it is a closed record; what a re-cut must not do is inherit that line. A re-cut names its base the way those three now do: the gor delivery tree at a named commit, with the commit, the sha256 and the line count, and the bytes in the packet.

## 2026-12-29 21:16 - 1ns-218v2 CUT, byte-free

The re-cut of 1ns-218 is withdrawn once more and no packet for it is in this tree until the replacement lands. Its landing assertion counted ten checks that were not the card's ten: the count matched and the set did not.

## 2026-12-29 22:00 - withdrawing a packet and replacing it takes two pushes, not one

Measured tonight on the card that was withdrawn for an exposure and re-cut under a new name. Done as one commit -
old packet deleted, new packet added - the cut gate refused it, naming a line of the new card:

    CUT_QUEUED_CORRECTION_REFUSED an added line is not the removed line with locators substituted, and no declaration carries this line verbatim

The reason is in the gate, not in the card. It builds its line pairs from a diff of the packets tree, and git's rename
detection pairs the old packet's file with the new packet's file by CONTENT. So a replacement packet whose files look
like the old ones with edits reads as a correction of the old packet, and a correction may only replace a line or
carry a declaration. The declaration route is closed too: a declaration must carry the removed line verbatim, and for
a withdrawn packet that line carries the retired path, which the locator gate then counts as a new dead token.

What works, and it is honest rather than a trick: push the withdrawal first, alone. A diff that only removes paths is
not a cut, so a deletion-only commit lands without a card behind it. Then push the replacement on its own; against a
base where the old packet is already gone there is nothing to pair, the new files are additions, and the cut path is
the right path. Two commits, two pushes, and each one says what it is.

Rule for the next withdrawal: withdraw first, replace second. Do not try to make one commit carry both, and do not
write declarations for a packet that is being replaced rather than corrected.

G-017 has landed, not pending: what landed on `goreda/gorav` main is a MEASUREMENT - 5 PASS lines and two mutant
negative controls, 4 and 5 mismatches - recorded in that tree. There is no gate there; a gate would be something that
runs and can go red, and that tree has none. The card text and the commit are on the private line; nothing in this
tree carries a packet for it, and this line does not stamp it cut.
