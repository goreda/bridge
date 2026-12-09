# 1ns-124 second reader of in2-89 (VTTParser fix, three hunks). Lab: 1ns.
Issued by goreda 2026-12-09. Base: bridge main with round 69 (public clone).
Inputs: returns/in2-89, returns/in2-88, returns/1ns-123. Read and re-run only.
Item: (a) sha256sum -c; before/ against snapshots/LATEST VTTParser.swift (cmp); each hunk and FIXES.diff forward and reverse (cmp); the three hunks in sequence against after/. (b) Hunk 1: say by hand whether STYLE or REGION followed by other characters (STYLEX, STYLE x, REGIONS) still falls through to the cue path, and what a note line like 'STYLE' inside a cue payload does. (c) Hunk 2: for every setting name that is empty, has a colon only, or repeats an unknown name, say what the loop does; check the seen-set is not touched for unknown names. (d) Hunk 3: say what the cue gets for lines and whether textContainsArrow still runs. (e) Recount the changed files in the logs: C24 C25 C27 C36 M46 M50 U01 change, and no other. (f) Anything the report does not say.
Done = one report, at most 90 lines, English, EXECUTED or NOT_RUN on every claim.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-124/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-124/
