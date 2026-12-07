# in2-38 WireFrameFill r2: winding as a parameter and the missing equality case. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-28, returns/1ns-28/COMPOSE-REVIEW.md. Make triangle winding (sorted role order or reversed) a parameter of the fill, default unchanged, and add the equality case the review found missing: non-empty meshZ with fill nil equals the r3 output. The 20 earlier checks stay.
Done = 20 earlier PASS unchanged, new fixtures for reversed winding (brightness sign flips for a flat triangle facing the light) and the missing case.
Command: swiftc on the returned files, print the case table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-38/
