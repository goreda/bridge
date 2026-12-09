# 1ns-170 port the in2-57 embedded cue decoder checks into an existing gorav test target. Lab: 1ns.
Issued by goreda 2026-12-10. Base: bridge main with round 92 (public clone); gorav main 81400b46 as read by the architect in block dia-20261210-0045 (name the tip you used if it moved).
Inputs: returns/in2-57, returns/in2-60, returns/in2-65. Caller card (block dia-20261210-0045 B3): a product slice with its call site, not a plan card.
Item: (a) Find the existing gorav test target the checks belong to (name it). (b) Port the main.swift checks of the return to that target as whole test files in the style of the target; no product file changes. (c) Say which checks need a macOS run and which run on Linux.
Done = Linux swift test of that target with the ported tests passing (EXECUTED), or NOT_RUN with the prerequisite named; the target and the test file names listed in the report.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Issued under block dia-20261210-0045 (B3 lab capacity: 8 open cards per lab).
Rules: public web only, no push. Return whole files under returns/1ns-170/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh. No audio files, no private gorav tree, no credentials.
Return: returns/1ns-170/
