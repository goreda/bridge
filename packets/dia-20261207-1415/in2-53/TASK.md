# in2-53 move the in-module SeekLandingTests into the seek-landing test target (backlog row G-013, Swift 6 follow-up F2). Lab: in2.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main f8fa486 (public clone); gorav anchors at 58d81302.
Files here, whole: none (inputs: returns/in2-49/SeekLandingStateMachine.swift, returns/in2-37 for SeekLandingTests.swift and ExactElapsed and SeekTagAdapter, returns/in2-39/seek main.swift).
Item: SeekLandingStateMachine.swift must contain the state machine only. Return as whole files: the machine file with the in-module SeekLandingTests removed (no public API change), and the test host main.swift of the seek-landing-tests target that now hosts the tests, with the failure counter as a final class or nonisolated(unsafe) so a forced swift-version 6 build passes.
Tests: forced -swift-version 6 build passes; plain and -swift-version 5 builds give ALL PASS; the list of test cases is unchanged (print the case count before and after, 174 PASS is the in2-49 number).
Integration note, lab does not do this: copying the files into the gorav tree and any Package.swift change.
Done = the two whole files, the unified diff against returns/in2-49/SeekLandingStateMachine.swift, three executed logs (swift 6, plain, swift 5). Linux swiftc 6.0.3. macOS NOT_RUN.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/in2-53/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-53/
