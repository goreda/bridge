# 1ns-10 M1b: call sites that must carry the generation tag

Lab 1ns. Packet: packets/dia-20261207-1415/1ns-10/TASK.md. Read-only; no code run (NOT_RUN: no compile, no test).

## Basis and caveats

- Read: bridge HEAD 2006f7c1, snapshots/LATEST/gorav/Sources (manifest source_commit 07091c9c, OLDER than the row base gorav main 48ebddc) and returns/in2-1-r2/SeekLandingStateMachine.swift (616 lines).
- All file:line below are from the snapshot. NOT_RUN against 48ebddc: lines may have moved there. The owner must re-check lines on 48ebddc before applying.
- Paths are under snapshots/LATEST/gorav/Sources. E = GorAVEmbeddedShell/GorAVEmbeddedSession.swift, P = GorAVPlaybackCore/PlaybackCore.swift. S = GorAVSeekComposition/SeekComposition.swift and F = GorAVMacShell/ShellFrameSource.swift are outside the two named modules; they are listed only because the shell events come through them (read-only, no verdict asked).
- Claim label: every "EXECUTED" below is absent. All verdicts are NOT_RUN, static reading only.

## Finding 0: nothing calls the state machine yet

`grep -rn SeekLandingStateMachine` over the snapshot Sources returns no hit (EXECUTED grep, no match). So today there is no call site that "calls into" the machine. The table lists every place that EMITS the equivalent event, i.e. where a wired call would go.

## Finding 1: what "generation" means in the shell today

Four different counters exist. Only the first matches the machine's `generation` semantics (one per seek), and none is passed to the machine.

| Counter | Where | Bumped when |
| --- | --- | --- |
| `seekCounter` (UInt64) | E:355, bumped E:1001, read as `correlation` E:1002 | once per `seek(toSeconds:)` that passes the guards |
| `tracker.generation` (Int) | PlayheadPosition.swift:23, bumped :66 via `seekCommitted` | on video commit only (E:1018), not at seek begin |
| pump `seekGeneration` (private) | P:856, bumped P:900 | each `resetPresentation` call; used only to detect a superseded barrier P:906 |
| presentation revision / provider revision | P:819, `commit.revision`; ShellSeekBridge.swift:42-53 | per committed seek |

Re-entrancy: `seek` is refused unless `plane.seekAllowed` (E:981, PlayerControlPlane.swift:90: playing or paused). `applyOrReport(.beginSeek)` (E:1000) moves the plane to `.seeking`, and `.seeking` has no `.beginSeek` transition (PlayerControlPlane.swift:55 lists only playing and paused). So in this snapshot a second user seek cannot start while the first `seek` call is still awaiting; the supersede path of the machine (r2.1) is not reachable from `seek(toSeconds:)`. Late events can still outlive their seek: the first-frame watch task (E:1296), the audio producer task (E:1263), and the pump's own landing state. Those are the real "late" sources. Confirm on 48ebddc that the plane still refuses re-entrant seeks; if a seek queue or cancel-and-replace exists there, every "late" verdict below gets stronger.

## Call-site table

Tag meaning: `seekCounter` value captured at E:1002 (UInt64, matches the machine's `UInt64 generation` if the machine's generation is aligned to it; see recommendation R1).

