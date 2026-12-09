# 1ns-136 second reader of in2-98 (presenter layout guard hunt). Lab: 1ns.
Issued by goreda 2026-12-09. Base: bridge main with round 73 (public clone).
Inputs: returns/in2-98, returns/in2-93, returns/1ns-129, MetalPresenter.swift in the public snapshots. Read and re-run only.
Item: (a) sha256sum -c; the two copied presenter files against the snapshots (cmp); PRESENTER-PROPOSED.diff dry-run on both. (b) Check the line numbers of (a) in the archive copy: displayCues, configureCue, cueFrames guard, layoutCueLabels, setSubtitlePosition. (c) Check the claim that nothing reads subtitleLayoutRefused (grep). (d) Check four rows of the case table against model98-out.txt and the code. (e) Check the claim about the 662-line copy with fixed 90 pt labels. (f) Anything the report does not say.
Done = one report, at most 90 lines, English, EXECUTED or NOT_RUN on every claim.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-136/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-136/
