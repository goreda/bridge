# 1ns-125 second reader of in2-91 (sweep edge cases, issueCount). Lab: 1ns.
Issued by goreda 2026-12-09. Base: bridge main with round 69 (public clone).
Inputs: returns/in2-91, returns/in2-83, returns/1ns-120. Read and re-run only.
Item: (a) sha256sum -c; before/ against returns/in2-83 after/ (cmp); h1, h2 and FIXES.diff forward and reverse (cmp). (b) Hunk 1: show by hand that limit + 1 is the only add on the limit and that limit < Int.max guards it; say what happens at Int.max and Int.max minus 1. (c) Hunk 2: read the Fenwick tree line by line (the issuer did not): index range, the coordinate compression, ties, the predicate equal to the old pair predicate; follow two small lists by hand and compare with the old loop count. (d) Is issueCount consistent with issues.count when not truncated, and what does it say when truncated? (e) Anything the report does not say.
Done = one report, at most 90 lines, English, EXECUTED or NOT_RUN on every claim.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-125/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-125/
