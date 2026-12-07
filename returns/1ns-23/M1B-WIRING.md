# 1ns-13 M1b wiring plan: seek-landing tag at TAG-SITES rows 1, 4, 5, 15, 17, 19, 21

Lab 1ns. Packet: packets/dia-20261207-1415/1ns-13/TASK.md. Row table: returns/1ns-10/TAG-SITES.md.
Label for everything below: read-only text (1ns-23 r2 fixes only the row 5 and row 17 BEFORE headers; EXECUTED on Linux: python3 returns/1ns-20/check.py, see returns/1ns-23/CHECK-OUTPUT.txt). Plan text is NOT_COMPILED and nothing in the plan was run. Nothing mocked.

## Basis

- bridge HEAD 7702976e5fd4cd399e69853964db2fa36b93c3ff. Files read, from snapshots/LATEST/gorav/Sources (snapshot manifest older than gorav main 48ebddc; every line number is a snapshot line, recheck on 48ebddc before applying):
  - E = GorAVEmbeddedShell/GorAVEmbeddedSession.swift, sha256 70e71210bb3b6e531cf1f39b2d27bef06cda860b9d2c0a8adc55c30e62c4ce78 (1756 lines)
  - P = GorAVPlaybackCore/PlaybackCore.swift, sha256 dbf6764fbcd8a1c2e3980ba6b25a8578c8038192dccc6554f311611566c7ed66 (1612 lines)
  - S = GorAVSeekComposition/SeekComposition.swift (lines 78-92 only)
  - Machine API: returns/in2-1-r2/SeekLandingStateMachine.swift. The r3 file (tag change, strict 10.0 deadline) is NOT on the bridge, so signatures below are from r2: `advance(_ event:, taggedGeneration: UInt64?) -> [SeekLegEffect]`, `Frame0Poll(tornDown:cancelled:shown:submitted:nilSubmitIDs:refusalCount:stalePulls:)`. Recheck against r3.
- No hold file was opened. Stayed inside snapshots/LATEST/gorav.
- Marker: `[BC]` on a line = behaviour-changing. Unmarked added lines only feed the machine or read pump counters (observation).

## Preconditions (apply once, before the hunks)

- E is `@MainActor public final class GorAVEmbeddedSession` (E:218-219). The machine is a value type, so one stored property on the session is enough. Closures handed to `coordinateSeekAudio` must run on the main actor to touch it. Whether those closure parameters are `@Sendable` or main-actor isolated was not checked: if they are nonisolated, each `seekMachine.advance` below needs `await MainActor.run` or a hop. UNVERIFIED, will show at compile time.
- Add near E:355:

```swift
// BEFORE (E:355)
    private var seekCounter: UInt64 = 0
// AFTER
    private var seekCounter: UInt64 = 0
    private var seekMachine = SeekLandingStateMachine()   // M1b: observer only until effects are executed
```

- Tag rule (R1, R2): the machine's `generation` bumps by 1 on each `beginSeek` (machine file `case (_, .beginSeek)`), and `seekCounter` bumps by 1 at E:1001. They stay equal only if (a) `beginSeek` is fed exactly once per `seekCounter` bump, at E:1001, and (b) nothing else bumps either. grep shows `seekCounter` is touched only at E:355, 1001, 1002, 1424 (read for `seekCommittedCount`), so (b) holds in the snapshot. Add a debug assertion after row 1 so a drift is loud:

```swift
        assert(seekMachine.generation == correlation, "seek machine generation drifted from seekCounter")
```

- Never pass `tracker.generation` (Int) to the machine. Rows 11-13 keep their own Int counter for the tracker only.

## Row 1: mint the tag (E:1000-1002, `seek` entry)

```swift
// BEFORE (E:1000-1002)
        applyOrReport(.beginSeek)
        seekCounter &+= 1
        let correlation = seekCounter

// AFTER
        applyOrReport(.beginSeek)
        seekCounter &+= 1
        let correlation = seekCounter
        _ = seekMachine.advance(.beginSeek(seconds: seconds))        // effects ignored in M1b
        assert(seekMachine.generation == correlation, "seek machine generation drifted from seekCounter")
        let baseline = await pump.landingCounters()                  // new, see row 17
```

- Behaviour-changing lines: none. `advance` result is discarded and the machine has no other reader yet. The `await pump.landingCounters()` adds one actor hop before `coordinateSeekAudio`; it reads only. `[BC]` risk: none in logic, one extra suspension point inside `seek` (the plane is already `.seeking`, so no re-entry, E:981 + PlayerControlPlane.swift:55 per 1ns-10).
- Order note: baseline must be read AFTER `applyOrReport(.beginSeek)` is irrelevant, but BEFORE `videoSeek` runs (which calls `resetPresentation`). It is placed before `coordinateSeekAudio` (E:1007), so that holds.

