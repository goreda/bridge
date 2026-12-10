# in2-183 EMBEDDED-LIFETIME return

Card: packets/dia-20261210-1425/in2-183/TASK.md (block dia-20261210-1425).
Base: files/base-SubtitleSidecarSession.swift, sha256 4d773f09... (gorav main tip
5cb5d9a), verified against the packet's BASE-SHA256.txt at intake.
Bridge: tip c64db101 (round 152), last read 2026-12-10 21:05 UTC.
Host: Linux, Swift 6.0.3.

## The change (whole changed file: SubtitleSidecarSession.swift)

1. New public type `EmbeddedLifetimeReport: Equatable, Sendable` with one field,
   `droppedEmbedded: Int` - the typed value the card asks the caller to be able to log.
2. `reset()` now returns `@discardableResult EmbeddedLifetimeReport`: the count of
   embeddedActive entries is captured before the existing clear, and returned.
3. `close()` now clears embeddedActive (it did not before) and returns the same
   typed report.
4. `.disappeared` for an identity not in the map stays a no-op (unchanged code,
   pinned by E4). `expireEmbedded` clock behaviour unchanged (pinned by E5b).
No new dependency, no AppKit, no I/O.

Premise reconciliation (flagged): the card says reset() does not touch
embeddedActive. In the 5cb5d9a base, reset() DOES clear it silently via
clearGeneration() (line 172 in the base); what was missing there is the typed
report. close() genuinely did not clear it. The card is implemented so both
lifetimes clear AND report.

## Run (EXECUTED)

Command: `swift run subtitle-controller-tests`
- Baseline (base file unchanged, same tree): 22 PASS, 0 FAIL, exit 0. run-baseline.log.
- Card run (changed file + E-series): 29 PASS, 0 FAIL, exit 0 - the 22 baseline rows
  plus 7 E rows. run-card.log.
  E1 reset with two active embedded cues clears both, reports 2: PASS
  E2 reset with none reports 0: PASS
  E3 close with one active cue clears it, reports 1: PASS
  E4 .disappeared after reset is a no-op, no resurrection: PASS
  E5a/E5b local route and expiry equivalents: PASS (see NOT_RUN for main's E5).

## Tree composition (the run tree is NOT gorav main; evidence = author-run on this tree)

Vendored gorav package (bridge snapshot e789bae7) with these GorAVSubtitles files
replaced by main-tip bridge bytes (each sha256 verified against its packet's
BASE-SHA256.txt): SubtitleSidecarSession.swift (in2-183 base), SubtitleSidecarPlan.swift
(in2-184 base, carries SubtitleLoadLedger), SubtitleTrack.swift (in2-185 base),
ASSParser.swift (in2-186 base), SubtitleSchedule.swift (in2-187 base), SubtitlePlan.swift
(1ns-220 base), SubtitleTypography.swift (1ns-222 base), SubtitleCue.swift (1ns-223
base), SubtitleCueDelivery.swift (in2-170/1ns-208 packet file, 1150 cut).
SubtitleAutoLoad.swift is the 1ns-218 base: per its BASE-SHA256.txt those are the 1ns-203
CHANGED bytes chained forward, not pristine main - flagged. SubtitleController.swift,
SubtitleCueOutput.swift, SRTParser.swift, VTTParser.swift remain the vendored copies
(only bridge versions; they satisfy every referenced API).
One composition edit, not part of the return: the vendored Package.swift target
GorAVSubtitles gained "SubtitleSidecarPlan.swift" in its explicit sources list - the
vendored manifest predates that file joining the target, and the main-tip Package.swift
is not on the bridge. The card's changed file set is untouched by this.

## Test file provenance (whole test file: SubtitleControllerTests.swift)

Newest bridge copy (public snapshot d323efd5, 106 lines, A/B/C series) with the
E-series appended. The E-series sits inside `MainActor.assumeIsolated` because the
session is @MainActor and this target's top-level code is nonisolated. One test-author
fix during the run, named: the E5b event check first read `eBatches.last` after a
reset() that itself emits a batch; it now searches the recorded batches. No issuer
test was altered - the E-series is new code written for this card.

## Call sites outside the changed file (named, not edited; CALL-SITES.md rule)

- Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift:433 `subtitleSidecars?.reset()`
- Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift:476 `subtitleSidecars?.close()`
Both compile unchanged because the new returns are @discardableResult. Caveat: these
are the vendored (older) copies of that file; GorAVEmbeddedShell is macOS-only and was
not built on this Linux host.

## NOT_RUN (prerequisites named)

- The card's E5 as written: main's existing embedded-route and expiry cases live in the
  main-tip SubtitleControllerTests.swift, which is not on the bridge (no bridge copy has
  any embedded case; the newest bridge copy is the 106-line one used here). Local
  equivalents E5a/E5b ran instead and pass.
- macOS run: host is Linux.
- Ops run on gorav main 5cb5d9a: gorav main is private; desk/ops lane.

## Secret scan

`grep -rniE '(api[_-]?key|secret|password|token|private key)' SubtitleSidecarSession.swift SubtitleControllerTests.swift` -> no matches, exit 1 (secret-scan.log).
