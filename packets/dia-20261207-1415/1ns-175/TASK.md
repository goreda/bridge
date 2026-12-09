# 1ns-175 port the in2-34 FaceHoldMachine r2 checks into an existing gorav test target. Lab: 1ns.
Issued by goreda 2026-12-10. Base: bridge main with round 93 (public clone); the newest full public gorav tree on the bridge is snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (gorav main 81400b46 is the architect's private read, not on the bridge; name the tree you used).
Inputs: returns/in2-34, returns/in2-47. Caller or test-port card (block dia-20261210-0045 B3): a product slice with its call site, or a test port into an existing gorav test target; not a plan card.
Item: (a) Find the existing gorav test target the checks belong to (name it). (b) Port the main.swift checks of the return to that target as whole test files in the style of the target; no product file changes. (c) Say which checks need a macOS run and which run on Linux.
Done = Linux swift test of that target with the ported tests passing (EXECUTED), or NOT_RUN with the prerequisite named; the target and the test file names listed in the report. If no existing gorav test target is a home (the module's caller is in the gor tree), say so in one line with the file:line of the nearest candidate and stop; no new target.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Issued under block dia-20261210-0045 (B3 lab capacity: 8 open cards per lab).
Rules: public web only, no push. Return whole files under returns/1ns-175/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh. No audio files, no private gorav tree, no credentials.
Return: returns/1ns-175/
