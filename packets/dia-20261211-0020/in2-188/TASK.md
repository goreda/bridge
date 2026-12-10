# in2-188 W2-001: pause before the first frame is a reported state, not a silent no-op

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and D, dia-20261210-2355-add J, and the desk cut block dia-20261211-0020.

Target tree: goreda/gorav. LEDGER row: `W2-001` ("pause before frame0", snapshot 2ddfc14e381ea308d68b38e8a81b583dd1ffc3e8).

Base export of the anchor file: `packets/dia-20261210-1150/in2-174/files/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`, 2789 lines, sha256 `813693cca26906dea2bfd782fef1c3a1493e696c62a312d3f1f2dd9837e80e82`.

## Why this card exists

`setPaused(true)` admits only the playing state and does this with everything else:

```
1501  guard plane.state == .playing else {
1502      traceControl("pauseIgnored state=\(plane.state.rawValue)")
1503      return
1504  }   // idempotent
```

A pause before the first frame (plane state `.ready`, or `.idle` before open) returns with no event, no refusal and only a control trace. The caller cannot tell a pause that took effect from a pause that was dropped, and the resume leg is symmetric at `:1530-1533` (`resumeIgnored`). A host that pauses during open reads its own request as satisfied.

## What to build

1. The admission decision leaves the shell and becomes a value in `GorAVPlaybackCore`: `PauseAdmission.decide(wantPaused:state:)` returning `.admitted`, or `.refusedNotPlaying(state)` / `.refusedNotPaused(state)` carrying the state it saw. The shell keeps its own behaviour where the decision is `.admitted`.
2. A refused pause is reported to the host as a typed refusal naming the state (`EmbeddedRefusal.illegalState("pauseBeforeFirstFrame:<state>")` for the pause leg, the symmetric token for resume), not a silent return. The trace line stays.
3. The public contract for a pause that is already in effect does not change: pause while paused and resume while playing stay idempotent no-ops, and the card's tests pin that.

## Done means

- Tests in a Linux-runnable core target: pause from `.ready`, `.idle`, `.closing`, `.closed` each refuse with its own state named; pause while playing admits; resume while not paused refuses naming the state; resume while paused admits; `togglePause` from a non-play state refuses with the state; pause-while-paused and resume-while-playing stay no-ops. Name the target you added them to.
- The shell wiring diff written out with its file:line (the two guard legs above), marked NOT_RUN on macOS with the reason, and delivered as a patch file for team 2 because `GorAVEmbeddedShell` is a macOS-only target.
- The LEDGER line for `W2-001` with its evidence sha, or the exact reason it cannot be filled.
- Run: `swift build` plus the core test target on Linux Swift 6.0.3, PASS/FAIL counts and exit code pasted.

Rules: touch only the core file that holds `PauseAdmission` and its test file, plus the shell patch as a separate file that is not applied on the run tree. No Package.swift change, no Metal, no AppKit in the runnable part, no new dependency, no I/O, no network. Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` with its exit code pasted; no credentials, no user data, no licensed fonts, no private source, no private tree paths.

Destination: the core change goes to goreda/gorav main through goreda; the shell patch goes to team 2 as call site file:line plus patch. Return in `returns/in2-188/`: the whole changed core file, the whole test file, the shell patch, the run log, and every claim labelled EXECUTED or NOT_RUN, closing with `waiting on:` or `engel yok`.

## Run command

Core target on Linux Swift 6.0.3: `swift build` then the core test target that holds the new cases, with PASS/FAIL counts and exit code pasted. See `packets/dia-20261211-0040/RUN-COMMAND.md` for the module convention the ops batch uses; this card's runnable half is the core type, and the shell patch is never built on the run tree.
