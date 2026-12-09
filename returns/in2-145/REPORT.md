# in2-145 return: GatePollComparison (in2-39) at the frame0 gate poll site. Builds on in2-139.

Bridge last read: 2026-12-09 21:58 UTC (tip 03aae2ac). Lab in2. Patches only.

## Base tip and dependency (flag)
Cards name gorav main 81400b46, not on the bridge; used d323efd5 (snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a). The frame0 gate poll site only exists after the in2-139 wiring (the shipped closure at GorAVEmbeddedSession.swift:1037-1050 polls the pump anchor, it does not run the machine). So this card is an increment ON TOP OF in2-139: apply in2-139's patches first, then this one. The session patch here is a diff against the in2-139-patched session file, not against d323efd5.

## Call site
GorAVEmbeddedSession.swift, the `firstFrameGate` closure added by in2-139 (the `SeekGateDriver.run(` call, about :1072 after in2-139), which builds the machine whose gate poll compares elapsed to the window: SeekLandingStateMachine.swift `gateWindowElapsed` (in2-39 file :275). macOS-only site (AppKit): patch for team 2, Mac build NOT_RUN.

## Does the site need a change of `>=`? No.
The shipped default of GatePollComparison is `.atLeast` (elapsed >= window), the earlier behaviour. The patch passes `.atLeast` explicitly so the choice is visible at the site; `.greaterThan` is goreda's and the owner's decision.

## Files
- new-files/Sources/GorAVPlaybackCore/SeekLandingStateMachine.swift = returns/in2-39/seek (byte-identical, cmp). Replaces the in2-37 copy from in2-139 (adds the `GatePollComparison` enum and the `gatePollComparison` init parameter, default `.atLeast`; nothing else changed).
- SeekGateDriver.swift (from in2-139) gets one parameter `comparison: GatePollComparison = .atLeast`, passed to the machine.
- gate-driver-tests/main.swift: in2-139's 8 checks plus 3 new.
- patches/GorAVEmbeddedSession.on-top-of-in2-139.diff: one added line, `comparison: .atLeast`.

## EXECUTED (Linux, Swift 6.0.3, d323efd5 tree + in2-139 files + these)
- `swift build --product gate-driver-tests` complete; `swift run gate-driver-tests`: 11 checks ALL PASS (GATE-DRIVER-TEST-LOG.txt). New: explicit .atLeast fails on the poll at elapsed == 10.0 s (poll 501 of 20 ms); .greaterThan waits at 10.0 s and fails on the next poll (poll 502); .greaterThan still treats a frame shown at exactly 10.0 s as presented. Scripted sampler and virtual clock, not the real pump.
- The in2-39 machine's own suite (in2-37 SeekLandingTests + in2-39 main.swift, `swiftc ExactElapsed SeekLandingStateMachine SeekTagAdapter SeekLandingTests main`): 174 PASS 0 FAIL (MACHINE-174-LOG.txt), as in2-39 states.
- Patch dry-run applies to a fresh copy of the in2-139-patched session file.

## NOT_RUN
- GorAVEmbeddedShell / GorAVSeekComposition builds (macOS-only; CFFmpeg headers missing on Linux). On-device gate behaviour.
- The counter-mapping caveats of in2-139 still hold (no live submitted/refusal counters in the pump).
