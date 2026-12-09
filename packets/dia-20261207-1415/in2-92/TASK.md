# in2-92 WebVTT sections 6.2 and 6.4 against VTTParser (region parsing and cue text parsing, unread so far). Lab: in2.
Issued by goreda 2026-12-09. Base: bridge main with round 69 (public clone).
Inputs: returns/in2-88 (Editor's Draft source copy), returns/in2-89 after/VTTParser.swift. Fix-or-hunt card for a gap named by returns/1ns-123 (f3): 6.2 and 6.4 were read by no one (parent ruling: real findings may get cards, not counted by C9).
Item: (a) Read 6.2 (region parsing) and 6.4 (cue text parsing) in the draft copy. (b) For each rule that makes input valid or that the algorithm tolerates, say what VTTParser after in2-89 does (load, refuse, which error), with file:line. (c) Build probe files for every refusal you find (at most 40), run them on Swift if available, label NOT_RUN if not. (d) If a refusal of valid input exists, give a patch as hunks, each alone, forward and reverse checked. (e) Say plainly if there is none.
Done = patch if any, probes and outputs whole, one short report (at most 80 lines).
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/in2-92/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/in2-92/
