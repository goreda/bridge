# in2-27 eye rects (D2): pure resolver and log text. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: Wireframe.swift.
Item: Block dia-20261207-1545 D2. vr180-look will publish a per-eye picture rect (eye=L|R x y w h) in the film-frame message; WireGeometry.rects must use the published rects exactly, no drift calculation; if absent, only the left eye plus the log '[wire] eye-rect missing'. Pure file EyeRectResolver.swift: input = optional published L and R rects and the frame size, output = the rect list to draw and the log text '[wire] eyes L=<rect> R=<rect> src=shader' or the missing line. Parsing of the message line 'eye=L x y w h' into a rect (reject non-finite, negative or zero sizes, duplicates: last wins, state it).
Done = fixtures: both present, only L, only R, none, malformed lines, duplicate eye lines, exact equality of the output rect with the published one. EXECUTED printed table.
Command: swift test, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-27/
