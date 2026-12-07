# in2-10 font-derived wireframe stroker geometry (owner point 10, pure part). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift.
Item: New pure file WireStroker.swift for the experimental 'font derived wf'. Segment (p0, p1, lineWidth) plus glyph metrics (advance width, glyph height and width of the | glyph, ascent, descent) in, one stamp out: translation, rotation and the two scales that stretch the vertical | glyph over the segment (length axis = segment length / glyph height, width axis = lineWidth / glyph width). Also a mapping from the wire weight (0...1, WireWeight in Wireframe.swift line 481) to a variable-font axis value between a given min and max (clamped, monotonic). Zero-length, non-finite and non-positive-metric input return nil. No CoreText, no AppKit: the macOS drawing step stays with goreda.
Done = fixtures: horizontal, vertical, 45 degree and reversed segments (stamp covers p0..p1 end to end within 1e-9); nil cases; axis mapping endpoints and monotonic; printed stamp table.
Command: swift test, print the stamp table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-10/
