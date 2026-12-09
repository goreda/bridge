# in2-138 NOTE: three omissions found by 1ns-162, closed. Bridge last read 12:44 UTC Dec 9 (tip 92ac4fd5). Lab: in2.
Read only. EXECUTED: nothing. NOT_RUN: every Swift and Mac step (prerequisite a Mac with Xcode). Sources are public: returns/in2-136, in2-137, 1ns-162 and snapshots/LATEST/gorav (Package.swift, STATUS.md, Sources/gorav-play/GorAVPlay.swift).
This note changes no probe. It adds to returns/in2-137/MAC-COMMANDS-in2-137.md (the current Mac sheet); read the two together.

## (a) The in2-136 gap count
1ns-162 is right. My in2-136 message to the desk said "three gaps"; REPORT-in2-136.md has a section "Gaps" with two numbered items, not three:
| # | in REPORT-in2-136.md | what it is |
|---|---|---|
| 1 | Gaps, item 1 | layoutSubtreeIfNeeded() on a view in no window may not run layout, so refused false can mean "no layout" |
| 2 | Gaps, item 2 | M2g frame values do not depend on a window; synchronizeDrawableGeometry and convertToBacking without a window are unverified |
Two further findings sit in the (a) and (b) tables, not in Gaps: row 12 (the unsupportedCommand word is an inference) and row 13 (after the hunk, row (["a"], []) also stops refusing). The correct count is two gaps plus those two table findings. in2-137 closes gap 1 and rows 12 and 13; gap 2 stays open (NOT_RUN).

## (b) M5 build and run command
M5 needs the product tree. The public snapshots show no app that does what M5 asks (open a movie, drop a .vtt, print EmbeddedEvent through onEvent):
- The only public executable that plays a file is gorav-play (Package.swift :207, Sources/gorav-play/GorAVPlay.swift). It depends on GorAVMacShell, GorAVMetalPresenter and GorAVPlaybackCore, takes `gorav-play <avPath> [holdSeconds] ...` on the command line, and has no drop target.
- The subtitleSidecar: event (EmbeddedSession :334) is in GorAVEmbeddedShell, a library. Only test programs (e1-shapes-tests, b-gate-tests, session-venue-tests) depend on it; none is an app.
So no build command is given, and I did not invent one. M5 keeps "build it from $GORAV as you normally do" (in2-133, unchanged in 137). EXECUTED: nothing; this is a read of Package.swift and one source file.

## (c) M3 save note, reworded
in2-137 already marks the word as an inference. Wording now in returns/in2-137: "false in an M3 line (only if layout ran, as above) means setSubtitlePosition measured a zero-height shown label; the unsupportedCommand reading comes from EmbeddedSession :448-450 (in2-98), a path this probe does not run." The in2-133 text (without the mark) is replaced. Same wording as one line for any later reissue: "M3 prints only the Bool. unsupportedCommand is an inference from EmbeddedSession :448-450 (in2-98); this probe does not reach it."
