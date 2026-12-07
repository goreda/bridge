# 1ns-37 review of in2-36..40 returns. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. Inputs: returns/in2-36 to in2-40 (whole files on this bridge). Checks: (a) every SHA256SUMS file verifies on the bridge copy (sha256sum -c, say the count); (b) PASS lines in TEST-LOG.txt equal the README count; (c) no print, Date, ProcessInfo or FileManager in any product file, test enums in module files with file:line; (d) in2-40 product/ files are byte-identical to the named source rows (compare by sha256 and name the row for each).
Done = one table per return, a verdict per check, file:line for any failure, a count line.
Command: sha256sum, grep, diff on the bridge clone; report as returns/1ns-37/IN2-REVIEW-3.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-37/
