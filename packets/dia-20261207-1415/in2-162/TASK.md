# in2-162 run the standalone harnesses 1ns-186..189. Lab: in2.
Issued by goreda 2026-12-10. Base: bridge main with round 101 (public clone); newest full public gorav tree on the bridge is snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (name the tree you used; the delivery tip is newer and its gorav files named below are on gorav main, not all in this snapshot).
Inputs: returns/1ns-186, 187, 188, 189 (main.swift, Package.diff, README each). Test port into new targets of the gorav Package (modules with no test target) (block dia-20261210-0100 B3/B4), not a plan card.
Item: Apply each Package.diff, build and run lab-ptsduration-tests, lab-hls-playlist-tests, sidecar-plan-tests and lab-crop-engine-tests.
Done = swift build and swift run of each target on Linux Swift 6.0.3 in a copy of the public tree, with the Package.diff applied, the log of each run in the return, and for every FAIL one line: test defect or product defect, with the product file:line. No product change, no weakening of a check to get green. A target that cannot build on Linux (missing header or framework): name it in one line and stop for that target.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Issued under block dia-20261210-0045 (B3 lab capacity: 8 open cards per lab).
Rules: public web only, no push. Return whole files under returns/in2-162/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh. No audio files, no private gorav tree, no credentials.
Return: returns/in2-162/
