# in2-12 one pure frame step that composes FaceHold, HandDepthStyle and WireStroker. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift, Pose.swift.
Item: Your three accepted returns in2-7, in2-8 and in2-10 are separate files. New pure file WireFrameStep.swift: one function that takes a frame (face pose channels, face box, hand joints with optional z, hand box, wire weight) plus the state from the previous frame and returns the hold decision, the hand bones with width and alpha, and the stamp list for the strokes, calling your three modules. State and output are plain structs. No AppKit, no drawing. Missing hand: output equals the face path only.
Done = fixtures for: no hand, hand over face with a jump (hold), hand without z (flat style), 30 frames in a row with state carried, non-finite input. Printed table. EXECUTED log.
Command: swift test, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-12/
