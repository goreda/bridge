# 1ns-30 public-safety scan of the bridge tree. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. Scan every tracked file in the bridge clone (returns/, packets/, snapshots/ excluded unless a path outside snapshots/ names it) for: credentials or key-shaped strings, absolute home paths of a real user, email addresses or phone numbers, licensed font names with file bytes, binaries (file(1) not text). List path and category only, never the matching text. Say how many files were scanned and which categories were empty.
Done = a table of path and category, a scanned count, an empty-categories line.
Command: grep -rIlE and file(1) on the clone; report as returns/1ns-30/PUBLIC-SCAN.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-30/
