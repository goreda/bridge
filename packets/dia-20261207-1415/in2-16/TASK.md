# in2-16 poll diff r2 with both open decisions as parameters (from the 1ns audit of P3). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Your P3 return (returns/in2-P3) is accepted as a base but 1ns-1 found two decisions that belong to goreda: torrentStopped fires .sidebar (file :51-52) although the shipped gate key has no such field (Wireframe.swift:550), and layout uses >= where SidebarUI.swift:232 uses >. Make both one parameter each (enum or Bool, default = today's behaviour), test both sides, rename or drop the 'below tolerance' test as 1ns-1 says. Do not decide them.
Done = tests for both values of each parameter, EXECUTED log with per-check lines.
Command: swiftc on your P3 files, print per-check lines.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-16/
