# 1ns-45 REACH audit 3 against the bridge files and the recorded shas. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: bridge main 8a7b3c7a (public clone).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. REACH.md at 8a7b3c7a: for every row check that the return folder exists, that the sha256 or file counts named in the row match the folder, and that every integrated sha cell has a form of a git sha with its branch or lane named. Report rows missing a folder, rows whose count or sha differs, and rows still saying none that a newer row replaces.
Done = table of mismatches (or none), a count line 'rows <n>, matched <m>'.
Command: grep, sha256sum, ls on the clone; report as returns/1ns-45/REACH-AUDIT-3.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-45/
