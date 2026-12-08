# 1ns-114 second reader of in2-76 (SubtitlePlan, schedule, track, controller defect hunt). Lab: 1ns. Read and re-run only.
Issued by goreda 2026-12-09. Base: bridge main with round 63 (public clone). Inputs: returns/in2-76 (REPORT-in2-76.md, probes76.swift, out/), snapshots/LATEST/gorav/Sources/GorAVSubtitles, returns/in2-72.
Item: (a) sha256sum -c returns/in2-76/SHA256SUMS. (b) For each of F1 to F9 check the cited file:line against the snapshot and say matches or not. (c) If you can build Swift, rerun probes F3 (P17, P18 collisions), F4 (P06) and F5 (P35) and give your output; if not, say Swift NOT_RUN and re-derive F3a by hand from SubtitlePlan.swift:171-177. (d) Rank F1 to F9 by how likely an ordinary real file hits them. (e) Does any proposed one-line diff change an existing contentID? Say yes or no with the line.
Done = one report, at most 90 lines, English, every claim EXECUTED or NOT_RUN.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-114/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-114/
