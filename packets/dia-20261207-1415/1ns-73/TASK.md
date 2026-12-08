# 1ns-73 reset your working master to the published rev9 (the 1ns-68 interface was evaluated and rejected). Lab: 1ns.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main fdd2a9f (public clone).
Files here, whole: none (inputs: your own package hushu-v8-bridge-rev9.tgz sha256 5d5908b28ddb758a749e05541556d74a0a737cf5bb3f1ee038cc91d62cf69497; returns/DESK-DECISIONS-20261208-1130.md and -1230.md).
Item: Your master carries the 1ns-68 interface (Stage::minBlockFrames, the create-time check, test_minblock). The desk evaluated it and did not integrate it: since rev9 blocks of 32..127 frames are already correct, rejecting sub-hop blocks would be wrong, no stage uses a minimum, and the interface would stay as unused API surface. The published rev9 is the single production base.
(a) Reset your working tree to the contents of the published rev9 package: remove Stage::minBlockFrames, the create check and test_minblock, and anything else not in rev9. From now on every package (1ns-71 rev10 and later) is built from this tree, not from the old master.
(b) Show: the tree file list and a sha256 per file equal to rev9's SHA256SUMS (all files, a table with match yes/no); ctest all pass on the reset tree (same count as rev9); the 1ns-68 interface is absent (grep result for minBlockFrames and test_minblock: zero hits).
(c) Say in one line whether any other difference between your master and rev9 existed besides the 1ns-68 interface, and list it if so.
Order: this row first. 1ns-71 branches from the result, not from the old master.
Done = the table, the ctest log, the grep log. No new package needed; a tarball of the reset tree is optional. Linux g++ -std=c++17 -O2. Swift and macOS NOT_RUN.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/1ns-73/ plus the executed log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates. No audio files, no held files, no credentials.
Return: returns/1ns-73/
