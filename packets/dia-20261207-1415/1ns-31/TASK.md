# 1ns-31 review of in2-30..34 returns (A1: WL-8 StampQuads, WL-34 FaceHoldMachine r2). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. Inputs: returns/in2-30 to in2-34 (whole files on this bridge). Same four checks as 1ns-27: (a) every 'unchanged from' file is byte-identical to the earlier return (sha256, say which file you compared with); (b) PASS lines in TEST-LOG.txt equal the README count; (c) no Date, ProcessInfo, FileManager or print in any product file, and any test enum or print inside a module file (as 1ns-27 found in SeekLandingStateMachine.swift) with file:line; (d) public type names that collide across all returns/in2-* product files with different bytes. Put in2-31 and in2-34 first.
Done = one table per return, a verdict per check, file:line for each failure, a count line.
Command: sha256sum, grep, diff on the bridge clone; report as returns/1ns-31/IN2-REVIEW-2.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-31/
