# in2-23 font wf (WL-8) glyph geometry r2: whole-wire stamp list for a frame (pure). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift.
Item: Block dia-20261207-1545 row 12, tied to A1: pure glyph geometry for the font-derived wireframe (WL-8). Your WireStroker (in2-10, accepted) stamps one segment. New pure file WireGlyphRun.swift: input = a list of WireShape-style lines (p0, p1, weight 0...1, role) and the glyph metrics; output = the ordered stamp list for the whole frame, with per-role grouping, a cap on the total stamps (parameter, propose one and label it a proposal; when the cap is hit drop the lowest weights first and say how many), nil entries removed with a count, and the variable-font axis value per stamp. No CoreText, no AppKit.
Done = fixtures: 69-edge mesh frame, hand 21-joint frame, mixed weights, cap hit, zero-length and non-finite segments, stamp order stable. Printed table. EXECUTED log.
Command: swift test, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-23/
