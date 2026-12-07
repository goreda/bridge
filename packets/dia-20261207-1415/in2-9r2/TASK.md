# in2-9r2 mesh triangle table, revision 2 (mirror map corrected). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift.
Item: Desk review of H-0794: your 5/8 triangles and 11 edges without a mirror came from your mirror map, not from the edge table. Recomputed by the desk from the 69 edges of meshEdgeNames at the tip, the correct mirror is: C q <-> C (6-q); LBk <-> RB (3-k); LEr <-> REl; LEl <-> REr; LEt <-> REt; LEb <-> REb; NL <-> NR; CL <-> CR; IL <-> IR; OUk and ODk <-> (3-k); IUk and IDk <-> (1-k). With this map the desk found 0 edges without a mirror. Rerun MeshTriangles.swift and its test with exactly this map (state it in the file), keep the triangle list, degree table, edges-per-triangle and nose/mouth checks, and report any edge or triangle that still lacks a mirror as data. Do not edit the edge table.
Done = the test asserts mirror closure of edges and triangles under the map above, printed tables, EXECUTED log.
Command: swift test, print the tables.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-9r2/
