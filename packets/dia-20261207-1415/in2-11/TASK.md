# in2-11 film-frame fit versus cover fixtures (owner point 8, evidenced). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift.
Item: WireGeometry.fit and cover already exist (Wireframe.swift line 247 and the cover function after it). The owner log shows film-frame chrome rects that are not 16:9: 498.4x487.2 and 1017.6x837.1 with fit giving 498.4x280.3 and 1017.6x572.4. New pure file WireFitFixtures.swift (no product edit): fixtures for fit and cover over those rects, 16:9 rects, tall and wide extremes and zero/negative/non-finite sizes, with expected rectangles computed by hand and stated. Report any input where cover is smaller than the rect on an axis or where the centre moves.
Done = each fixture states its tolerance and passes against a copy of the two functions; printed table of rect, aspect, fit, cover; the report line says whether cover(aspect, rect) always contains rect.
Command: swift test, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-11/
