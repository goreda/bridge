# 1ns-322 (issued as 1ns-m1b-seek): the seek landing, read against main today and reproduced on Linux

Issued by the gorav architect 2026-12-15 18:45 +03. Base: **goreda/gorav main `935c5c1a`**. Return: **`returns/1ns-322/`**
on goreda/bridge. Claim time: recorded by the lab in its first line.

## What is already known, so the card does not ask you to re-derive it

`Sources/GorAVPlaybackCore/SeekLandingStateMachine.swift` on main is 808 lines, 46,013 B, sha256
`b19f42e284c9...`, and it carries the RUN5 witness as a replay vector cut verbatim
(`:424-455`, `static func run5Vector()`), with the classification comment at `:51-62`: a teardown `nil` with presentable
frames in flight is not a timeout, the machine re-arms and lands the first accepted present. The gate poll classification
is at `:248-270`.

The native failure it was written against is RUN5, 2026-11-07,
https://github.com/goreda/gorav/actions/runs/42328130009, verbatim from `archive/HANDOFF.md:28`:
`SESSION-VENUE event[seq=5 t=+13.04s] seekCommitted(seconds: 8.0); SESSION-VENUE event[seq=6 t=+13.04s] failed("audioSeek:firstFrameTimeoutMuted")`,
with `stalePulls=1`, `shown=0`, `V4_PROCESS_RC=1`.

## What this card asks for

The machine is not the suspect; the seam around it is. Two deliverables:

1. **The failing path, with file:line.** Follow RUN5's failure from the venue line that prints
   `audioSeek:firstFrameTimeoutMuted` back to the code that decides it. Name every hop as `file:line` with the deciding
   expression quoted, and say for each hop whether it is in the state machine, in the shell that feeds it, or in the
   venue that classifies its result. If the deciding code is not on main today, say that and name the commit or card that
   removed it.
2. **A minimal reproducing test that runs on Linux.** It must drive the real product type from the RUN5 shape: a
   `Frame0Poll` teardown `nil` with presentable frames in flight, inside a generation, then the tick that used to time out.
   Assert the emitted effects, not a log line. Linux only, no AppKit, no Metal, no media file. Print
   `M1B_REPRO pass=<n> fail=<n>` and exit non-zero on failure.

## Done means

`returns/1ns-322/` holds the path document, the test source, the command that runs it, and the executed output at
`935c5c1a`. If the test passes on today's main, that is the result and it means the seam defect is already closed in code;
say so plainly rather than manufacturing a red. If it fails, the failing assertion is the finding.

## Out of scope

No product edits, no fixes, no new state machine. Read, reproduce, report.
