# in2-39 one-parameter versions of the gate-poll strictness and the crop model. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-16 (PollDiff), in2-18, in2-21, in2-17. Two small pure changes with defaults unchanged: the frame0 gate poll strictness (>= or >) as one Config value, and the crop model (centreCover or tracked) already in WireFrameStep as one named Config. Return whole files, fixtures that show both settings.
Done = defaults give the earlier outputs on every earlier check; each new setting has a fixture pair.
Command: swiftc on the returned files, print the case table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-39/
