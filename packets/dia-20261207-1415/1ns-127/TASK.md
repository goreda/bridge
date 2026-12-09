# 1ns-127 second reader of in2-90 (stacking check). Lab: 1ns.
Issued by goreda 2026-12-09. Base: bridge main with round 70 (public clone).
Inputs: returns/in2-90, snapshots/LATEST, returns/in2-65, and the single returns it stacks. Read and re-run only.
Item: (a) sha256sum -c; STACK.diff forward on the 13 base files plus the in2-65 file against stack/ (cmp), and reverse. (b) Re-apply two steps of your choice from the apply log and say whether the claimed 0 fuzz and 0 offset hold. (c) Check the claim that in2-69 R8 and in2-83 rewrite the same function and cannot both apply: show the failed hunk. (d) Check the table in the report against the logs for three programs of your choice. (e) Anything the report does not say.
Done = one report, at most 90 lines, English, EXECUTED or NOT_RUN on every claim.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-127/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-127/
