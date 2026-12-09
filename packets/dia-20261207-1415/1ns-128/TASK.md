# 1ns-128 second reader of in2-92 (WebVTT 6.2 and 6.4 against VTTParser). Lab: 1ns.
Issued by goreda 2026-12-09. Base: bridge main with round 70 (public clone).
Inputs: returns/in2-92, returns/in2-88 (draft copy), returns/in2-89. Read and re-run only.
Item: (a) sha256sum -c; before/ against returns/in2-89 after/ (cmp); FIXES-92.diff forward and reverse (cmp). (b) Read 6.4 lines 3790-4027 of the draft copy (the issuer searched them but did not read line by line) and say whether any step fails or refuses. (c) Check the two class V refusals (lines:0 and the 20-digit lines value) against the syntax text with the rule number. (d) Check the claim that a region without an id is refused by the algorithm or not (the issuer calls the 'must be present' sentence a draft typo): quote the sentences. (e) Spot-check five rows of PROBE-TABLE.md against the swift6 output. (f) Anything the report does not say.
Done = one report, at most 90 lines, English, EXECUTED or NOT_RUN on every claim.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-128/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-128/
