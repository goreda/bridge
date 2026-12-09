# in2-104 fix card: stale header comment of VTTParser after in2-89 H2. Lab: in2.
Issued by goreda 2026-12-09. Base: bridge main with round 73 (public clone).
Inputs: returns/in2-94 stack2/VTTParser.swift, returns/1ns-135 (notes). Fix card for a defect named by returns/1ns-135 (parent ruling: not counted by C9).
Item: (a) Show the header comment (about lines 21-22) that says unknown setting names refuse. (b) Patch the comment only so it says cue settings skip unknown names and REGION settings refuse them (state it as today's behaviour; do not pre-judge in2-97). (c) Forward and reverse cmp; confirm the file differs from stack 2 in comment lines only.
Done = one diff, at most 30 lines of report.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/in2-104/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/in2-104/
