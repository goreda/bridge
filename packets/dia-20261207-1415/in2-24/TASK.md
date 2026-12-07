# in2-24 face-hold state machine (D3 / B5) as a pure function with fixtures. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Pose.swift, Wireframe.swift.
Item: Block dia-20261207-1545 D3 and row 12. Your FaceHold (in2-7) is one decision. Write the state machine around it in FaceHoldMachine.swift: states tracking and holding(reason). Hold when the face fails (no pose), the face box overlaps a hand box, or landmark confidence < 0.4; while holding keep the last good face shape and update only the head pose channels; leave hold after 3 consecutive good frames; the reason is fail, hand or conf (priority order stated by you: propose one and label it a proposal). Output carries the log text '[face] hold reason=<fail|hand|conf> ms=<n>' built from the elapsed time in ms. Pure structs, injected clock values (no Date).
Done = fixtures: each of the three reasons, reason change during a hold, exactly 3 good frames to leave (2 stay held), hold elapsed ms in the log text, head pose still updating while held, non-finite input. EXECUTED log.
Command: swift test, print the case table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-24/
