# 1ns-130 second reader: in2-94 (stack 2)
EXECUTED: hash checks, STACK2.diff forward/reverse, full re-apply of the three patches, the 92-before-89 order experiment, log reads. NOT_RUN: Swift, builds, programs.

## (a) STACK2.diff
sha256sum -c: 0 non-OK. base2/ diff -r == returns/in2-90/stack/ (14 files). Forward: base2 + patch -p1 STACK2.diff, diff -r == stack2/ (FWD_OK). Reverse: stack2 + patch -R -p1, diff -r == base2/ (REV_OK). Two files change: VTTParser.swift and SubtitleSchedule.swift.

## (b) Re-apply and the swapped order
Re-applied in card order on base2: in2-89 FIXES.diff, in2-91 FIXES.diff, in2-92 FIXES-92.diff. Each exit 0, no fuzz, no offset, no rejects; final tree diff -r == stack2/. Claim holds.
Order 92 before 89 (my experiment, EXECUTED): in2-92's hunk applies on the in2-90 stack with "Hunk #1 succeeded at 393 (offset 1 line)", exit 0. The offset is exactly the missingText guard line: in2-89 h3 deletes one line at :197, so the lines branch sits at :395 in the stack but :394 in in2-92's base (in2-89 after/). in2-89 then applies cleanly after 92 (exit 0, no fuzz/offset), and with in2-91 applied the end state is diff -r == stack2/: the order changes the offset, not the result. The report's "the order matters and holds" is about a clean 0-offset apply, which only the card order gives.

## (c) Three table rows vs logs
- tests89 (out/tests89-s6.txt, -s5.txt): SUMMARY H1 pass=12 fail=0, H2 6/0, H3 6/0, K 18/0, both modes; cmp/SUMMARY.txt: 0 diff lines vs in2-89. MATCH.
- probe92 (out/probe92-s6.txt): 21 LOAD / 19 REFUSE, G02 = LOAD with l=0 (id=r1 l=0), the other 39 rows as in2-92; cmp 0 diff lines vs in2-92's out-hunk. MATCH (the table's "G02 loads, the rest as in2-92"; totals move from 20/20 to 21/19).
- diff91 + probes91 (out/diff91-s6.txt, probes91-s6.txt): extras line "Int.max differences from old=0; negative limits=0; Int.max-1=0; issueCount vs old.count 0 of 13003"; probes91 "all count issueCount=1 exit=0", no trap. MATCH the table's "no trap; issueCount=1".

## (d) What the report does not say
1. The end state is order-insensitive: 92-then-89-then-91 lands diff -r == stack2/ too; only the offset (1 line, from the h3 deletion) differs. Useful for integration if a different order is ever forced.
2. cmp/SUMMARY.txt precision: tests83-vs-in2-91 and diff91-vs-in2-91 differ by 2 wrapper "rc=0" lines that exist only in the in2-91 logs; 0 PROGRAM lines differ. The report table's "0 differing lines vs in2-91 logs" is true only at program-output granularity.
3. probe92's totals on the stack are 21 load / 19 refuse (G02 moved); the report names G02 but does not state the new totals.
4. Everything else matches: gen85/gen88/cid/probes81 0 diff lines (timings stripped), count91 0 diff lines with timings excluded, both modes throughout.
5. Nothing contradicts the issuer.

Swift NOT_RUN throughout; verification by patch, diff -r and log reads. Second reader: 1ns-130. Max 90 lines.
