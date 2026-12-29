# QUEUE — desk

Cards whose defect and whose fix are both in `goreda/bridge`. A lab owns product; these are the bridge's own tools, so
the desk is the claiming seat and the desk is the integrator. The row is written when the card is cut, not when it is
noticed, and it leaves this file only when its landing is recorded in `docs/DISPATCH.tsv`.

| card | claiming seat | cut | packet | landing assertion | state |
| --- | --- | --- | --- | --- | --- |
|implement-a-privacy-certificate-issued-at-intake|desk|2026-12-29 13:00 +03|packets/dia-20261229-1313/implement-a-privacy-certificate-issued-at-intake|`assert test python3 tools/test-check-bridge-privacy-certificate.py` - the three clauses named in SPEC.md|cut, not landed - shape and reproduction green, awaiting delivery|
|pins-tsv-one-name-ten-contracts|desk|2026-12-29 18:45 +03|packets/dia-20261229-1845/pins-tsv-one-name-ten-contracts|`assert test bash packets/dia-20261229-1845/pins-tsv-one-name-ten-contracts/run.sh` - four arms, each measuring an absence: positional read, no PINS_HEADER_UNPLACED, no PINS_UNREAD, no population on the debt line|cut, not landed - the gate reads column position and 518 of 1164 pins rows are invisible to it|
|implement-a-gate-proves-it-can-fail|desk|2026-12-27 11:15 +03|packets/dia-20261227-1115/implement-a-gate-proves-it-can-fail|none yet - cut with no LANDING.txt|cut, not landed - five gates are green behind one mutant, and a vacuous gate must say where its subject lives|
| implement-the-manifest-test-can-reach-its-own-case | desk | 2026-12-25 16:15 +03 | packets/dia-20261225-1615/implement-the-manifest-test-can-reach-its-own-case | `assert test python3 tools/test-check-packet-manifest.py` | closed 2026-12-27 04:30 +03 at the pre-dispatch check - the work is in the tree; see DISPATCH-NOTES for the tip evidence |
| implement-a-gate-must-not-report-against-a-ref-it-cannot-resolve | desk | 2026-12-25 14:37 +03 | packets/dia-20261225-1437/implement-a-gate-must-not-report-against-a-ref-it-cannot-resolve | none yet - cut before the landing rule, the packet carries no LANDING.txt | closed 2026-12-27 04:30 +03 at the pre-dispatch check - the work is in the tree; see DISPATCH-NOTES for the tip evidence |
| implement-the-landing-helper-cannot-land-a-pure-move | desk | 2026-12-25 14:46 +03 | packets/dia-20261225-1446/implement-the-landing-helper-cannot-land-a-pure-move | none yet - cut before the landing rule, the packet carries no LANDING.txt | dispatched 2026-12-27 04:30 +03 to the desk. Fix: compare the two numstats WITH rename detection (`-M`) and read a patch that carries no index lines instead of refusing it; both directions are the acceptance - a pure move must land, and a real delete+add must still read as delete+add. |
|implement-a-bare-component-word-is-not-a-product-path|desk|2026-12-25 15:00 +03|packets/dia-20261225-1500/implement-a-bare-component-word-is-not-a-product-path|none yet - cut before the landing rule, the packet carries no LANDING.txt|superseded by 06474539c - rule 4 counts and prints a path instead of refusing it, so a card whose acceptance is "every path shape stays refused" now asks for what block 2536 forbids; the packet stays where it is|
| implement-a-ledger-pin-that-does-not-resolve-is-red | desk | 2026-12-25 07:55 +03 | packets/dia-20261225-0755/implement-a-ledger-pin-that-does-not-resolve-is-red | none yet - cut before the landing rule, the packet carries no LANDING.txt | base updated 2026-12-27 04:30 +03: `tools/check-pin-follows.py` exists and prints PIN_UNRESOLVED (cat-file -e), but it is wired into no run and its scope is live rows only. The work is to wire it into tools/bridge-prepush.sh and widen it to the pin cells of rows that are not live. |
| implement-the-landing-helper-can-land-a-move | desk | 2026-12-25 08:01 +03 | packets/dia-20261225-0801/implement-the-landing-helper-can-land-a-move | none yet - cut before the landing rule, the packet carries no LANDING.txt | retired 2026-12-27 04:30 +03 - its own witness says the pure move FAILs; the `cannot` card carries the work |

## 2026-12-29 18:50 +03 - declared correction: in2-185's base sentence

The desk's patch corrects `in2-185`'s instruction line, which promised a `files/base-SubtitleTrack.swift` export the
packet does not ship. The correction replaces it with the sha256 that `BASE-SHA256.txt` already carries. The line below
is the declaration `check-cut-is-queued.py` reads: it names the packet, the removed line by its sha256 and its first
characters, and the reason. The gate exempts that one line and nothing else; the added text asks for no work - no path
the removed line did not already name, no digest the packet does not hold.

CORRECTION packets/dia-20261210-1425/in2-185 line="Target tree: goreda/gorav. Source: `Sources/GorAVSubtitles/SubtitleTrack.swift` at gorav main tip 5cb5d9a. Base export: `files/base-SubtitleTrack.swift`, sha256 in BASE-SHA256.txt." :: the packet ships no `files/base-SubtitleTrack.swift` export; the base is named by its sha256 in BASE-SHA256.txt, the pin+sha form, and 22 of the 26 packets in this tree that carry it hold a real return under `returns/<id>` (three the unfilled template, one nothing), so the corrected line says that and adds no work. unresolved-hex(2026-12-29: the gorav pin 5cb5d9a names a commit in the gorav tree, which this repository cannot open)
