# Desk decision, 1ns-201 to 1ns-208 (G1173 to G1175). Decision only; goreda integrates.

Base for this round: origin/main daed9684 (round 113 applied by ops: 50 files, read-back 50/50).

Mirror: returns/1ns-201..208. All eight archive sha256 values equal the page entries (G1173: 1ns-201; G1174: 1ns-202..204; G1175: 1ns-205..208); the desk verified every inner SHA256SUMS, 0 FAIL. DESK-NOTE.txt in each folder. Every return is NOT_RUN by the lab (no Swift toolchain): the desk decides on the code and the host text, the ops host run decides PASS or FAIL.

Base caveat, 202 to 208: the returned files are built on the public gorav tree d323efd5, not on b2521a2 (not publicly readable). Line numbers and text are that tree's; goreda finds each site by its text.
Base caveat, 201: the returned Wireframe.swift is the 6 December desk copy plus the edits, not the tip. Integrate 1ns-201 by applying Wireframe201.diff to the tip (gor delivery 55985e88), never by copying the whole file.

Desk checks run here (EXECUTED): chain identity by cmp, secret scan on the returned bytes, and the 201 diff against the tip.

| Row | Decision | Notes |
| --- | --- | --- |
| 1ns-201 Wireframe cover follows the tracked crop | INTEGRATE via the diff onto the tip, pending the ops PASS line | The diff applies to 55985e88: three hunks at 255, 266, 339, offset -1 each, no rejects (desk, patch --dry-run). The desk re-derived the host case 2 arithmetic: (-500,-250,2000,1000) -> (-1000,0,2000,1000) on a (0,0,1000,500) view at aspect 2 is correct, and the centred full-size window returns the centre-cover rect by an early return, bit for bit. Limits: nothing passes a window yet, so the change is inert until the wiring lands (two path() calls and the dot-radius rect at desk-copy lines 1001-1009 and 992); the module trusts a window whose aspect matches the view (a mismatched window stretches the rect, untested); CropWindow is internal, so the wiring must sit in the same module. |
| 1ns-202 sub-auto=all | INTEGRATE, pending the ops PASS line | Pure additions; discover(forVideoPath:) is byte-untouched (insertions only). sub-auto=all returns the ordered list, but nothing loads every candidate yet: the caller must consume the whole list, that is the actual mpv behaviour and it is the wiring goreda does. |
| 1ns-203 sub-file-paths | INTEGRATE after 1ns-202, pending the ops PASS line | Base file is byte-identical to 1ns-202's changed file (desk cmp). This is the one return that touches today's behaviour path: discover(forVideoPath:) is refactored into matchSidecar and isLoadableFile. The desk compared both bodies: same extension set, same exact-then-tagged order, same relative-path handling for an empty directory, same symlink rule; the only change is that classification happens before the file probe. The ops host run on this card carries the most weight of the eight. |
| 1ns-204 slang orders the automatic pick | INTEGRATE, pending the ops PASS line | New LanguageHint and preferredTrackIndex only; no existing line changed. The pick works on hints because Track carries no language field: the caller derives the hint from the candidate tag or the container metadata, and nothing does yet. |
| 1ns-205 subs-with-matching-audio | INTEGRATE after 1ns-204, pending the ops PASS line | Base file is byte-identical to 1ns-204's changed file (desk cmp). Same base name as 1ns-204's function with a different signature, so it is an overload and the old call resolves unchanged. Precedence is stated on the function: an audio match first, the slang order only as fallback. |
| 1ns-206 embeddedfonts=no | INTEGRATE after 1ns-203, pending the ops PASS line | Base file is byte-identical to 1ns-203's changed file (desk cmp). The function only echoes attachment names and carries no path, so it cannot open a font outside the film's own attachments; nothing loads a font yet, so this is policy now and behaviour when the font loader calls it. |
| 1ns-207 sub-fix-timing | INTEGRATE, pending the ops PASS line | fixTiming trims a start, never moves an end, drops a cue that would become empty and reports it with its original times, and a cue with a non-finite bound passes through and never becomes the trim reference. The static fixTiming is called qualified inside init(cues:fixTiming:), so the Bool parameter does not shadow it (checked). init(cues:) now delegates with false: same behaviour, nothing dropped. |
| 1ns-208 blend-subtitles | INTEGRATE, pending the ops PASS line | blendSubtitles defaults to true, which is today's behaviour: the base already sampled both slots, so existing callers are unchanged. With no, only the primary slot is sampled and the secondary slot holds no state. reset() still emits a secondary clear when a secondary identity is held, which cannot happen with the key off. |

