# 1ns-2 stale-test review of the camera wire and pip checks. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: CameraWireframeChecks.swift, CameraPipChecks.swift, Wireframe.swift, Pose.swift, PipLayer.swift.
Item: Read-only. Find every call, type or member in CameraWireframeChecks.swift and CameraPipChecks.swift that no longer exists or has a different signature in Wireframe.swift, Pose.swift or PipLayer.swift (these are the tip files). One line per stale reference: test file:line, symbol, what the source has now (file:line), and a one-line fix (a port, not a rewrite).
Done = the list is complete for both test files, every line cites both sides, and a count line reads 'stale <n> of <m> checks'. Label NOT_COMPILED: no compiler on a Mac here.
Command: no code run; report as returns/1ns-2/STALE.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-2/
