# in2-1r3 gorav M1b seek and audio landing, revision 3 (changes from the 1ns audit of H-0764). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddc.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Whole file SeekLandingStateMachine.swift (your r2) is attached. Desk decision: revise. Changes: (1) make the generation tag required on every event except beginSeek, or state in the README which call sites tag so an untagged late event cannot reach the new seek, and add one test for an untagged late event. (2) Decide >= or > at the deadline (file line 269) and pin the other side in the test (lines 552-554) so the test matches the packet wording 'past the window'. (3) Note the extra cancel honoured in seeking in the README.
Done = the three changes, test log with per-check lines, EXECUTED.
Command: swiftc SeekLandingStateMachine.swift Tests main.swift && ./a.out, print per-check lines.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-1r3/
