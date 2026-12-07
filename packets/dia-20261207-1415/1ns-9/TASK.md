# 1ns-9 test port: CameraWireframeChecks.swift against the tip files. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: CameraWireframeChecks.swift, Wireframe.swift, Pose.swift, PipLayer.swift.
Item: Your return 1ns-2 listed 6 stale checks (#1-#6) and the pip placement check (#12). Port them: whole file CameraWireframeChecks.swift with the five-flag arrays, the explicit faces<T> type, and a new CameraPipLayoutChecks.swift holding the PipLayer placement check ported to CameraPipLayout.frame (345.6 x 194.4 for the 1440 area). Leave #7 (ThreeDDiskLine) and the CameraPipFormat/Server checks as they are with a comment. Whole files only.
Done = the two files, every changed line listed with old and new, NOT_COMPILED label with the prerequisite.
Command: no code run; return under returns/1ns-9/.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-9/
