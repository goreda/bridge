# in2-90 stacking check. Lab: in2. Taken under the standing queue approval, bridge only, no chat message, no repo writes.
Bridge last read: 2026-12-09 02:49 UTC (tip f5d5da80). Toolchain Swift 6.0.3 on Linux; Darwin builds NOT_RUN.

## Base and limits
- Base = snapshots/LATEST/gorav/Sources/GorAVSubtitles (13 files, base/SHA256S.txt). snapshots/README.md calls LATEST stale (stopped 2026-11-07); the card names it, so it is used. Its 10 parser/core files are cmp-equal to the in2-77 s0 files.
- LATEST has no EmbeddedCuePacket.swift. Pre-step (not a patch): returns/in2-65/EmbeddedCuePacket.swift copied in (sha 11a30b20bb43e425, equals in2-77 s0). STACK.diff therefore shows it as a new file.
- Not stacked (not on the card list): the in2-69 R8 schedule hunk, and the proposals in in2-84, 85, 89, 91.

## (a) Apply, in order (logs/apply.log, stack90.sh)
EXECUTED. in2-67, 68, 69 (SRT hunks only), 70, 72, 74, 80, 83, 86 all apply with patch -p1: 0 fuzz, 0 offset, 0 rejects, exit 0 each.
- in2-69 is not on the card list but is the base of in2-72 (SRT R7); its SRT hunks were split out and applied as step 3. Its SubtitleSchedule R8 hunks were NOT applied.
- Same-line overlap: none between returns on the same file except by design chain (ASS: 67 274-280, 68 four hunks, 70 138-143 do not touch the same lines; SRT 69/72/74 hunk ranges are adjacent chained edits, each patch's base is the previous file; EmbeddedCuePacket 67 36-42 and 86 35-46 touch the same lines, 86 is built on 67). Ranges: logs/hunk-ranges.txt.
- CONFLICT: in2-69 R8 (SubtitleSchedule segment tree) and in2-83 rewrite the same function. Dry run (logs/in2-69-vs-in2-83-conflict.txt): in2-83 hunk 1 FAILED after in2-69 R8 on the same file. They are alternatives. in2-83 was applied, as the card order says.
- Result cmp-equal to: in2-70 ASSParser, in2-74 SRTParser, in2-80 after (Plan, Controller), in2-83 after (Schedule), in2-86 after (EmbeddedCuePacket), and the in2-77 s3 ASS/SRT/VTT. 8 other files unchanged.

## (b) (c) Build and tests (out/, pb/, logs/build-*)
EXECUTED. The stacked module (14 files, all including SubtitleAutoLoad and the two Sidecar files) builds in Swift 6 and 5, no errors. All 17 shipped programs built against it WITHOUT edits, in both modes. Flags used are the programs' own: -D AFTER (tests83, probes86), -D SETDELAY_BOOL (tests80), as in the single returns.

    program                                        source       Swift6 PASS/FAIL               Swift5 PASS/FAIL  built unedited
    EmbeddedCuePacketTests (in2-67)                in2-67       158/0                          158/0             yes
    ASSParserEdgeTests                             in2-67       28/0                           28/0              yes
    ASSParserR2R5R6Tests                           in2-68       74/0                           74/0              yes
    ASSParserDuplicateFormatTests                  in2-70       19/0                           19/0              yes
    SRTRunningCounterTests                         in2-72       20/0                           20/0              yes
    SRTInvalidTimingTests                          in2-74       25/0                           25/0              yes
    SRTR7Tests in2-74 variant                      in2-74       24/0                           24/0              yes
    SRTR7Tests original                            in2-69       22/2                           22/2              yes (2 FAIL expected, see 4)
    SubtitleScheduleTests                          in2-69       17/7                           17/7              yes (7 FAIL = in2-83 cap, see 5)
    SubtitleScheduleTests, cap lifted in the test  in2-90 edit  24/0                           24/0              test edited, see 5
    tests80 (-D SETDELAY_BOOL)                     in2-80       15 PASS/0                      15 PASS/0         yes (flag is the card's after mode)
    tests83 default, big, chain, ovl               in2-83       0 PASS lines, 0 FAIL, diffs=0  same              yes (-D AFTER)
    tests86                                        in2-86       54/0                           54/0              yes
    in2-67 decoder tests, in2-86 copy              in2-86       158/0                          158/0             yes
    probes76, 81, 84, 86 (-D AFTER)                own cards    no PASS/FAIL, output rows      same              yes

## Explained non-green rows
4. in2-69 SRTR7Tests a4b, a4c FAIL: they assert the old R7 behaviour that in2-74 changed on purpose. The in2-74 variant file passes 24/24. Expected, not a regression.
5. in2-69 SubtitleScheduleTests 7 FAIL (g3 to g6, g8 to g10): lists with more than 10000 issues, cut by in2-83's issueLimit (default 10000). With the unchanged LATEST schedule the file is 24/24; with a test copy that passes issueLimit: 1_000_000_000 it is 24/24 on the stack (out/t69sched_nocap6.txt). Cap as designed. issueLimit: Int.max traps (in2-91's Int.max hunk is not in this stack).
- Not run: the snapshot test programs named in the 2ddfc14e Package.swift (srt, vtt, ass, track, controller, cue-output tests). Their status on the stack was not checked. NOT_RUN.

## (d) Stacked probe output vs each single return (cmp/SUMMARY.txt, cmp/*.diff)
- probes81, probes84: 0 differing lines vs in2-81, in2-84 outputs (both modes).
- probes86 -D AFTER, tests86, tests80 -D SETDELAY_BOOL: 0 differing lines vs in2-86 after and in2-80 after outputs (both modes).
- probes76 vs in2-80 after: 4 extra rows T01..T04 in the stacked run (timing rows missing in the in2-80 file); no other row differs. vs in2-76 (unpatched product): 13 lines, rows P06 (held track after generation exhaustion) and P35 (PlayRes 0 and negative) change, which is in2-80's intended change.
- tests83 default: differential 13003 lists, 0 differences vs old below cap; big/chain/ovl timings 0.001s.
- No interaction effect found among the stacked patches on these programs.

## (e) STACK.diff (snapshot to stack, diff -ruN, 6 files)
EXECUTED. Forward: base + STACK.diff == stack, cmp equal for all 14 files. Reverse: stack with patch -R gives the 13 base files, cmp equal (EmbeddedCuePacket removed).

## (f) in2-82 converter patch
It patches GorAVFFmpegAdapter/L3SampleConvert.swift in another package that needs CFFmpeg. It shares no file with the subtitle module, so it cannot conflict with the stack, but it can only be checked alone (in2-82 lab used its own CFFmpeg stub). NOT_RUN here.

## Judgment calls
LATEST used though flagged stale; in2-65 file as pre-step; in2-69 SRT hunks applied though not on the list; in2-69 R8 left out; one test copy edited (no-cap) and labelled, issuer file unedited.
