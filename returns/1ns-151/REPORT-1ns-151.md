# 1ns-151 second reader: in2-112 and in2-113. Lab: 1ns.
Bridge main cc040bbc. Public files only, no patch. EXECUTED on this box (Linux): sha, patch+cmp, file compares, log reads. Swift NOT_RUN here.

## (a) sha256sum -c
EXECUTED: in2-112 6 of 6 OK; in2-113 16 of 16 OK. Zero failures.

## (b) in2-112.diff and the four rows
EXECUTED:
- patch forward on before-expect-rows.txt cmp-equals after-expect-rows.txt; patch -R cmp-equals before-expect-rows.txt. The diff has no a/b paths; it applies directly to the file.
- before-expect-rows.txt is cmp-equal to returns/in2-100/out-shapes-M0-swift6.txt; the M0 swift5 file is cmp-equal to the swift6 one (both support the judgment call).
- observed-M2-today.txt is cmp-equal to returns/in2-100/out-shapes-M2-swift6.txt.
- The four rows: before carries err:missingText@4, @10, @10, @4; observed carries ok:3, ok:3, ok:3, ok:2. Exactly 4 missingText rows exist in the before file (grep -c: 4), so the diff touches every one and no more. All consistent with the report.

## (c) in2-113 id table
EXECUTED, from out/E3c/run-p113.txt and run-ids.txt:
- R1 and R1b both 20b080ab7ae9c9f9 (R1 equals R1b, values not hashed). R1c 20b07dab7ae9c4e0 (region id hashed). R2 a9741b30a77d6940, R3 689178e16bbe1e8, R4 73c3e3819f799fb8 (= E3b's V1), R5 96140426d2d5128e. All match the report.
- R0 3c06d188688acc2b equals the base vtt-none id; SRT fd7ba76017ddb8c7 and ASS 2f2766dbfbfafcaa equal the base. As claimed.
- run-ids.txt byte-equal to in2-110's E3b run-ids.txt; t83, t89, track, ctl, plan, srt, ass, vtt, cue, ids, p110 all byte-equal to E3b; t89 42 PASS 0 FAIL. As claimed.

## (d) What the reports do not say
1. in2-112: the 7 other stale rows (note 2) are named but their observed values are not quoted; they are only in observed-M2-today.txt. A desk aligning them later re-derives the pairs from that file.
2. in2-112: the diff applies to the file directly (no a/b paths), unlike the earlier -p1 hunks; a checker using the round's usual patch -p1 habit gets a prompt. Worth one line in the report; absent.
3. in2-113: "ids in file order" is the stated hash input, but no row reverses the order (r2 then r1), so order sensitivity is asserted, not demonstrated.
4. in2-113: the finding carries the REGION line number (r1@3, r2@6) and note 2 says the line is not hashed, but no row puts the same region id at two different lines to prove it.
5. in2-113 note 3: R3 reports one region use twice (settings #1:region plus regions r1@3). Whether "region" should appear as a dropped setting name at all when the block is also reported is a design question the report does not raise.
6. in2-113: hash of the REGION line number and values is "a different choice, not run" (stated); also not run: region blocks under E3a-style always-hash, and any corpus beyond the hand-built rows.

## Result
Every checkable claim in both reports verifies. No defect found. NOT_RUN: Swift compile, Darwin, any product tree.