## Row 4: frame0 closure `firstFrameAnchor` (E:1023-1038)

The closure runs inside `coordinateSeekAudio` and is awaited by the same call, so it normally cannot outlive its seek. The tag only matters for a superseded seek. Capture `correlation` (already in scope) and feed the machine with it.

```swift
// BEFORE (E:1023-1038)
            firstFrameAnchor: { [weak self] in
                guard let self else { return nil }
                let wall = ContinuousClock()
                // 10s bounds keyframe-distance decode catch-up at serial software-decode rates.
                let deadline = wall.now.advanced(by: .seconds(10))
                while wall.now < deadline {
                    if let anchor = await pump.currentPaceAnchor {
                        self.traceSeek("frame0Presented media=\(anchor.mediaSeconds)")
                        return anchor
                    }
                    if self.tornDown || Task.isCancelled { return nil }
                    try? await Task.sleep(nanoseconds: 20_000_000)
                }
                self.onEvent?(.failed("seekFrame0Timeout"))
                return nil
            },

// AFTER
            firstFrameAnchor: { [weak self] in
                guard let self else { return nil }
                let wall = ContinuousClock()
                let started = wall.now
                // 10s bounds keyframe-distance decode catch-up at serial software-decode rates.
                let deadline = started.advanced(by: .seconds(10))
                while wall.now < deadline {
                    if let anchor = await pump.currentPaceAnchor {
                        // [BC] a superseded seek must not hand its anchor to coordinateSeekAudio
                        if self.seekCounter != correlation { return nil }
                        self.traceSeek("frame0Presented media=\(anchor.mediaSeconds)")
                        return anchor
                    }
                    if self.tornDown || Task.isCancelled { return nil }
                    // machine feed: one poll per 20 ms tick, tagged with this seek's counter
                    let now = await pump.landingCounters()
                    let poll = Frame0Poll(tornDown: self.tornDown, cancelled: Task.isCancelled,
                                          shown: now.presented - baseline.presented,
                                          submitted: 0, nilSubmitIDs: 0,          // no pump source found, see Open items
                                          refusalCount: now.fenced - baseline.fenced, stalePulls: 0)
                    _ = self.seekMachine.advance(
                        .gatePoll(poll, elapsedSeconds: Double((wall.now - started).components.seconds)),
                        taggedGeneration: correlation)
                    try? await Task.sleep(nanoseconds: 20_000_000)
                }
                ...  // row 5 hunk replaces the timeout line
                return nil
            },
```

- Behaviour-changing lines: only the one marked `[BC]`. It cannot fire while the plane refuses re-entrant seeks (1ns-10 Finding 1), so today it is a no-op guard.
- `elapsedSeconds` above uses whole seconds from `components.seconds`; use `components` with attoseconds if the strict 10.0 deadline of r3 needs sub-second precision. Flagged because the r3 deadline is `>=` vs `>` sensitive (desk note: frame0 gate still fails at `>=`).
- The anchor value (`MediaWallAnchor`: mediaSeconds, wallSeconds) stays untagged; the `seekCounter != correlation` check is the substitute.
- `pump.landingCounters()` is a NEW actor method, see row 17.

## Row 5: timeout report (E:1036-1037)

```swift
// BEFORE (E:1036-1037)
                self.onEvent?(.failed("seekFrame0Timeout"))
                return nil

// AFTER
                // [BC] report only if this seek is still the current one
                if self.seekCounter == correlation {
                    self.onEvent?(.failed("seekFrame0Timeout"))
                }
                return nil
```

- Behaviour-changing line: the `if` (a timeout from a superseded seek is no longer reported). Same-seek behaviour is identical. Today equal to before, since re-entry is refused.
- Open choice for goreda: instead of suppressing, label the event with the tag. That needs `.failed` to carry a correlation (R4, API change, out of this row).

## Row 15: audio-track switch re-anchor (E:650-713). Owner decision R5 is still open.

Recommendation: declare OUT of M1b. Reasons from the code: there is no video seek and no `beginSeek` (E:650-665 re-anchors only the fresh audio leg), the leg bumps its own `audioSwitchCorrelation` (E:650, not `seekCounter`), and the machine has no phase for an audio-only leg. Feeding it would need a new machine entry point. If out of scope, add only a comment (no behaviour change):

