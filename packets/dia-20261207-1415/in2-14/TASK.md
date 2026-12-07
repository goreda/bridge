# in2-14 layer_check.py r3: fixes from the 1ns-5 review. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddc.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Your in2-5 v2 files (layer_check.py, fixture, logs) plus returns/1ns-5/REVIEW.md points 1-5: alias GorAVAudioClockSwift to L2 (or fix the map name), classify executableTarget and testTarget as exempt from the upward rule and WARN only on unmapped library targets, read dependencies with platform conditions (.target(name:..., condition:...)), ignore GorAVLab until it exists in Package.swift. Add fixture cases for each: exempt test target depending upward passes, conditioned edge counted, unmapped library warns. Report-only mode must exit 0 with the FAIL list printed.
Done = fixture and real-run logs on gorav-headers-48ebddc, WARN count before and after, the two upward edges still reported. EXECUTED.
Command: python3 layer_check.py ... (state the exact commands in the README)
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-14/
