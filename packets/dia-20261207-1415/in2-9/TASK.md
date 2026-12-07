# in2-9 fixed mesh triangle table from the approved edge table (owner point 1). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift.
Item: The mesh is already a fixed edge table (meshEdgeNames, Wireframe.swift line 345, roles built in meshRoles at 361). New pure file MeshTriangles.swift: derive the triangle faces (every 3-cycle of the edge graph) as a role-name table, so a later step can fill or shade the surface. Then audit the table: left/right mirror symmetry (C q <-> C 6-q, LB/RB, LE/RE, OU/OD/IU/ID mirrored, NL <-> NR, CL <-> CR), degree per role, edges per triangle (each edge in at most 2 triangles), no edge between a nose role (NL NR NT) and a mouth role (OU OD IU ID IL IR CL CR). Report violations as data; do not edit the edge table.
Done = the triangle list, the symmetry check, degree table and the violation list (empty or not) printed by one command; tests assert the invariants that hold today and list the ones that do not.
Command: swift test, print the tables.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-9/
