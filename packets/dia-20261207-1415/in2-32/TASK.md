# in2-32 SeekLandingStateMachine r4: integer (seconds, attoseconds) deadline compare. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-1-r2 and in2-18 (SeekLandingStateMachine.swift, SeekTagAdapter.swift; the r3 bytes are listed in in2-29 MISSING-ON-BRIDGE, use the in2-18 copy). The machine takes elapsed time as Double; in2-18 showed a Double at 10 s cannot tell 10 s + 1 attosecond from 10.0. Write r4 so the strict landing deadline compares an integer (seconds, attoseconds) pair, keeping the Double entry point as a wrapper. State and event types stay as they are.
Done = the earlier 97 checks pass unchanged; new fixtures: 10 s + 1 attosecond is past the deadline, 10 s + 0 is not, wrapper at 10.0 equals the old result, negative and non-finite input refused.
Command: swiftc on the files you return, print the case table; note any claim you could not run.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-32/
