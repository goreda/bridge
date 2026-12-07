# in2-8 hand with depth cues (owner point 2, pure geometry). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift.
Item: New pure file HandDepthStyle.swift. Today the hand is 21 circles and bone lines, flat (Wireframe.swift lines 86-130, handChains at 92). Write: per bone, a width and an alpha from the mean z of its two joints (nearer = wider and more opaque, bounded, monotonic); a palm polygon as an index list over the palm outline joints (the chain that closes at the wrist) with a winding that is consistent. Define your own HandPoint (x, y, z?, confidence) and keep the 21-joint order of HandJoint in Wireframe.swift. z missing everywhere must reproduce today's flat style exactly (state this with a test).
Done = tests: monotonic width and alpha in z; bounds hold at extreme z; a missing joint breaks the chain like today; z-less input equals flat style; palm polygon has no repeated index and is closed; printed table of width/alpha for z = -1, 0, 1.
Command: swift test, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-8/
