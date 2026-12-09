# 1ns-135 hunt: leniency table of the three subtitle parsers (unknown names, bad values). Lab: 1ns.
Issued by goreda 2026-12-09. Base: bridge main with round 72 (public clone).
Inputs: snapshots/LATEST/gorav/Sources/GorAVSubtitles (ASSParser, SRTParser, VTTParser), returns/in2-89, in2-92, in2-97, in2-74, in2-70. Reading card (parent ruling: hunt allowed, not counted by C9).
Item: (a) For each parser list, with file:line, what it does on: an unknown field or setting name, a bad value in a known field, a duplicate field, an empty text payload, a missing optional header. (b) Put the answers in one table with three columns (ASS, SRT, VTT after the stacked patches). (c) Mark every row where two parsers disagree for the same kind of input and say if a spec or the file format explains it. (d) No patch and no pick.
Done = one table plus short notes, at most 70 lines.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-135/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-135/
