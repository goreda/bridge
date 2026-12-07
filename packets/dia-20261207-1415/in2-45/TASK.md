# in2-45 WireDefaults.swift: every in2 default in one struct with a printed table. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: product files in returns/in2-* named in returns/in2-40/FILE-LIST.md. New pure file WireDefaults.swift that holds, as one struct, every default the in2 modules ship (stamp cap, axis range, line width, mesh weight, missing z, face confidence and overlap thresholds, leave count, priority, winding, crop mode, gate-poll comparison, hand tie rules) read from the modules themselves, not retyped, plus a printed table of name, value, source file:line. Goreda picks from this table; do not choose.
Done = the table prints, every value is read from a module symbol (no literal copy), and a test fails if a module default changes.
Command: swiftc on the files you return, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-45/