| # | file:line | Machine event it feeds | Can it arrive after a new seek began? | Tag it can carry | Verdict |
| --- | --- | --- | --- | --- | --- |
| 1 | E:976-1002 (`seek` entry, `seekCounter &+= 1` at E:1001) | `beginSeek(seconds:)` | No (this is the origin; plane refuses re-entry, E:981) | origin of the tag: `correlation` E:1002 | NEEDS a tag: this is where the tag is minted. Today `correlation` exists but is used only for audio binding and the machine's generation is separate |
| 2 | E:1010-1021 closure `videoSeek` -> `shellPerformSeek` (F:413) -> `pump.resetPresentation(seekLandingTarget:)` (F:424, P:899) | `videoCommitted` / `videoRefused` | No, awaited inside the same `seek` call, result lands in local `videoOutcome` | captured `correlation` (closure is created in the same scope) | TAGGED by scope. No change needed if the machine is fed from this scope with the local tag |
| 3 | P:899-945 `resetPresentation`, superseded return at P:906-911 | videoRefused-class (returns false, nothing published) | YES inside the pump: two overlapping resets, the older one returns false after the newer bumped `seekGeneration` | pump-private `seekGeneration` (P:901 `gen`) | TAGGED internally (P:906). Not the shell's tag. Do not feed it to the machine; the shell sees only false. Untaggable from outside without an API change |
| 4 | E:1023-1038 closure `firstFrameAnchor`: poll of `pump.currentPaceAnchor` every 20 ms for 10 s (E:1027-1036), timeout emits `.failed("seekFrame0Timeout")` at E:1036 | `gatePoll` / `firstPresentedFrame` / frame0 timeout | Partly. It runs inside `coordinateSeekAudio` (S:279) so it is awaited by the same call; but `currentPaceAnchor` (P:718) is a bare pump value with NO generation, so an anchor left from an older generation is indistinguishable from the new one until `resetPresentation` clears it (P:939). The clear happens before this poll starts (videoSeek returns after P:939), so within one seek it is safe; across a superseded seek it is not provable from here | none on the anchor (`MediaWallAnchor` has mediaSeconds, wallSeconds only, S:102-104 use) | NEEDS a tag. Cheapest: capture `correlation` in the closure and drop the result when `seekCounter != correlation`; the anchor value itself is UNTAGGABLE without changing `MediaWallAnchor` or the pump |
| 5 | E:1027-1036 `onEvent?(.failed("seekFrame0Timeout"))` at E:1036 | timeout failure signal to the host | YES: it fires from inside the closure after a 10 s wait; if the user seeks again after the plane leaves `.seeking` it could be reported against the wrong seek | none today | NEEDS a tag (carry `correlation` and suppress or label if `seekCounter` moved) |
| 6 | E:1048-1060 closure `resumeProducer` -> `startAudioProducer(landingBox:binding:correlation:sharedAnchor:)` (E:1250) | `resumeProducer(anchored:)` effect, then `firstAudioLanding` | The call itself: no. The producer task it starts: YES, it runs on after `seek` returns | `correlation` already passed as `c` (E:1252, E:1265 into `BoundAudioPump.run correlation:`); the pump filters env.correlation == correlation (S:85) | TAGGED for PCM filtering (S:85). The landing record is NOT tagged, see row 7 |
| 7 | S:96-97 `landing?.record(tm)` and `AudioLandingBox.recordAdmission` (S:38); box created per seek E:1004-1005, array declared E:376 `landingBoxes` | `firstAudioLanding` | YES. The landing is recorded when the first PCM is admitted, after `seek` has returned. Each seek has its OWN `AudioLandingBox` (E:1004), so a late landing from seek N writes into box N, not N+1 | the box identity itself (one box per seek); no integer tag | TAGGED by box identity. To feed the machine, wrap box with the `correlation` (one stored field). The shell reads boxes only in `landingBoxes.flatMap` for witnesses (E:1395-1396), never as an event |
| 8 | E:1263-1269 audio `Task { BoundAudioPump.run ... }` return value `EmbeddedProducerOutcome` | none today (terminal only: maps to `mapTerm` E:1283) | YES: a producer started by seek N can end after seek N+1 started | none; `EmbeddedProducerOutcome` has no correlation field | UNTAGGABLE as is. If any machine event is derived from the terminal (e.g. resumeRefused), add `correlation` to `EmbeddedProducerOutcome` |
| 9 | E:1074-1075 `audioOutcome != .nativeReady && != .videoRefusedResumed` -> `pump.prohibitResumeAfterSeekFailure()` (P:888) | muted / fail outcomes (ringResetRefused, audioSeekRefused, resumeRefused) | No, same call | `correlation` in scope | TAGGED by scope. But `prohibitResumeAfterSeekFailure` sets `commit.requestCancel()` (P:889), which is NOT generation scoped: if it ran late it would cancel a newer generation. Safe today only because it runs inside the same awaited call. NEEDS a guard if the call ever moves off the awaited path |
| 10 | E:1078-1093 `.committedAndReset` branch: `plane.apply(.seekCommitted)`, `onEvent?(.seekCommitted(seconds:))` (E:1087 and E:1092; failure label E:1093) | host-facing landing/commit report | No, same call | `seekCounter` / `seconds` | TAGGED by scope. The host event `.seekCommitted(seconds:)` (E:96) carries NO generation: a host that receives two quickly cannot pair each to a seek. Recommend adding the tag to the event (API change, out of this row) |
| 11 | E:1088 `acceptFirstFrame(anchor:generation: tracker.generation)` | `firstPresentedFrame` | No, immediate | `tracker.generation` (Int) read just after commit | TAGGED, but with the WRONG counter: `tracker.generation` is bumped at video commit E:1018, not at seek begin. Mapping to `seekCounter` is not 1:1 when a seek is refused (E:1001 bumps seekCounter, tracker unchanged). Do not pass tracker.generation to the machine; use `seekCounter` |
| 12 | E:1296-1310 `startFirstFrameWatch` (watchGeneration captured E:1299, task polls up to 600 x 50 ms = 30 s) | `firstPresentedFrame` | YES. Runs as a detached `Task`. `firstFrameTask?.cancel()` at E:1019 cancels it at commit, E:1298 on restart, E:1160 and E:1186 on teardown | `tracker.generation` captured at E:1299 (Int), re-checked in `tracker.firstFrame` (PlayheadPosition.swift:38-39: ignored unless generation matches) | TAGGED (late events dropped by the tracker). Same counter caveat as row 11: if this is wired to the machine, translate to `seekCounter` at capture time |
| 13 | E:1311-1316 `acceptFirstFrame` -> `publishTime(newGeneration: true)`, `emitFirstFrame` | `firstPresentedFrame` consumer | Only via row 11 or 12 | `generation: Int` parameter | TAGGED (guard at E:1313 returns false on mismatch) |
| 14 | E:1317-1324 `publishTime` -> `onEvent?(.timePos(seconds:generation:))` (E:109, tracker.generation) | none (time telemetry) | YES (250 ms observer, E:1343-1352) | `tracker.generation` already attached on the event | TAGGED. No machine event; listed so nobody re-tags it |
| 15 | E:662-714 audio-track switch re-anchor: `fresh.seek` (E:654), `audio.resetRingForSeek()` (E:676), `resumeProducerAfterJoin` (E:698), `startAudioProducer(landingBox:)` (E:710-712) | audio-only leg of a seek-like sequence (ringResetDone, audioSeekReady, resumeProducer, first audio landing) with NO video seek and NO `beginSeek` | It is not wrapped in plane `.seeking` and not guarded against a user seek, so it CAN interleave with `seek(toSeconds:)` (state unchecked here; not fully read, see Unread) | its own fresh `AudioLandingBox` (E:710-711); correlation NOT passed to `startAudioProducer` (E:712 uses `audioCorrelation` default, E:1257) | NEEDS a tag, or an explicit statement that it is outside the machine. Verdict: needs a tag if the machine is to own audio landing for every seek-like leg; otherwise declare it out of scope for M1b |
| 16 | E:545-554 and E:866-875 (open paths: `AudioLandingBox`, `startAudioProducer`) | initial open, no seek | No (open precedes any seek) | none | NO TAG NEEDED (generation 0, no seek in flight). Listed because they call the same starter |
| 17 | P:1120-1125 live decoded-pts witnesses; P:1130-1137 pre-target frame drops | gate-poll counters (`shown`, `submitted`, refusals; drops = feed of `Frame0Poll`) | YES, the pump loop runs continuously across seeks; counters `liveSeekLanding*` (P:617-642) are never reset per generation by `resetPresentation` (P:899-945 does not zero them) | none | UNTAGGABLE as counters: they are cumulative over the pump life. `Frame0Poll` fields (`shown`, `submitted`, `nilSubmitIDs`, `refusalCount`) must be DELTAS since the seek began, so the shell must snapshot them at E:1001 and subtract. Needs a tag in the form of a per-seek baseline |
| 18 | P:1241-1250 and P:1290-1298 accepted landing show: sets `paceAnchorPts`, clears `seekLandingTarget` | `firstPresentedFrame` | Yes, it is the producer of row 4/12's signal. Fenced by `commit.tryAdmit(revision: pullRevision, ...)` (P:1235) and the pull-stamp checks (P:1022, P:1153, P:1166, P:1338) | pump `pullRevision` / `presentationRevision` | TAGGED by revision (late frames of an old generation are fenced, P:1268-1279). The anchor it publishes is untagged (row 4) |
| 19 | P:1255-1258, P:1272-1275, P:1303-1306 landing show refused counters (`liveSeekLandingFenced*`) | `Frame0Poll.refusalCount` source | Yes, cumulative | none | UNTAGGABLE (see row 17: use baseline delta) |
| 20 | Teardown signal: `pumpDidFinish(stats)` (E:1362) called from E:1245 | `Frame0Poll.tornDown` | Yes: EOF teardown can arrive during any seek; the closure at E:1034 reads `self.tornDown` (E:1034) | `self.tornDown` is a bool, not generation scoped | UNTAGGABLE and does not need to be: teardown applies to every generation. Machine treats it as terminal (gatePoll tornDown branch) |
| 21 | P:749-761 `resume()` sets `paceAnchorPts = nil` | would re-arm the landing (nil-anchor shape) | Yes: user resume from a parked seek happens after `seek` returned | none | NEEDS a tag only for the parked path: the first accepted present after resume is the `rearmedLanding.firstPresentedFrame` event; it arrives with no seek context. Use `seekCounter` captured at resume (value current at that moment) |
| 22 | S:232-310 `coordinateSeekAudio` | sequences stop/commit/frame0/ring/audio-seek/resume | No (single awaited call) | `correlation` param (S:242) | TAGGED by scope. This is the ordering the machine now owns (r2.3): the machine's effects `stopAndJoinProducer`, `resetRingForSeek`, `seekAudioProvider`, `resumeProducer` map 1:1 to S:262-298 |

