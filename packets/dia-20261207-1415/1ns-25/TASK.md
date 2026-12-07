# 1ns-25 locate the files the stale camera checks need (ThreeDDiskLine, CameraPipFormat, CameraPipServer). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. Returns/1ns-21 lists 6 needs-file checks (ThreeDDiskLine; CameraPipFormat; CameraPipServer). Search snapshots/LATEST/archive/gor for the declarations of these three types (not the Camera/ directory if it is held; if the only declaration is in a held file, say 'held' and stop for that type). For each found: file:line, signature, and whether the test text still matches it.
Done = one row per type with file:line or 'not on the bridge' and the port text for the checks that now match.
Command: no code run; report as returns/1ns-25/NEEDS-FILE.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-25/
