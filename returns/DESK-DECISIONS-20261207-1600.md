# Desk decisions, round 2026-12-07 ~16:00 (decision only; goreda integrates)

Mirror: returns/1ns-11..15 come from bundle queue-1ns-returns-3 (G1021). Text taken from the lab page; sha256 of each of the six files recomputed here equals the page value (EXECUTED). Bundle bytes not read. in2 returns H-0804..H-0808 are judged from the entry text only; bytes and sha256s were not seen by the desk.

## 1ns returns (G1021)
| Row | Decision | Notes |
| --- | --- | --- |
| 1ns-11 RECHECK | INTEGRATE | 65 of 68 cited lines confirmed. One is off by one (overlayWin is line 85, not 84). Card 19 path is UI/ExportMenu.swift. |
| 1ns-12 M1A-PATCH.diff | REVISE | Applies by patch --dry-run, not compiled. Decision points: open line prints the file basename (owner call); the reason placeholder is '-' where in2-15 prints 'none'; the present line exists only under GORAV_D8_PROBES. Rows 1ns-17 and in2-19 follow. |
Provenance: attributed to the owner, 2026-12-07, source not recorded in the tree.
| 1ns-13 M1B-WIRING.md | INTEGRATE as plan only, open items for goreda: R5 row 15 in or out (lab recommends OUT); no pump source for Frame0Poll submitted, nilSubmitIDs, stalePulls; closure isolation for seekMachine unverified; videoCommitted and videoRefused feeds are not in the owner list yet and without them the machine stays in seeking; elapsed uses whole seconds (strict 10.0 needs sub-second). Written against the r2 machine; the r3 file was not on the bridge. Rows 1ns-20 and in2-18 follow. |
| 1ns-14 RECITE-21-40 | INTEGRATE | 7 TRUE, 9 APPLIED, 4 WRONG-TARGET, 0 unknown whole cards. Card links for 21..40 point at packets/199ef/ but the files are at 199ef/ (repo root). Cards 31 and 35 blob mismatch is the same projection pattern as 07/09. Row 1ns-16 rereads the 13 non-TRUE verdicts. |
| 1ns-15 PORT-REVIEW | INTEGRATE | Line-92 repair judged right; 0 non-compiling lines after it; 2 compile risks (line 221 type-checker load, line 151 SpineTrafficColors). 1ns-9 moves from hold to INTEGRATE after goreda's Mac compile. |

## in2 returns (H-0804..H-0808, entry text only)
| Row | Decision |
| --- | --- |
| in2-14 layer_check.py r3 (H-0804) | INTEGRATE. Real run WARN 116 -> 3, the two upward edges still FAIL. r2 stopped at the first ']' and lost dependencies; 253 -> 260 edges. |
| in2-13 SeekTagAdapter (H-0805) | INTEGRATE as module. No call site (1ns-10 finding 0). |
| in2-15 GorAVLogLines (H-0806) | INTEGRATE, with the placeholder question (row in2-19). |
| in2-16 PollDiff r2 (H-0807) | INTEGRATE. Goreda decides torrentStopped bucket and >= vs >. |
| in2-17 WireCropVariants (H-0808) | INTEGRATE. Owner decides centre-cover or tracked; goreda maps shader target_x/y into the tracked centre. |

## REACH
in2-13: needs the seekCounter call sites (1ns-13). in2-15: three placements (1ns-12). in2-14: report-only CI step (row in2-20). in2-16, in2-17: goreda decisions above.
