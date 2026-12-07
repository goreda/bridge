# in2-36 layer_check r4: the five fixes from returns/1ns-5/REVIEW-r2.md. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-14 (layer_check.py, run_fixtures.py, fixtures), returns/in2-20 (layer-check.sh), returns/1ns-5/REVIEW-r2.md. Apply findings F1 (a clean fixture with exit 0 and FAIL=0 plus a check), F2 (WARN and exit 2 on zero parsed edges or skipped elements), F3 (anchor the targets array), F8 (real line numbers in FAIL and WARN), F9 (wrap main, exit 3 on crash). F4 (layer of BridgeDemux and StereoLookNativeContract) stays open; do not decide it.
Done = all earlier fixture checks pass unchanged, one new check per finding, an exit-code table.
Command: python3 run_fixtures.py and sh ci/layer-check.sh on the files you return; print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-36/
