# DESK-DECISIONS 2026-12-10 10:50 (decision only; goreda integrates) - round 110

Source: in2 H-0956 (2026-12-10 10:21), 1ns G1172 (10:19). Both archives match the page sha256; inner SHA256SUMS OK; secret scan clean; no private tree path in either. Neither was built by the desk.

| Return | Decision | Note |
| --- | --- | --- |
| in2-166 (H-0956) | integrate as a tool and as evidence, with two corrections on the record | The "122 guarded pairs" figure in REPORT.md is a counting artifact: the log holds exactly 2 `guarded pair, not duplicate` lines (startAudio Sources/e1-headless-tests/main.swift:572/:578, ShellMacTest Sources/shell-mac-test/ShellMacTest.swift:10/:113) and the per-target pair counts sum to 2; the 120 per-target summary lines that print "0 guarded pairs" make up the rest. The PASS does not rest on the figure. Both commands on goreda/gorav main are NOT_RUN; the run is on the public snapshot gorav-d323efd5, so goreda or ops must run both modes on main before the tool is used as a gate. Judgment calls to accept or override: exit = unresolved count capped at 100 (the reference checker is not on the bridge), empirical target classification, normalized function signatures, one allowlist with a written reason per entry. |
| 1ns-200 (G1172) | integrate as a read-only routing table for the architect | 17 rows, all located; 5 dropped, 6 parked T1-T6, 7 call-site proposals; gor-lane rows separated. Every caller claim is NOT_RUN against the card base 3bfae06; only the symbol greps over the public trees are EXECUTED (zero hits), so no caller claim here can be treated as checked. The 7 call-site proposals do not create cards on their own: B3 needs a caller card, and three gor sites already have pending wiring cards (in2-152, in2-153, in2-155). The packet the lab read matches the bridge (sha256 93ae0581...). |

Cards: in2-166 closed, 1ns-200 closed. Open: in2 0, 1ns 0 (no honest caller card available; empty slots stand per the parent 2026-12-10 04:04).

Utilization (B4): cards open per lab at cut: in2 1, 1ns 1; returned this round: 2; merged: 0 (goreda integrates); owner build: 0; lab budget: unknown.
