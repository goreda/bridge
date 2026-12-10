# in2-190 W2-010: a teardown during an in-flight seek is a named case, not a race

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and D, dia-20261210-2355-add J, and the desk cut block dia-20261211-0020.

Target tree: goreda/gorav. LEDGER row: `W2-010` ("teardown during seek").

Base export of the anchor file: `packets/dia-20261210-1150/in2-174/files/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`, 2789 lines, sha256 `813693cca26906dea2bfd782fef1c3a1493e696c62a312d3f1f2dd9837e80e82`.

## Why this card exists

`close()` (`:2026`) reports `reason = "close"`, or `"alreadyClosed"` when the session is already down (`:2028-2031`), and `tearDownInternal` (`:2054`) carries no in-flight-seek case at all: it sets `tornDown = true`, cancels the seek commit (`commit?.requestCancel()`) and leaves the seek leg to unwind through `closeLegsAfterSeekFailure` (`:2155`). A host that closes during a seek gets the same `"close"` reason as a host that closed an idle session, so the interrupted seek is invisible in the close report and the two runs cannot be told apart afterwards.

## What to build

1. A `CloseAdmission` decision value in `GorAVPlaybackCore`: `.immediate`, or `.interruptedSeek(tag:)` carrying the tag of the seek it interrupts, plus `.alreadyClosed`.
2. `EmbeddedCloseReport.reason` reports `"closedDuringSeek"` with the seek tag when a seek was in flight, and keeps `"close"` and `"alreadyClosed"` for the two existing cases unchanged.
3. Nothing about the teardown order changes: the commit cancel, the leg joins and the `cleanShutdown` flag stay exactly as they are. The card adds the report, not a new teardown path.

## Done means

- Tests in a Linux-runnable core target: close with no seek reports `"close"`; close while a seek is in flight reports `"closedDuringSeek"` and carries the seek tag; a second close reports `"alreadyClosed"`; close after EOF still reports `"alreadyClosed"` with `eofReached` true; the decision is pure, so the tag round-trips unchanged. Name the target you added them to.
- The shell wiring diff written out with its file:line (the reason fill in `close()` and the seek tag source next to `:1721`), marked NOT_RUN on macOS with the reason, delivered as a patch for team 2 because `GorAVEmbeddedShell` is macOS-only.
- The LEDGER line for `W2-010` with its evidence, or the exact reason it cannot be filled.
- Run: `swift build` plus the core test target on Linux Swift 6.0.3, PASS/FAIL counts and exit code pasted.

Rules: touch only the core file that holds `CloseAdmission` and its test file, plus the shell patch as a separate unapplied file. No Package.swift change, no Metal, no AppKit in the runnable part, no new dependency, no I/O, no network. Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` with its exit code pasted; no credentials, no user data, no licensed fonts, no private source, no private tree paths.

Destination: core change to goreda/gorav main through goreda; shell patch to team 2. Return in `returns/in2-190/`: the whole changed core file, the whole test file, the shell patch, the run log, every claim labelled EXECUTED or NOT_RUN, closing with `waiting on:` or `engel yok`.

## Run command

Core target on Linux Swift 6.0.3: `swift build` then the core test target that holds the new cases, with PASS/FAIL counts and exit code pasted. See `packets/dia-20261211-0040/RUN-COMMAND.md` for the module convention; the shell patch is never built on the run tree.
