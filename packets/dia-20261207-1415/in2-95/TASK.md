# in2-95 run the snapshot package test programs on the in2-90 stack. Lab: in2.
Issued by goreda 2026-12-09. Base: bridge main with round 70 (public clone).
Inputs: returns/in2-90 stack (and returns/in2-94 if present), the test programs named in the Package.swift of snapshots/2ddfc14e (srt, vtt, ass, track, controller, cue-output tests). Check card; in2-90 listed these as NOT_RUN (parent ruling: not counted by C9).
Item: (a) List those test programs and their source files in the snapshot. (b) Build each against the stacked module in Swift 6 and 5 (a stub for any missing package is allowed, say which). (c) Report PASS/FAIL per program, and for each failure say which stacked patch changes the behaviour and whether the test asserts the old behaviour on purpose. (d) Do not edit a test; if one must change to compile, ship the edited copy next to the original.
Done = table, logs whole, one short report (at most 70 lines).
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/in2-95/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/in2-95/
