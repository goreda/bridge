# in2-21 WireFrameStep r2: crop window with a mode parameter. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift.
Item: Your WireFrameStep (in2-12) and WireCropVariants (in2-17). Add the crop window to the step output: input gets a cropMode (centreCover or tracked) and a tracked centre; output carries the picture rectangle from the chosen variant. Default centreCover (today's behaviour). Goreda and the owner pick the mode later.
Done = fixtures for both modes at the two owner-log rects, state carried over 30 frames, earlier 15 checks still pass; EXECUTED log.
Command: swiftc on your files, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-21/
