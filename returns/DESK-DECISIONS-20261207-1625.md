# Desk decisions, round 2026-12-07 ~16:25 (decision only; goreda integrates)
Mirror: returns/1ns-16..22 from the 1ns pages for G1022 and G1023 (https://files.instinct.com/d0obg3l2affe-queue-1ns-returns-1ns-16-to, https://files.instinct.com/om4shvfowue5-queue-1ns-returns-1ns-21-to). sha256 of each mirrored file recomputed here equals the page value (EXECUTED) except 1ns-19/apply.py, which did not match and is NOT mirrored; 1ns-19/LEDGER.patched.tsv is only a head excerpt on the page and is not mirrored. Bundle bytes not read. The in2 returns H-0809..H-0815 were not seen by the desk this round.

| Row | Decision | Notes |
| --- | --- | --- |
| 1ns-16 | INTEGRATE | 12 of 13 confirmed. Cards 21/22 close as applied (22 asks for a numbered citation). |
| 1ns-17 | INTEGRATE | Differences between the M1a patch and the plan text listed; owner points parked (basename in the open line, '-' vs 'none', present line only under GORAV_D8_PROBES). Remote open is not covered by the patch. |
| 1ns-18 | INTEGRATE | One table for 40 cards. Owner must supply list is there. |
| 1ns-19 | INTEGRATE the result only | 12 rows changed, 680 lines, column 7 only. Script text not mirrored (hash mismatch). |
| 1ns-20 | INTEGRATE | 5 of 7. Fix row: 1ns-23. |
| 1ns-21 | INTEGRATE the table; whole files hold for the Mac compile | portable 67, needs-file 6, darwin-only 2 of 75. |
| 1ns-22 | BLOCKED on the WL-14 ruling | Read-only map, no FILELIST.txt. Summary for the architect: returns/1ns-22/ARCHITECT-SUMMARY.md. |
