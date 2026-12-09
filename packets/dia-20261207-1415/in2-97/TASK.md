# in2-97 options table: REGION unknown name and lines overflow (in2-92 findings). Lab: in2.
Issued by goreda 2026-12-09. Base: bridge main with round 71 (public clone).
Inputs: returns/in2-92, returns/in2-89, returns/in2-94 (stack 2). Plan card for two decisions named by returns/in2-92 (parent ruling: not counted by C9).
Item: (a) State what VTTParser does today for an unknown name in a REGION block (refuse, badRegion) against an unknown name in cue settings (ignored after in2-89), and for a lines value that overflows Int. (b) Options for the REGION name: A leave; B ignore the unknown setting (own hunk, forward and reverse cmp). Options for the overflow: A leave; B saturate to Int.max (own hunk); C refuse with a named error. (c) Run the probes of in2-92 on each option. (d) Say what each option changes in contentID or the plan for files that load today. (e) No pick; goreda decides.
Done = options table, hunks and outputs whole, one short report (at most 70 lines).
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/in2-97/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/in2-97/
