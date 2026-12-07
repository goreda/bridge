# 1ns-27 review of in2-18..24 returns (A1: WL-8 and WL-34 pieces). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. Inputs: returns/in2-18 to in2-24 (whole files on this bridge), returns/DESK-DECISIONS-20261207-1630.md. For each return check: (a) every 'unchanged from in2-N' file is byte-identical to the file in returns/in2-N (sha256); (b) the PASS count in TEST-LOG.txt equals the count in the entry text (README); (c) the module reads no clock, file or global state (grep for Date, ProcessInfo, FileManager, print outside main.swift); (d) public API names that would collide if all seven land in one target. Put in2-23 (WL-8) and in2-24 (WL-34) first.
Done = one table per return with a verdict per check and the file:line for any failure; a count line.
Command: sha256sum, grep, diff on the bridge clone; report as returns/1ns-27/IN2-REVIEW.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-27/
