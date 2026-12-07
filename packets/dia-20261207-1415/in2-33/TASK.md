# in2-33 end-to-end 90-frame fixture over the in2 modules (pure test file). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-28 (WireFrameStep, WireFrameFill), in2-26 (HandInputChoice), in2-27 (EyeRectResolver). New pure file Wire90Frames.swift (test support, no product use): a deterministic 90-frame script (hand dropouts, face overlap, eye rect lines, mesh z) and a main that runs the step, the hand choice and the eye resolver together, printing per-frame hold state, buffer choice, stamp count, eye line.
Done = same output twice in one run (determinism), frame 0 and frame 89 lines stated, counts add up (stamps + capped + removed = input) on every frame.
Command: swiftc on the files you return, print the 90-line table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-33/
