# in2-162 return: standalone harnesses 1ns-186..189 run
Bridge tip 81ba55a1 (round 105 pull, read 00:45 UTC). Tree: public snapshot gorav-d323efd5 clean copy + kits/ at root + the four Package.diff files of 1ns-186..189 (each adds one executableTarget; no other Package.swift change; verified by diff). No product change, no check weakened. Linux Swift 6.0.3.

1. lab-ptsduration-tests (1ns-186) - build EXECUTED after fixing 3 TEST DEFECTS in the published host (fixed whole file: fixed/lab-ptsduration-tests-main.swift; semantics unchanged):
   (a) :56 multi-line [UInt8] expression hit "the compiler is unable to type-check this expression in reasonable time" - split into two statements, same bytes.
   (b) :64-72 B-section and (c) :99-103 S-section: LabRational init/operators throw but the calls were not marked try (the file's own R-section uses try!) - added one try! per check expression, same comparisons.
   Run EXECUTED: the process TRAPS (SIGILL, "load from misaligned raw pointer") in the B-section - PRODUCT DEFECT: Sources/GorAVPlaybackCore/LabPTSDuration.swift:110 (u32; same pattern :113 i32) does p.load(fromByteOffset: o, as: UInt32.self) at arbitrary byte offsets; Data storage is not guaranteed 4-byte aligned, so the load traps. R/P-section checks emitted no FAIL lines before the trap; B/S checks and the TOTAL line were never reached. On Darwin this typically survives by allocator alignment but is outside the API contract. Reported, not fixed (card: no product change).
2. lab-hls-playlist-tests (1ns-187) - EXECUTED: TOTAL 50 PASS 0 FAIL.
3. sidecar-plan-tests (1ns-188) - EXECUTED: TOTAL 29 PASS 0 FAIL.
4. lab-crop-engine-tests (1ns-189) - EXECUTED: TOTAL 37 PASS 1 FAIL.
   FAIL T4-shrink-holds-first = TEST DEFECT (off-by-one in the harness): the harness treats the window-aging frame as not counting toward the shrink hold, but the product counts every persistent tighter frame from the first one (LabCropEngine.swift:207-209: count starts at 1 on the first tight frame, shrink at count >= shrinkHold=2), matching the doc comment :163-164. T5 passing confirms the shrink landed exactly one frame earlier than the harness expected. Product behaves as documented; no product change.
NOT_RUN: cross-check of T4 against kits/n10-cropdetect (the C witness LabCropEngine.swift:4-6 cites) - that kit is not on the bridge; the classification rests on the product source and its own doc comment.
Judgment calls: the 186 host fixes above; the T4 classification. Logs: build-186..189.log, run-186-crash.log, run-187..189.log.
