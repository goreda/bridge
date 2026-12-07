# 1ns-41 line-by-line check of layer_check.py r4 against the F1..F9 claims. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. returns/in2-36/layer_check.py against returns/1ns-5/REVIEW-r2.md findings F1, F2, F3, F8, F9 and the claims in returns/in2-36/README.md. For each finding quote no code, give the line numbers that implement it and say whether the fixture that covers it exists in returns/in2-36 (fixture-clean, fixture-zero, fixture-anchor, fixture-r3). Name any finding that has no covering fixture.
Done = one row per finding with script lines and fixture, and a count line.
Command: grep -n and read on the bridge clone; report as returns/1ns-41/LAYERCHECK-R4.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-41/