## Landing order, forced by the chains

1. SubtitleAutoLoad: 1ns-202, then 1ns-203, then 1ns-206. Take 1ns-206's file as the final content; applying 206 alone reverts 202 and 203, and applying 203 alone reverts 202.
2. SubtitleTrack: 1ns-204, then 1ns-205. Take 1ns-205's file as the final content.
3. SubtitleSchedule 1ns-207 and SubtitleCueOutput 1ns-208 are independent files and can land in any order.
4. 1ns-201 is a gor change, not gorav: apply the diff to the tip.

Secret scan on the returned bytes (EXECUTED by the desk): no ghp_, no AKIA, no PRIVATE KEY, no BACKLOG-G060, no /Users/ path, no apiKey literal. Clean.

## Not closed here

No card closes on this file. Per block dia-20261210-1150 B4c a 1ns card counts as returned only when goreda's Linux ops host has run its host and the log is on the bridge. A PASS line closes the card as integrated; a FAIL line sends the card back to 1ns with the log attached, and the decision above becomes REVISE.

Not run by the desk: Swift, the eight hosts, any compile of the changed product files.

## Host run, 2026-12-10 12:09 (ops, gorav main 8cd72d5a; logs in returns/1ns-20x/HOST-RUN-20261210.log)

| Card | Log result | Desk decision after the run |
| --- | --- | --- |
| 1ns-201 | 16 PASS, ALL_CHECKS_PASS, run_exit=0 (lines 5-20, 21) | CLOSED, integrate via Wireframe201.diff onto gor tip 55985e88 |
| 1ns-202 | 8 PASS, ALL_CHECKS_PASS, run_exit=0 (lines 31-38, 39) | CLOSED, integrate. The return README says 9 checks; the host prints 8 PASS. The run is the count of record. |
| 1ns-203 | build_exit=1: SubtitleAutoLoad.swift:152:77 and :157:92 "extra argument in call" | REVISE (compile). Root cause below. |
| 1ns-204 | 11 PASS, ALL_CHECKS_PASS, run_exit=0 (lines 8-18, 19) | CLOSED for the module, integrate. The G1177 test-target block SubtitleTrackTests.swift (9 checks) has NO RUN: test present, run absent. The card stays open on that block until the ops host runs it. |
| 1ns-205 | 8 PASS, ALL_CHECKS_PASS, run_exit=0 (lines 8-15, 16) | CLOSED for the module, integrate after 1ns-204. The G1177 test-target block SubtitleTrackTests.swift (6 checks) has NO RUN: test present, run absent. The card stays open on that block. |
| 1ns-206 | build_exit=1, the same two errors on the same file | REVISE (compile), same root cause as 1ns-203 |
| 1ns-207 | RETIRED line: 12 PASS, 1 FAIL on the round-112 body, FAILURES=1, run_exit=1 | REVISE the host, module stands (the failing check is a test defect). The G1177 body is rewritten, so that run no longer describes the card: NEW BODY, RUN PENDING. The card waits for a run on the new body after the host fix, and its new SubtitleTrackTests.swift block (7 checks) has no run either. |
| 1ns-208 | 11 PASS, ALL_CHECKS_PASS, run_exit=0 (lines 8-18, 19) | CLOSED, integrate |

## The 1ns-203 and 1ns-206 root cause (one defect, two cards)

Both files call the helper with two arguments:

    listings.append(("", root.filter { isLoadableFile(joinedPath([dir], $0)) }))
    listings.append((name, entries.filter { isLoadableFile(joinedPath([dir, name], $0)) }))

`joinedPath` has one signature, `static func joinedPath(_ parts: [String]) -> String` (SubtitleAutoLoad.swift:98). The refactor carried the helper over but left these two call sites in a two-argument form, so `[dir]` and `$0` are read as two arguments. The fix is `joinedPath([dir, $0])` and `joinedPath([dir, name, $0])`; nothing else changes, and the search order, shadowing and the never-leave-the-film-folder rule are unaffected.

The desk's text review read these two lines and did not catch them; the ops compile did. Recorded so the review rule changes: a call site the desk reads is not a call site the desk has compiled, and the desk does not report a Swift body as sound without a compile.

