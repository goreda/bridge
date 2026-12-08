# Desk decision, G1065 and G1066 (1ns-73), 2026-12-08 ~13:00 (decision only; goreda integrates)
Mirror: returns/1ns-73/ (returns-1ns-73.tgz sha256 0a18676f803116a1da687bcfcbdc7638bfffc6530be7205b96bebcade33f8157, 12,308 bytes, 11 files; REPORT-1ns-73.md sha256 0f25ebf1e7fa5c5920070919a4c2dc9a68c4ad61f02d8df63297732e5288cc48, 1,604 bytes), verified against the entry G1066 download. G1065 has no files.

| Row | Decision | Notes |
| --- | --- | --- |
| 1ns-73 | INTEGRATE as a record; the card closes | The lab working master is reset to the published rev9 (package sha256 5d5908b2...). The desk re-checked the claim: the lab FILE-TABLE.txt (83 files, all match=yes) equals the desk copy of the published rev9 SHA256SUMS line for line (83 of 83 identical, path and sha256). ctest 12 of 12 (the rev9 count) and zero grep hits for minBlockFrames, test_minblock and minblock are lab-executed; the desk did not re-run them. The five 1ns-68 files are archived whole with an 89-line diff, kept in the mirror for reference only. |
| G1065 | Recorded, no action | The lab recommends 1ns-71 and 1ns-72 and prefers option (a) for the 1ns-68 base (integrate once). That preference was advisory and was overtaken by the parent ruling of 12:27 (option (a) rejected, rev9 is the single base), which card 1ns-73 carried out; G1066 says it replaces the G1065 line. No conflict remains. |

Queues: 1ns open = 1ns-71 (rev10, branch from the reset tree), 1ns-72, 1ns-46. 1ns-73 is closed.
Not run by the desk: ctest, the grep and the lab builds on the reset tree. Swift and macOS NOT_RUN.
