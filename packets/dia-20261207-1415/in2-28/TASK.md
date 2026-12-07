# in2-28 WireFrameStep r3 part 2: TriangleShade into the mesh output. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift.
Item: Your in2-12 step and in2-22 TriangleShade, in2-9 r2 MeshTriangles. Add an optional mesh-fill output to WireFrameStep.swift (separate file WireFrameFill.swift if the step file would pass 400 lines): per triangle a brightness and the back-to-front draw order. Off by default; with fill off the output equals the earlier step output byte for byte.
Done = fixtures: fill off equals earlier output, fill on with z, fill on without z (constant brightness), draw order stable. EXECUTED.
Command: swiftc on your files, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-28/