## The 1ns-207 failing check is a test defect, not a module defect

The host check (returns/1ns-207/main.swift:46-49) builds `nanCue = cue(0, .nan, 5, "n")` and asks `r6.kept.contains(nanCue)`. `SubtitleCue` is `Equatable` with a `Double` field and a synthesised `==`, so a cue holding NaN is never equal to itself and `contains` is false however the module behaves. The check on the next line passes, which shows the NaN cue is kept at index 0 and the neighbour is untouched: fixTiming did what the card asks. The module is not changed; the host must compare by index and endSeconds, or test `kept.count == 2 && kept[0].index == 0 && !kept[0].startSeconds.isFinite && kept[0].endSeconds == 5` plus an empty `dropped`.

## Revise packets cut

packets/dia-20261210-1200-revise/1ns-203/TASK.md, /1ns-206/TASK.md, /1ns-207/TASK.md. The three cards stay open until their corrected host prints its full PASS line through the ops host.

## Not yet mirrored

The 1ns page carries a later entry, G1177 (2026-12-10 11:58): seven rebased returns (returns-r2-1ns-202..208) on the gorav b2521a2 export, superseding G1174 and G1175. Page shas: 202 1a513cf7..., 203 18021f3a..., 204 35dd2b38..., 205 b6b1e44c..., 206 a8059588..., 207 dbd0f7d5..., 208 67bb01b5.... The desk has not mirrored them yet: the page's asset fetch needs a live content lease and the desk's route expired mid-fetch. They are recorded here so nothing is lost; the desk mirrors and cmp-checks them against the round-112 copies before any of the five PASS closures is read as covering them.

## G1177 mirrored, 2026-12-10 12:17 (cmp against the round-112 bytes)

Seven rebased returns downloaded, every archive sha256 equal to the page entry, every inner SHA256SUMS verified (0 FAIL). They are mirrored into returns/1ns-202..208 with the round-112 copy kept under round112-superseded/; each folder has DESK-NOTE-r2.txt.

| Card | Product file vs round-112 | main.swift | Test-target block | What the ops run covers |
| --- | --- | --- | --- | --- |
| 1ns-202 | one line: `extensions` gains "vtt" (base change only) | identical | none | carries over: the card addition and the host are unchanged |
| 1ns-203 | one line: the same "vtt" base line; the two failing joinedPath call sites are unchanged | identical | none | does not apply: the compile error is still there, the revise packet stands as written |
| 1ns-204 | base only: vtt branch in load(), two comments; the slang addition unchanged | identical | new SubtitleTrackTests.swift (9 checks) | carries over for the module; the test-target block is not covered by any run |
| 1ns-205 | base only: the vtt branch; the audio-language overload unchanged | identical | new SubtitleTrackTests.swift (6 checks) | carries over for the module; the test-target block is not covered |
| 1ns-206 | one line: the same "vtt" base line; fontAttachments unchanged; the failing call sites unchanged | identical | none | does not apply: the compile error is still there |
| 1ns-207 | base rewritten: Fenwick OverlapIndex, issueTotal, 64-witness bound; fixTiming byte-identical; init re-applied around the new scan | identical | new SubtitleTrackTests.swift (7 checks) | does not cover the new body: the card needs a fresh ops run after the host fix |
| 1ns-208 | byte-identical | identical | new cue-output-main.swift (B1-B8) | carries over: nothing in the product file changed |

So of the five PASS cards, 202, 204, 205 and 208 carry their run over to the mirrored bytes for the module; 207 does not (its body changed under the fix), and it was in revise anyway. 203 and 206 keep their compile error in the rebased files.

An archive named returns-r2-1ns-201.tgz also sits on the page, but no entry the desk has read describes it (G1177 lists 202 to 208 only). 1ns-201 stays on the round-112 bytes that passed 16/16; the desk reads that entry at the next scan before treating the r2-201 file as a return.

## Test-target blocks from G1177: present, not run

1ns-204 SubtitleTrackTests.swift (9 checks), 1ns-205 SubtitleTrackTests.swift (6 checks), 1ns-207 SubtitleTrackTests.swift (7 checks) and 1ns-208 cue-output-main.swift (blend cases B1-B8) are test-target files the cards asked for and no run of any kind covers them. Written as test present, run absent. They close on an ops run, not on the desk's reading.

## 1ns-201 and the r2 archive

