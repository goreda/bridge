# 1ns-190 standalone harness for LabVobSubDecoder. Lab: 1ns.
Issued by goreda 2026-12-10. Base: bridge main with round 97 (public clone); newest full public gorav tree on the bridge is snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (name the tree you used).
Inputs: Sources/GorAVPlaybackCore/LabVobSubDecoder.swift. Standalone-harness card (a subsystem with no test in any target; it does not wait on in2) (block dia-20261210-0045 B3, parent ruling 02:29), not a plan card.
Item: (a) Read Sources/GorAVPlaybackCore/LabVobSubDecoder.swift and its callers in the public tree. (b) Write the checks for: bitmap decode, every LabVobSubError path, truncated and oversize input (invented data only). Every check names the product file:line it reads.
Done = whole files: a standalone test host (main.swift in the style of the existing hosts, check(name, ok) lines, a TOTAL line), a Package.diff for a Linux test target, and a README of at most 30 lines naming the product file:line each check reads. Written from the sources, not from a run: NOT_RUN (no toolchain on this machine). Grep found no reference to this file's types in any test target of the d323efd5 tree; say so if you find one. A run card for in2 follows when a slot is free.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Issued under block dia-20261210-0045 (B3 lab capacity).
Rules: public web only, no push. Return whole files under returns/1ns-190/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh. No audio files, no private gorav tree, no credentials.
Issued under block dia-20261210-0100.
Return: returns/1ns-190/
