# in2-189 W2-003: the seek result reports the pause state it returns to (W2-004 folded in)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and D, dia-20261210-2355-add J, and the desk cut block dia-20261211-0020.

Target tree: goreda/gorav. LEDGER row: `W2-003` ("seek while paused"), with `W2-004` ("seek while playing") folded into it because both readings come from one field; the fold and its reason are written in `BACKLOG-IN2TINCT.md`.

Base export of the anchor file: `packets/dia-20261210-1150/in2-174/files/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`, 2789 lines, sha256 `813693cca26906dea2bfd782fef1c3a1493e696c62a312d3f1f2dd9837e80e82`.

## Why this card exists

The session already records the state a seek returns to, and then never reports it:

```
1706  wasPausedAtSeek = plane.state == .paused
1749  self.tracker.seekCommitted(anchor: nil, clockNow: ..., wasPaused: self.wasPausedAtSeek)
 117  case seekCommitted(seconds: Double)
```

`wasPausedAtSeek` is read again at `:1719`, `:1823`, `:1881`, `:1883`, `:1889` and `:1913` to re-park the video and re-apply `.pause`, but the published event carries only seconds and no snapshot field exposes it (the identifier appears only at `:278`, `:1706`, `:1719`, `:1749`, `:1823`, `:1881`, `:1883`, `:1889`, `:1913`, all internal). A host cannot tell whether the seek left playback paused or playing.

## What to build

1. A `SeekReturnState` value in `GorAVPlaybackCore` (`.paused` / `.playing`) and a seek result that carries it, plus a report accessor `lastSeekReturnState` that answers `.none` before the first seek rather than defaulting to `.playing`.
2. The session fills it from the same fact it already uses to re-park (`wasPausedAtSeek`), so the report and the actual re-park cannot disagree; one source, two readers.
3. A seek that is refused before it begins does not overwrite the last reported state.

## Done means

- Tests in a Linux-runnable core target: seek while paused reports `.paused`; seek while playing reports `.playing`; the two are distinguishable in the report; before any seek the accessor answers `.none` with a typed reason, not `.playing`; a refused seek leaves the previous state in place. Name the target you added them to.
- The shell wiring diff written out with its file:line (the event at `:117` and the report fill next to `:1749`), marked NOT_RUN on macOS with the reason, delivered as a patch for team 2 because `GorAVEmbeddedShell` is macOS-only.
- The LEDGER lines for `W2-003` and `W2-004` with their evidence, or the exact reason one cannot be filled.
- Run: `swift build` plus the core test target on Linux Swift 6.0.3, PASS/FAIL counts and exit code pasted.

Rules: touch only the core file that holds `SeekReturnState` and its test file, plus the shell patch as a separate unapplied file. No Package.swift change, no Metal, no AppKit in the runnable part, no new dependency, no I/O, no network. Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` with its exit code pasted; no credentials, no user data, no licensed fonts, no private source, no private tree paths.

Destination: core change to goreda/gorav main through goreda; shell patch to team 2. Return in `returns/in2-189/`: the whole changed core file, the whole test file, the shell patch, the run log, every claim labelled EXECUTED or NOT_RUN, closing with `waiting on:` or `engel yok`.

## Run command

Core target on Linux Swift 6.0.3: `swift build` then the core test target that holds the new cases, with PASS/FAIL counts and exit code pasted. See `packets/dia-20261211-0040/RUN-COMMAND.md` for the module convention; the shell patch is never built on the run tree.