## Direct answer for r3 change (1)

Change (1) of the r3 packet asks which sites must carry the generation tag. From the table:

- Needs a tag: row 1 (mint), row 4 and 5 (frame0 closure and its timeout report), row 15 (audio-track re-anchor, or declare out of scope), row 17 and 19 (per-seek baselines for the counters), row 21 (parked resume landing).
- Tagged by scope (same awaited call, nothing to add): rows 2, 9, 10, 22.
- Tagged today with a counter that does NOT equal `seekCounter`: rows 11, 12, 13 (`tracker.generation`). Feed the machine from `seekCounter`, not from `tracker.generation`.
- Tagged by identity: row 7 (box per seek), row 18 (revision).
- Untaggable without an API change: row 3 (pump-private generation), row 8 (producer terminal has no correlation), row 4 anchor value, row 20 (not generation scoped by nature).

## Recommendations (read-only, nothing applied)

- R1. Use one counter: `seekCounter` (E:1001). Align the machine's `generation` to it, or pass `taggedGeneration: correlation` to every `advance` call. Never pass `tracker.generation`.
- R2. Closures that outlive `seek` (rows 4, 5, 8, 12, 21) must capture `correlation` at E:1002 and call `advance(_, taggedGeneration: correlation)`. The machine already drops mismatches (`advance` first line in SeekLandingStateMachine.swift, ~line 156).
- R3. `Frame0Poll` must carry per-seek deltas (rows 17, 19), baseline taken at E:1001.
- R4. Add `correlation` to `EmbeddedProducerOutcome` and to `.seekCommitted` / `.failed` host events if those are to be paired to seeks (rows 5, 8, 10).
- R5. Decide row 15 explicitly (in or out of M1b).
- R6. If `prohibitResumeAfterSeekFailure` (row 9) is ever called off the awaited path, it needs a generation guard, because `commit.requestCancel()` (P:889) is global.

## Unread / unverified (NOT_RUN)

- Whether `seekCounter` or `plane` behaves the same on 48ebddc (snapshot is older, manifest 07091c9c).
- Whether `ShellFrameSource.swift` (F) callers other than E:1008-1013 use `resetPresentation`; the grep shows only F:424 in non-test code.
- The audio-track switch (row 15) beginning, E:600-660, was not read in full; its interleaving with a user seek is a static guess, not shown.
- No test, no compile, no Mac build was run.
