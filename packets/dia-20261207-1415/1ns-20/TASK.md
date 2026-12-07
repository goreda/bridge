# 1ns-20 dry-run of the 1ns-13 BEFORE blocks against the snapshot. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddc.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Run on Linux. For every BEFORE block in returns/1ns-13/M1B-WIRING.md, check that the text appears verbatim at the stated lines in snapshots/LATEST/gorav/Sources (whitespace-exact). Table: row, file:line, match or mismatch (first differing line shown). Do not apply the AFTER blocks.
Done = one table and a count line 'matched n of m'.
Command: python3 script (return it as returns/1ns-20/check.py), report as returns/1ns-20/BEFORE-CHECK.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-20/
