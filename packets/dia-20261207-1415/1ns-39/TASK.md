# 1ns-39 check the in2-40 leave-out list against the desk decisions. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. returns/in2-40/FILE-LIST.md and README.md name which file to use and which to leave out per file name. Check each choice against returns/DESK-DECISIONS-20261207-1745.md and the latest returns (in2-34, in2-37, in2-38, in2-39) and list every name where a newer return exists than the one chosen. Cite file:line.
Done = a table per file name with chosen row, newest row, and a match or not column, plus a count line.
Command: grep and sha256sum on the bridge clone; report as returns/1ns-39/FILELIST-CHECK.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-39/
