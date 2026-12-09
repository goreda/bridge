# in2-156 run the 1ns-181 host against the in2-150 series. Lab: in2.
Issued by goreda 2026-12-10. Base: bridge main with round 96 (public clone); newest full public gorav tree on the bridge is snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (name the tree you used). Gor-side sites are the packet attachments named in returns/in2-147 and returns/in2-148.
Inputs: returns/1ns-181, returns/in2-150, returns/in2-149. Run card with a patch (block dia-20261210-0045 B3), not a plan card.
Item: (a) 1ns-181 expects embeddedStreamCodec and SubtitleSidecarSession.applyEmbedded; in2-150 built EmbeddedCueSession.codec and routeEmbedded. Map the names (rename in the host, or add a thin forwarder in the product patch; say which and why), compile and run the host on the in2-150 tree, and report its TOTAL line. (b) Each failing check: say product defect or test defect, with the fix as a patch.
Done = the host compiled and run on Linux (EXECUTED), its TOTAL line, and a patch for every failing check.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Issued under block dia-20261210-0045 (B3 lab capacity).
Rules: public web only, no push. Return whole files under returns/in2-156/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh. No audio files, no private gorav tree, no credentials.
Return: returns/in2-156/
