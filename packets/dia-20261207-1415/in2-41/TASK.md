# in2-41 WireDrawList: one ordered draw list from the glyph run, mesh fill and hand (A1, WL-8). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-28 (WireFrameFill, WireFrameStep), in2-31 (StampQuads), in2-23 (WireGlyphRun). New pure file WireDrawList.swift: take the glyph-run stamps (as quads) and the mesh fill (brightness and draw order per triangle) and return one ordered list of draw items (kind, source index, vertices, indices, brightness or weight), mesh triangles back to front first, then stamps in run order. No drawing, no clock.
Done = fixtures: empty, stamps only, fill only, both; order stable; counts equal the inputs minus dropped; printed item table for the 8-triangle mesh plus 5 stamps.
Command: swiftc on the files you return, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-41/
