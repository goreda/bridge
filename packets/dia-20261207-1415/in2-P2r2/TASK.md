# in2-P2r2 mask edge MaskSmoother, revision 2 (changes from the 1ns audit of H-0761). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Whole files MaskSmoother.swift and P2Fixtures.swift (your P2 return) are attached. Desk decision: revise. Changes: (1) fold P2Fixtures into MaskSmoother.swift: one file, as the packet says. (2) replace the precondition on mask size (line 38) with a resize-or-reset when the size changes. (3) the mean change is measured against the smoothed state (lines 39-41): state in the README whether that is intended or measure against the previous raw frame; goreda decides which, so make it one parameter or one clearly marked line. (4) drop public if the target module is internal. (5) per-check log lines.
Done = the five changes, EXECUTED log with per-check lines.
Command: swiftc MaskSmoother.swift main.swift && ./a.out, print per-check lines.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-P2r2/
