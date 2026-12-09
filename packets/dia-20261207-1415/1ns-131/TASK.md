# 1ns-131 second reader of in2-95 (snapshot package tests on the stacks). Lab: 1ns.
Issued by goreda 2026-12-09. Base: bridge main with round 71 (public clone).
Inputs: returns/in2-95, snapshots/2ddfc14e Package.swift and test sources. Read and re-run only.
Item: (a) sha256sum -c; the test sources in the return against the snapshot (cmp); the nonisolated(unsafe) edits as diffs, and say that no assertion changed. (b) Check the claim that the output of every program on M1 and M2 equals M0 (diff of three out files). (c) Check the failures named as environmental: the fixture directories are missing in the bridge; quote where the program reads them. (d) Say which patches the seven programs cannot cover and what a fixture-driven run would need. (e) Anything the report does not say.
Done = one report, at most 90 lines, English, EXECUTED or NOT_RUN on every claim.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-131/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-131/
