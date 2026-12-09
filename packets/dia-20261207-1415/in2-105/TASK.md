# in2-105 fix card: stale comments in the stacked subtitle module. Lab: in2.
Issued by goreda 2026-12-09. Base: bridge main with round 74 (public clone).
Inputs: returns/in2-94 stack2 (14 files), returns/in2-104 (it names header lines 13-14 of VTTParser as stale too). Fix card for a defect named by returns/in2-104 (parent ruling: not counted by C9).
Item: (a) Read every comment block of the 14 stacked files and list each comment that no longer matches the code after the stacked patches (file:line, the claim, the code). (b) Give comment-only hunks, applied on top of returns/in2-104 COMMENT-FIX.diff, each alone and together; forward and reverse cmp; confirm that only comment lines differ and that swiftc -parse accepts the files. (c) Do not change any code line, and do not pre-judge the open decisions D1 to D7.
Done = hunks and a list, one short report (at most 60 lines).
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/in2-105/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/in2-105/
