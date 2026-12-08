# in2-56 PresentSampler: one sample per accepted present and the heartbeat line (backlog G-003, M1a counter 2). Lab: in2.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main ff37ec0 (public clone). Input: returns/in2-52 (GorAVLogLines.swift with P95Window, GorAVLogSink.swift). Depends on G-001 (returned, in2-52).
Files here, whole: none.
Item: add PresentSampler.swift as a whole file: `public struct PresentSampler` wrapping P95Window, with `mutating func noteSubmit(issued: Double, completed: Double)` (one sample per accepted present, duration = completed minus issued in seconds, the window per the formatter rules) and `func heartbeatLine(now: Double) -> String?` that returns the present line from GorAVLogLines.presentLine or nil on an empty window. Negative or non-finite samples are not added and are counted as dropped (droppedCount).
Tests (a separate test file or main.swift of its own, do not edit in2-52's main.swift): one sample per accepted present; window expiry at exactly 10 s; heartbeat nil on an empty window; negative, NaN and infinite samples counted as dropped with the exact count; line format equal to the formatter output.
Integration note, lab does not do this: Package.swift, the test target registration and the call sites in the presenter (team 2, M1a-3).
Done = PresentSampler.swift, the test file, the executed log with ALL PASS and the PASS count, Swift 6 and Swift 5 modes. Linux swiftc 6.0.3. macOS NOT_RUN.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/in2-56/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-56/
