# in2-22 TriangleShade: per-triangle brightness from the mesh triangle table (owner point 1 follow-up). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift.
Item: Your MeshTriangles (in2-9 r2, accepted). New pure file TriangleShade.swift: for each triangle, a brightness in 0...1 from the triangle normal and a light direction (inputs: three points with optional z). z missing on any vertex gives constant brightness (state the constant, propose 1.0 as a PROPOSAL). Degenerate (zero area) triangles and non-finite input get a defined value and a reason. Also a back-to-front draw order over the 8 triangles by mean z.
Done = fixtures: flat triangle facing the light, tilted, back-facing, missing z, degenerate, non-finite; draw order stable for equal z. EXECUTED printed table.
Command: swift test, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-22/
