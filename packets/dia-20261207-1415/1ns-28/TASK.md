# 1ns-28 review of in2-25..28 returns (composition into WireFrameStep, A1). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. Inputs: returns/in2-25 to in2-28 (whole files; in2-28 changes WireFrameStep.swift from in2-25). Check: (a) in2-28 WireFrameStep.swift differs from in2-25 WireFrameStep.swift only by the fill fields (diff, list every hunk); (b) the r2 and r3 reference copies are used only by test mains, not by product files; (c) every default in Input keeps the r2 output (read the equality tests); (d) the three flagged judgment calls (winding by sorted role name, missing z = 1.0, mesh weight 0.5) appear once each and are parameters; (e) in2-26 and in2-27 take no dependency on any other in2 file.
Done = a table of the five checks with file:line and a count line.
Command: diff, grep on the bridge clone; report as returns/1ns-28/COMPOSE-REVIEW.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-28/
