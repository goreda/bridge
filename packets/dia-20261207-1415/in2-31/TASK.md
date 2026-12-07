# in2-31 stamp quads: WireGlyphRun stamps to vertices and indices (A1, WL-8). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-23 (WireGlyphRun, WireStroker). New pure file StampQuads.swift: for each stamp give 4 vertices (own Vec2 type, view coordinates) and 6 triangle indices, in stamp order, from translation, rotation and the two scales the stamp carries. Cap and group order from WireGlyphRun stay as they are. No drawing, no CoreText.
Done = fixtures: horizontal, vertical, 45 degree, reversed stamp (corners within 1e-9 of the stroke ends); empty list; 256 stamps give 1024 vertices and 1536 indices; non-finite stamp dropped and counted; printed vertex table for 3 stamps.
Command: swiftc StampQuads.swift main.swift && ./a.out, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-31/
