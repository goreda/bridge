# in2-37 move the embedded test enum out of the product machine file. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-32 (SeekLandingStateMachine.swift r4). returns/1ns-27 found a public enum SeekLandingTests with print calls inside the module file (about lines 327-660 in the r3 copy). Return the machine without the test enum and a SeekLandingTests.swift that holds it, so the product target has no test code and no print. Behaviour and the 164 checks unchanged.
Done = diff of the machine shows only removed test lines; 164 PASS unchanged; grep for print in the machine file is empty.
Command: swiftc on the returned files, print the case table and the grep result.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-37/
