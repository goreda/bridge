# in2-55 DecodePathCounter: first-frame decode line rule (backlog G-002, M1a counter 1). Lab: in2.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main ff37ec0 (public clone). Input: returns/in2-52 (GorAVLogLines.swift public, GorAVLogSink.swift). Depends on G-001 (returned, in2-52).
Files here, whole: none.
Item: add DecodePathCounter.swift as a whole file: `public struct DecodePathCounter` with zeroCopyFrames and cpuFrames (Int), `mutating func note(zeroCopy: Bool, reason: String?) -> String?` that returns the decode line (formatted by GorAVLogLines.decodeLine) only for the FIRST admitted frame after an open and nil afterwards, and `mutating func reset()` called on every open. The reason is passed in by the caller; the counter does not look it up. The first frame prints zero-copy=yes only if that frame took the zero-copy path.
Tests (a separate test file or main.swift of its own, do not edit in2-52's main.swift): first frame yes gives a line with zero-copy=yes; second frame gives nil; first frame no gives a line with the token reason; nil reason prints the default; reset then first frame emits again; counters exact after a mixed run.
Integration note, lab does not do this: Package.swift, the test target registration and the call sites in the shell (team 2, M1a-2).
Done = DecodePathCounter.swift, the test file, the executed log with ALL PASS and the PASS count, Swift 6 and Swift 5 modes. Linux swiftc 6.0.3. macOS NOT_RUN.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/in2-55/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-55/
