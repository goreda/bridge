# 1ns-38 diff review of in2-39 against in2-37 and in2-38. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. returns/in2-39/seek/SeekLandingStateMachine.swift against returns/in2-37/SeekLandingStateMachine.swift, and returns/in2-39/wire/WireFrameStep.swift against returns/in2-38/WireFrameStep.swift. List every hunk with line numbers; say for each whether it touches the new option only (GatePollComparison, CropConfig) or something else. Check that the defaults equal the earlier behaviour by reading the equality fixtures, with file:line.
Done = a hunk table per file, a defaults check with file:line, a count line.
Command: diff -u on the bridge clone; report as returns/1ns-38/IN2-39-DIFF.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-38/