```swift
// BEFORE (E:710-712)
        let landingBox = AudioLandingBox()
        landingBoxes.append(landingBox)
        startAudioProducer(landingBox: landingBox)

// AFTER (option OUT, comment only)
        let landingBox = AudioLandingBox()
        landingBoxes.append(landingBox)
        // M1b: audio-only leg, outside SeekLandingStateMachine (no beginSeek). Not tagged with seekCounter.
        startAudioProducer(landingBox: landingBox)
```

If the owner chooses IN, the hunk is:

```swift
// AFTER (option IN, [BC] on the changed argument line)
        startAudioProducer(landingBox: landingBox,
                           binding: audioBinding,
                           correlation: audioSwitchCorrelation)     // [BC] was: default audioCorrelation (E:1257)
```

- QUESTION, not a verdict: `fresh.seek(... correlation: audioSwitchCorrelation)` at E:654-655 stamps envelopes with `audioSwitchCorrelation`, but the PCM fence in `BoundAudioPump.run` drops envelopes whose correlation differs from the one passed (S:85-86), and E:712 passes the default `audioCorrelation` (E:1257; `audioCorrelation` is set only at E:1054 and cleared at E:1224). Whether these two values match after a switch was not traced (the part of the producer that sets them on the fresh leg was not read). If they differ, option IN is also a fix, and a switch would drop all PCM today. Mark as UNVERIFIED hypothesis; needs a read of the fresh-decoder correlation handling or a Mac run.
- Interleave with a user seek: row 15 is not guarded by plane `.seeking`. Not read in full (E:600-640 start of the function was only skimmed). Static guess only.

## Row 17: pump live counters, per-seek baseline (insert after P:642; counters P:609, 617, 631-633 are `public private(set)`, no accessor exists today)

The counters are cumulative for the pump life and `resetPresentation` does not zero them. So the tag is a per-seek baseline taken at row 1 and subtracted in the poll (row 4). Add one read-only actor method:

```swift
// BEFORE (P:642)
    public private(set) var liveSeekLandingMaxDecodedPTS: Double? = nil
// AFTER (new, in actor FramePump, directly after P:642; read-only, no state touched)
    public private(set) var liveSeekLandingMaxDecodedPTS: Double? = nil
    public struct LandingCounters: Sendable, Equatable {
        public let presented: Int        // livePresentedCount (P:609)
        public let drops: Int            // liveSeekLandingDrops (P:617)
        public let fenced: Int           // liveSeekLandingFencedAdmitNil + liveSeekLandingFencedSinkFalse
    }
    public func landingCounters() -> LandingCounters {
        LandingCounters(presented: livePresentedCount,
                        drops: liveSeekLandingDrops,
                        fenced: liveSeekLandingFencedAdmitNil + liveSeekLandingFencedSinkFalse)
    }
```

- Behaviour-changing lines: none (pure read). Pump loop lines P:1120-1137 are NOT edited.
- Findings that differ from the 1ns-10 table:
  1. `Frame0Poll` (r2) has NO `drops` field. The table says drops feed `Frame0Poll`; they do not. `drops` is read in `LandingCounters` for the SEEKDIAG trace only.
  2. `liveSeekLandingFencedShows` (P:631) counts the same events as `AdmitNil + SinkFalse` (P:1256-1257 and 1273-1274 bump Shows plus one of the two). Use the sum of the two for `refusalCount`, or `FencedShows`; do not add all three.
  3. The pump has no `submitted`, `nilSubmitIDs` or `stalePulls` counter (grep in P finds only a presenter-side `func submitted(` at P:1603, a different type, not read). The hunk sets those three to 0. With zeros, machine `.gatePoll` teardown branch `submitted > 0` can never take the rearmed-landing path, only `frame0UnavailableAtTeardown`. That is a behaviour difference from a replay with real counters. A real source for `submitted` and `nilSubmitIDs` must be found (presenter) before effects are executed. OPEN.
- Baseline subtraction assumes `resetPresentation` runs after the baseline read (it does, row 1 note). A pump-side race (late frame from the previous generation counted after the baseline) is fenced by `commit.tryAdmit` (P:1235), so it is not counted as presented. Reasoned from the table, not tested.

## Row 19: refusal counters (P:1255-1258, 1272-1275, 1303-1306)

No pump edit. Covered by row 17: `refusalCount = (AdmitNil + SinkFalse) now - baseline`, built in the row 4 poll. These increments are only counted `if isLanding` (P:1255, 1272, 1303), so refusals outside a landing are excluded already.

