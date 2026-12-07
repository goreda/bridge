# 1ns-44 WireDefaults table against the module sources (A1, WL-8 and WL-34 defaults). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: bridge main 8a7b3c7a (public clone).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. returns/in2-45/test.log has 24 default rows, each with a file:line. For each row open the named file in returns/in2-43/product and check that the line holds the declaration and that the value shown is the one in the source. Rows with a wrong line or value go in a list.
Done = 24 verdicts with the source line text cited by line number, a count line, and the wrong ones listed (or none).
Command: grep -n and sed on the clone; report as returns/1ns-44/DEFAULTS-CHECK.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-44/
