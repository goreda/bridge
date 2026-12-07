# in2-25 WireFrameStep r3: compose WireGlyphRun (WL-8) and FaceHoldMachine (D3). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift, Pose.swift.
Item: Your in2-12 step, in2-23 WireGlyphRun and in2-24 FaceHoldMachine. Compose them in WireFrameStep.swift r3: the step input gets the face state (fail / hand overlap / confidence) and an elapsed-ms clock value; the output carries the hold decision with its log text, the stamp list from WireGlyphRun for all bones and mesh edges, and the crop window as before. Default behaviour equals r2 when the new inputs are absent.
Done = fixtures: face fail then recovery after 3 good frames, hand overlap hold, conf below 0.4 hold, stamp count with and without cap, absent new inputs equal r2 output, 30 frames with carried state. EXECUTED log, earlier checks still pass.
Command: swiftc on your files, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-25/