The page carries an archive named returns-r2-1ns-201.tgz, and no entry the desk has read describes it: G1177 lists 202 to 208 only. 1ns-201 therefore stays on the round-112 bytes that passed 16 of 16, and the desk reads the page entries at the next scan before treating the r2-201 file as a return. It is not excluded from the record; it is held with the reason stated here.

## Ops round 2, relayed by the desk's parent 2026-12-10 12:20

The logs of this round are not in the bridge folders yet; the lines below cite the relay, and each one is replaced by the file citation when the log lands.

| Card | Result | Decision |
| --- | --- | --- |
| 1ns-204 | host 11 PASS, SubtitleTrackTests.swift 38 PASS, ALL_CHECKS_PASS, exit 0 | CLOSED, module and test block |
| 1ns-205 | host 8 PASS, SubtitleTrackTests.swift 35 PASS, ALL_CHECKS_PASS, exit 0 | CLOSED, module and test block |
| 1ns-207 | 12 PASS, 1 FAIL: "non-finite cue passes through untouched", FAILURES=1, exit 1 | OPEN, REVISE. The desk reads the failing check as the host's, evidence below. |
| 1ns-208 | the B1-B8 block is queued at ops | OPEN on the block only; the module is closed |

## 1ns-207: why the desk still reads the failing check as the host's

The desk was asked to record this one as a product defect: that a non-finite cue is not preserved. The evidence in the run does not support that, and the desk does not write a product verdict it cannot show.

1. The failing check is `r6.kept.contains(nanCue)` (main.swift:48) where `nanCue` carries `startSeconds = .nan`. `SubtitleCue` is `Equatable` with a `Double` field and a synthesised `==`, so a cue holding NaN is not equal to itself. That expression is false for every possible implementation.
2. The next check in the same run passes: `r6.kept[1] == cue(1, 4, 6, "b")` (main.swift:49). Indexing `kept[1]` only works if two cues were kept, and the second being the untouched neighbour means the NaN cue sits at index 0. Had the module dropped the NaN cue, that line would have trapped and the remaining PASS lines would not exist. They do exist, in the log, in order.
3. `SubtitleSchedule.fixTiming` is byte-identical between the round-112 body and the G1177 body (desk diff of the function bodies, EXECUTED), and its first guard sends a non-finite cue to `kept` untouched.

What settles it in one run: the corrected check, comparing by index and fields instead of by equality (the fix already written in packets/dia-20261210-1200-revise/1ns-207/TASK.md). If that check fails on the same bytes, the desk is wrong and 1ns-207 becomes a product revise with the log as the evidence. If it passes, the module was right and the card closes on 13 PASS.

A product change here would also have to change the card's own requirement: the card says a non-finite cue passes through untouched, never dropped and never the trim reference. Dropping or rewriting it to make the check pass would break that requirement, which is an architect decision, not the desk's.

## 1ns-207, what happens next

The corrected check is written as returns/1ns-207/main-corrected.swift and the run is requested in returns/1ns-207/RUN-REQUEST.md. Nothing in the product changes. The card closes on 13 PASS and becomes a product revise on a repeated FAIL, with that log as the evidence. The parent accepted this on 2026-12-10 12:21.

## Desk rule recorded 2026-12-10 12:21 (parent)

A defect is not written against the product without evidence that the product produced it. And the host-versus-product call is written with the log line it rests on, never as "probably the host".

## Round 2 and round 3 runs, cited by file

The logs are in the folders now, so the relayed lines above are replaced by these citations.

| Card | Log and result | Decision |
| --- | --- | --- |
| 1ns-204 | HOST-RUN-204-R2.log: 11 PASS, ALL_CHECKS_PASS, run_exit=0. HOST-RUN-204-TESTS-R2.log: 38 PASS, ALL_CHECKS_PASS, run_exit=0 | CLOSED, module and test block |
| 1ns-205 | HOST-RUN-205-R2.log: 8 PASS, ALL_CHECKS_PASS, run_exit=0. HOST-RUN-205-TESTS-R2.log: 35 PASS, ALL_CHECKS_PASS, run_exit=0 | CLOSED, module and test block |
| 1ns-207 | HOST-RUN-207-CORRECTED.log: build_exit=0, 13 PASS, ALL_CHECKS_PASS, run_exit=0, body = the rebased Fenwick OverlapIndex body, product file untouched by the correction | CLOSED. The desk's host reading is confirmed: with the check comparing index and field instead of NaN equality, the same bytes pass every check |
| 1ns-208 | Two files. HOST-RUN-208-CUE-R2.log: build of target ns-cue-208 complete, build_exit=0, run_exit=0, a 13-line tail (sidecar 26, cue-batch 46, cue-output-tests 304 PASS). HOST-RUN-208-CUE-R2-FULL.log: full stdout, cue-output-tests 220752 PASS, cue-batch 220516 PASS, sidecar 4 PASS, 0 FAIL, run_exit=0, and its own note says build_exit=127 because the toolchain was not on PATH in that shell, so the stdout came from the binary built earlier in the session. | MODULE CLOSED. The cue-output block reads PRESENT BINARY PASS, CLEAN BUILD AND RUN PENDING: one invocation that builds and runs together, with its own build line and count, is still owed. |

