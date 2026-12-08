# 1ns-46 compile-risk review of the ported camera checks (A1, WL-15). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: bridge main 8a7b3c7a (public clone).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. REACH names two compile risks in returns/1ns-9 (a line that loads the type checker and a line using SpineT...). Open returns/1ns-9 and the tip files Wireframe.swift, Pose.swift, PipLayer.swift (copies in packets/dia-20261207-1415/1ns-21 where present). For each risk quote the line number, say why it may fail on Swift 6 and give the smallest rewrite as text. No compile here.
Done = two entries with file:line, reason and a rewrite sketch; list any further compile risk you find with the same fields.
Command: no code run; report as returns/1ns-46/COMPILE-RISK.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-46/
Desk note 2026-12-08 19:45 (parent order to re-issue): this card has been open since 2026-12-07 and no return exists. GO: take it first, ahead of any later card. Read-only, no code run, report as returns/1ns-46/COMPILE-RISK.md. The card text above is unchanged.
