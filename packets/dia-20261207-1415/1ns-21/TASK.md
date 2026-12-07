# 1ns-21 stale-test batch (WL-15): one consistent port set for the camera checks. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: CameraWireframeChecks.swift, CameraPipChecks.swift, Wireframe.swift, Pose.swift, PipLayer.swift.
Item: Block dia-20261207-1545 row 12, tied to A1. Builds on returns/1ns-2, 1ns-9 and 1ns-15. Produce the full batch in one place: the checks that are stale and portable now (list with test file:line, symbol, tip-side file:line), the ones that need a file the packet does not carry (ThreeDDiskLine, CameraPipFormat, CameraPipServer: say which file declares them in snapshots/LATEST/archive/gor if you can find it), and the ones that are Darwin-only. For each portable one give the replacement text. Whole files for the portable set.
Done = a table, a count line 'portable n, needs-file n, darwin-only n of 75', whole files for the portable set, NOT_COMPILED label.
Command: no code run; return under returns/1ns-21/.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-21/