- Behaviour-changing lines: none.

## Row 21: parked resume, nil-anchor landing (P:749-761, caller E:915-925)

`pump.resume()` sets `paceAnchorPts = nil` (P:757). The first accepted present afterwards is the machine's `.rearmedLanding` + `.firstPresentedFrame`. Wire it at the caller (E:920-922), capturing `seekCounter` at that moment:

```swift
// BEFORE (E:920-922)
            applyOrReport(.resume)
            await pump.resume()
            tracker.resume(clockNow: trackerClockNow())

// AFTER
            applyOrReport(.resume)
            let rearmTag = seekCounter                                   // value current at resume
            await pump.resume()
            tracker.resume(clockNow: trackerClockNow())
            if seekMachine.phase == .rearmedLanding {
                watchRearmedLanding(tag: rearmTag)                       // new, observer only
            }
```

```swift
// NEW helper (near startFirstFrameWatch, E:1296). Does NOT replace it.
    private func watchRearmedLanding(tag: UInt64) {
        guard let pump else { return }
        Task { [weak self] in
            for _ in 0..<600 {                                           // same 30 s bound as E:1301
                if Task.isCancelled { return }
                if await pump.currentPaceAnchor != nil {
                    self?.seekMachine.advance(.firstPresentedFrame, taggedGeneration: tag)
                    return
                }
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
        }
    }
```

- Behaviour-changing lines: none (observer only; the existing `startFirstFrameWatch` and tracker stay untouched). Cost: one more 50 ms poll Task while parked-resumed.
- Caveat: the machine reaches `.rearmedLanding` only through `videoCommitted` while `parkedVideo` is true (machine file `(.seeking, .videoCommitted)`). Row 1 as written never calls `videoCommitted`, so in M1b-as-planned the machine sits in `.seeking` and the `if` above never fires. To make rows 4, 21 live, the `videoSeek` closure (E:1017) needs `seekMachine.advance(.videoCommitted, taggedGeneration: correlation)` and the `.noChange` path needs `.videoRefused`. Those two lines are NOT in the owner's row list. Proposed (observer only, no behaviour change):

```swift
// E:1016-1017, after `videoOutcome = o`
                if case .committedAndReset = o { _ = self.seekMachine.advance(.videoCommitted, taggedGeneration: correlation) }
                else if case .noChange = o { _ = self.seekMachine.advance(.videoRefused, taggedGeneration: correlation) }
```

  Also `parkedVideo` is a stored var on the machine (default false); set `seekMachine.parkedVideo = wasPausedAtSeek` before `.beginSeek` at row 1. NOTE: this is a machine `public var`, set per seek, not an init arg.

## Pump-private rows that cannot be tagged

- Row 3 (P:899-945, superseded return P:906-911): tagged by the pump's private `seekGeneration` (P:856, 901). The shell sees only `false`. Do not feed to the machine. Tagging from outside needs an API change on `resetPresentation`.
- Row 8 (E:1263-1269 audio `Task`): `EmbeddedProducerOutcome` has no correlation; `startAudioProducer` already holds `c` (E:1257), so adding `correlation: c` to the struct is a one-field change if a machine event is ever derived from the terminal (R4). Not wired here.
- Row 20 (teardown, `pumpDidFinish` E:1362): not generation scoped by nature; feed through `Frame0Poll.tornDown` (row 4 hunk uses `self.tornDown`). Nothing to tag.

## List of behaviour-changing lines (complete)

1. Row 4: `if self.seekCounter != correlation { return nil }` before returning the anchor. No effect today (re-entry refused).
2. Row 5: timeout `onEvent?(.failed("seekFrame0Timeout"))` wrapped in `if self.seekCounter == correlation`. No effect today.
3. Row 15, option IN only: `correlation: audioSwitchCorrelation` argument. Not applied under the recommended option OUT.
4. Not a logic change but a timing change: new `await pump.landingCounters()` calls (row 1 once, row 4 every 20 ms). Extra actor hops inside the existing 20 ms loop.

## Open items for goreda

- R5: row 15 in or out (recommendation: out; question about correlation mismatch above is separate).
- Source for `Frame0Poll.submitted` / `nilSubmitIDs` / `stalePulls` (no pump counter found).
- Closure isolation for `seekMachine` access (compile check).
- Lines recheck on 48ebddc; machine r3 signature recheck.
- Rows 1, 4, 21 need the two extra feeds (`videoCommitted`, `videoRefused`) to do anything.