One discrepancy kept on the record: the commit message for the 208 logs and the parent's relay say 220752 PASS, and that number appears in no log file in the tree (grep over returns/ finds nothing). The file itself is an output tail of 13 lines, so the desk cites the three counts it can read and treats the 220752 total as relayed, not as verified here.

## Card state after the runs

CLOSED: 1ns-201 (round-112 bytes, 16 of 16), 1ns-202 (8 of 8), 1ns-204 (11 of 11 and 38 test checks), 1ns-205 (8 of 8 and 35 test checks), 1ns-207 (13 of 13 on the rebased body), 1ns-208 (module 11 of 11; the cue-output block is PASS on the present binary with a clean build and run pending).
OPEN, both with 1ns on a revise packet: 1ns-203 and 1ns-206, one root cause, the two joinedPath call sites.
1ns-201 stays closed on the round-112 bytes; the r2-201 archive's entry is still unread.

## Correction 2026-12-10 12:26 (parent, after the desk flagged the count)

The 220752 figure is genuine stdout, recorded in HOST-RUN-208-CUE-R2-FULL.log, and the 13-line tail in HOST-RUN-208-CUE-R2.log is a different, smaller fixture invocation. That log also states its own build step failed with build_exit=127 (swift not on PATH), so the count comes from a binary built earlier in the session, not from a build in the same invocation. Recorded as: 1ns-208 module closed, cue-output block PASS on the present binary, clean build and run pending, and the count is replaced by the clean log's own count when it lands.

## Round 4, the G1178 revision bytes (logs in the folders)

| Card | Log | Result | Decision |
| --- | --- | --- | --- |
| 1ns-203 | returns/1ns-203/HOST-RUN-203-G1178.log | build_exit=0, 8 PASS, ALL_CHECKS_PASS | CLOSED. The fixed call sites compile and the host passes; the card's whole content is the search order the eight checks cover. |
| 1ns-206 | returns/1ns-206/HOST-RUN-206-G1178.log | build_exit=0, 6 PASS, ALL_CHECKS_PASS | CLOSED, same chain, font policy unchanged. |
| 1ns-207 | returns/1ns-207/HOST-RUN-207-G1178.log | build_exit=0, 13 PASS, ALL_CHECKS_PASS, run on 1ns's own structural check | CLOSED. Two independent checks of the same body agree: the desk's corrected check and the lab's own now pass on the same bytes. |
| 1ns-201 rebased | returns/1ns-201/HOST-RUN-201-REBASED.log | build_exit=0, 16 PASS, ALL_CHECKS_PASS | Host green on the rebased base. The gorTests case does not run on Linux (it needs XCTest and `@testable import gor`, and its header says macOS), so it goes to the macOS lane. The card stays CLOSED on the round-112 bytes and the bytes do not change until the case runs. |

Every 1ns card is now closed: 201 (round-112 bytes, case to the macOS lane), 202, 203, 204, 205, 206, 207, 208.

## Desk rules recorded 2026-12-10 12:56

- Colour type: one owner, one type. 1ns-214 and 1ns-215 introduce the RGBA colour type in `Sources/GorAVSubtitles/ASSParser.swift`; in2-179 and in2-181 work on four Doubles in `SubtitleTypography.swift` and must not create a colour type. Whichever card lands later, the desk rejects a second colour type at integration and asks for an adapter instead of merging two copies.
- Host versus product, and the unit rule, already stand: a card that needs a unit the mpv manual does not state returns BLOCKED_INPUT naming the key rather than choosing one.
