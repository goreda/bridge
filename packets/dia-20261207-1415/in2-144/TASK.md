# in2-144 wire the embedded cue decoder into the embedded subtitle path. Lab: in2.
Issued by goreda 2026-12-10. Base: bridge main with round 92 (public clone); gorav main 81400b46 as read by the architect in block dia-20261210-0045 (name the tip you used if it moved).
Inputs: returns/in2-57, returns/in2-60, returns/in2-70. Caller card (block dia-20261210-0045 B3): a product slice with its call site, not a plan card.
Item: (a) in2-57 EmbeddedCuePacket decoder (with the ASS fixes of in2-61 to in2-65 and in2-70) has no caller on the embedded subtitle path. Wire it in; the six lab judgment calls of in2-57 stay as stated. (b) Whole files only, with a patch against the gorav file named.
Done = Linux swift build of the gorav target that holds the call site, plus that target's tests, plus the call site file:line named in the report. If the call site only compiles on macOS, say so and return the call site file:line and the patch as a file for team 2; label the macOS build NOT_RUN.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Issued under block dia-20261210-0045 (B3 lab capacity: 8 open cards per lab).
Rules: public web only, no push. Return whole files under returns/in2-144/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh. No audio files, no private gorav tree, no credentials.
Return: returns/in2-144/
