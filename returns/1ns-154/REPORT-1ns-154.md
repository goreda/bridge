# 1ns-154 second reader: in2-115 and in2-116. Lab: 1ns.
Bridge main cfad39e2. Public files only, no patch. EXECUTED on this box (Linux): sha, patch+cmp, log reads. Swift NOT_RUN here.

## (a) sha256sum -c
EXECUTED: in2-115 7 of 7 OK; in2-116 41 of 41 OK. Zero failures.

## (b) in2-112.diff then in2-115.diff in sequence
EXECUTED: before-expect-rows.txt + in2-112.diff = base-after-in2-112.txt (cmp equal, and cmp-equal to returns/in2-112/after-expect-rows.txt); + in2-115.diff = after-expect-rows.txt (cmp equal); after-expect-rows.txt is cmp-equal to observed-M2-today.txt as a whole file (19 rows both). Reverse: -R of in2-115.diff gives base-after-in2-112.txt, then -R of in2-112.diff gives before-expect-rows.txt. All cmp equal.

## (c) The seven row pairs
EXECUTED, against observed-M2-today.txt: p-h1-style-space err:badTimingLine@4 -> ok:3; p-h1-style-tab same; p-h1-region-space same; p-h1-region-space-after-cue err:badTimingLine@7 -> err:misplacedBlock@6 (still a refusal, new name and line, as note 1 says); p-h2-unknown-cue-setting err:badSetting@3 -> ok:3; p-h2-empty-name same; p-92-region-lines-zero err:badRegion@4 -> ok:1. All seven match the report table exactly.

## (d) in2-116 id table vs the run files
EXECUTED, read on out/{E3c,R1L,R1V}/run-p116.txt:
- R1 vs R1b: same id under E3c (20b080ab7ae9c9f9) and R1L (75b49d61db4233ce); different under R1V (1492eb81ab0cb8f8 vs 8fde74472e9ccd98). Matches note 1.
- R1 vs R1d: same under E3c (20b0...) and R1V (1492...); different under R1L (75b49d61db4233ce vs 75b49f61db423734). Matches note 1. R1c and R2 values in all three variants match the table.
- R0 3c06d188688acc2b and R4 73c3e3819f799fb8 in all three; SRT fd7ba76017ddb8c7 and ASS 2f2766dbfbfafcaa equal base in all three.
- (b) claims: t83 differences=0 in R1L and R1V; t89 42 PASS 0 FAIL in both; track, ctl, plan, srt, ass, vtt, cue, ids, p110 all byte-equal to E3c in both variants (cmp); run-ids equal; in2-116's E3c run-p113.txt is cmp-equal to in2-113's.

## (e) What the reports do not say
1. in2-116: R3 and R5 CHANGE under the new variants (R3 689178e16bbe1e8 -> d6d4f170a140e251 under R1L, d70a23992c429178 under R1V; R5 96140426d2d5128e -> d9159af8400e8597, c17ed1325e895b7a). The table omits R3/R5 and only says they are "in the out files"; a reader of the table alone misses that the variants move those ids.
2. in2-116: R1V hashes width, lines, scroll flag and both anchors, but the rows vary only width and lines. Scroll and anchor hashing is asserted, not demonstrated.
3. in2-116: file-order sensitivity of the id list (carried from in2-113) still has no reversed-order row.
4. in2-115: the diffs apply directly to the file (no a/b paths); the report does not say so, and the round's patch -p1 habit prompts.
5. in2-115: shapes100 was re-run in Swift 6 only; whether a Swift 5 M2 observed file would match is not stated (the M0 swift5/swift6 pair was byte-equal, but M2 swift5 does not exist in the archive).

## Result
Every checkable claim in both reports verifies. No defect found. NOT_RUN: Swift compile, Darwin, any product tree.
