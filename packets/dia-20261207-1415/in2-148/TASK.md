# in2-148 wire FaceHoldMachine r2 into its call site. Lab: in2.
Issued by goreda 2026-12-10. Base: bridge main with round 93 (public clone); the newest full public gorav tree on the bridge is snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (gorav main 81400b46 is the architect's private read, not on the bridge; name the tree you used).
Inputs: returns/in2-34, returns/in2-47, returns/in2-42. Caller or test-port card (block dia-20261210-0045 B3): a product slice with its call site, or a test port into an existing gorav test target; not a plan card.
Item: (a) in2-34 FaceHoldMachine r2 (supersedes the in2-24 machine) has no caller. Find the face hold call site in the public sources, wire the machine in, defaults unchanged; the R1 reference file is TEST-ONLY and stays out. (b) Whole files and a patch against the file named.
Done = Linux swift build of the target that holds the call site, plus that target's tests, plus the call site file:line named in the report. A call site that only compiles on macOS: return its file:line and a patch file for team 2, macOS build NOT_RUN. A call site that is in the gor tree (bridge src/ and snapshots), not in gorav: name file:line and return the patch for the delivery branch.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Issued under block dia-20261210-0045 (B3 lab capacity: 8 open cards per lab).
Rules: public web only, no push. Return whole files under returns/in2-148/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh. No audio files, no private gorav tree, no credentials.
Return: returns/in2-148/
