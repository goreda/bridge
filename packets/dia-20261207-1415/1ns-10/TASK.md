# 1ns-10 M1b: every call site that must carry the generation tag. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddc.
Files here, whole: none (inputs are existing bridge paths named below).
Item: M1b (gorav PLAN.md v6-3). Read-only, from snapshots/LATEST/gorav/Sources and returns/in2-1-r2/SeekLandingStateMachine.swift. List every place in GorAVEmbeddedShell and GorAVPlaybackCore that emits a seek-landing or audio-landing event, or calls into the state machine, with file:line, and say whether the event can arrive late (after a new seek began) and what tag it could carry. This settles change (1) of the r3 packet.
Done = one table of call sites, a verdict per site (tagged, untaggable, needs a tag), file:line for each.
Command: no code run; report as returns/1ns-10/TAG-SITES.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-10/
