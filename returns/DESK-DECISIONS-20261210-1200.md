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
| 1ns-204 | 11 PASS, ALL_CHECKS_PASS, run_exit=0 (lines 8-18, 19) | CLOSED, integrate |
| 1ns-205 | 8 PASS, ALL_CHECKS_PASS, run_exit=0 (lines 8-15, 16) | CLOSED, integrate after 1ns-204 |
| 1ns-206 | build_exit=1, the same two errors on the same file | REVISE (compile), same root cause as 1ns-203 |
| 1ns-207 | 12 PASS, 1 FAIL: "non-finite cue passes through untouched", FAILURES=1, run_exit=1 | REVISE the host, module stands. The failing check is a test defect. |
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
