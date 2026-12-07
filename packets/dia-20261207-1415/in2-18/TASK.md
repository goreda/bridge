# in2-18 SeekTagAdapter r2: feeds the wiring plan needs (from 1ns-13). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddc.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Your in2-13 adapter plus returns/1ns-13/M1B-WIRING.md open items. Add to SeekTagAdapter.swift, pure: (1) videoCommitted / videoRefused feeds as adapter calls that take a plain outcome enum (committedAndReset, noChange, other) and return the tagged machine event or a drop reason; (2) an elapsed helper that takes whole seconds plus attoseconds (Swift Duration components) and returns a Double without losing the sub-second part, so the strict 10.0 deadline of r3 is exact; (3) fixtures for both, including 10.0 exactly and 10.000000001.
Done = fixtures for the three additions, the earlier 97 checks still pass, EXECUTED log with per-check lines.
Command: swiftc SeekTagAdapter.swift SeekLandingStateMachine.swift main.swift && ./a.out
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-18/
