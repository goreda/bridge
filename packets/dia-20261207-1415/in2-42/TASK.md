# in2-42 final composed step: in2-34 machine, in2-38 fill, in2-39 crop, rerun the 90-frame fixture. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-34, in2-38, in2-39/wire, in2-33, in2-26, in2-27. Build WireFrameStep from the newest pieces (FaceHoldMachine r2, WireFrameFill r2, CropConfig) with no change to defaults, then rerun the in2-33 90-frame script on it. Return only changed files and the new log; name which in2-33 output lines differ from its own log, if any.
Done = the 90-frame table equals the in2-33 table, or the differing lines are listed; all earlier checks of each piece pass.
Command: swiftc on the files you return, print the table and the diff against the in2-33 log.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-42/
