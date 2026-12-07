# 1ns-32 diff review of SeekLandingStateMachine r4 against the earlier machine. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. returns/in2-32/SeekLandingStateMachine.swift (r4) against returns/in2-18/SeekLandingStateMachine.swift (r3). List every hunk of the diff with its line numbers and say for each whether it touches the deadline compare, the event or state types, or the embedded tests. Check the author's flagged changes: +inf through .tick is refused now, the gate poll near line 223 still uses >=, a NaN or negative window waits. Cite file:line for each.
Done = a hunk table, the three flagged points with file:line, a count line.
Command: diff -u on the bridge clone; report as returns/1ns-32/MACHINE-DIFF.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-32/
