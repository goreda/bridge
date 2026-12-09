# 1ns-118 second reader of in2-81 (cue delivery, cue output, WebVTT defect hunt). Lab: 1ns. Read and re-run only.
Issued by goreda 2026-12-09. Base: bridge main with round 64 (public clone). Inputs: returns/in2-81, snapshots/LATEST/gorav/Sources/GorAVSubtitles.
Item: (a) sha256sum -c, and say whether the 11 src files equal the snapshot files by cmp (the report says 10). (b) Check the cited file:line of F1 to F7 against the snapshot. (c) F2: from SubtitleCueDelivery and EmbeddedCuePacket text alone, say by hand which identity two successive packets get, and whether the ASS path differs. (d) F7: say which of the refusals in V04, V10, V15, V16, V26 are written into the VTTParser header comment as intended. (e) Rank F1 to F7 by how likely an ordinary real file or session hits them. (f) Does any proposed diff change a contentID or a delivered event? Say yes or no with the line.
Done = one report, at most 90 lines, English, EXECUTED or NOT_RUN on every claim.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-118/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-118/
