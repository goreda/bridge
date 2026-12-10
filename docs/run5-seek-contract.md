# RUN5 landing contract: the seek leg's inputs, their sources and their semantics

Written against goreda/gorav main 32cac2977a8ed533974f15ccaee5251e1685d648, files read at that commit:
`Sources/GorAVPlaybackCore/SeekLandingStateMachine.swift`, `Sources/GorAVPlaybackCore/SeekLegDriver.swift`,
`Sources/GorAVPlaybackCore/SeekTagAdapter.swift`, `Sources/GorAVPlaybackCore/PlaybackCore.swift`,
`Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`. This is the file the driver header already names at
`SeekLegDriver.swift:1` and it did not exist until now; every item below is either sourced with its semantics or
declared out of scope with the reason, so nothing is silently missing.

## 0. The shape

Four parts, one owner each.

- The machine (`SeekLandingStateMachine`) decides. It is value typed, has no clock, no concurrency and no I/O. Its
  inputs are `SeekLegEvent` values (`SeekLandingStateMachine.swift:86-99`), its outputs are `SeekLegEffect` values
  (`:104-117`) that the caller performs in the order given.
- The driver (`SeekLegDriver`) carries inputs to the machine and performs the returned effects through a
  `SeekLegEffectPerformer` (`SeekLegDriver.swift:33-35`). It holds no policy of its own (`:13-15`).
- The adapter (`SeekTagAdapter`) mints the seek tag, generation checks every later input, and turns cumulative pump
  counters into per seek deltas (T1-T4).
- The shell (`GorAVEmbeddedSession.seek`) is the only producer of inputs. It sources each one from a place that
  actually knows it, and it never invents a verdict: a silent machine is traced as `seekFrame0Gate:machineSilent`
  (`GorAVEmbeddedSession.swift:1779`), never turned into a timeout by the shell (D2, D3).

Rule S1: no code outside the seek entry's forward may start a seek leg. One begin per user seek, through
`SeekTagAdapter.beginSeek` (driver `seekBegan`, `SeekLegDriver.swift:80-89`). Relative seeks are resolved to an
absolute target by the caller before `seekBegan`.

## 1. The seek tag (item 1: the tag the pump does not have)

Source: minted by the adapter at the seek entry, `SeekTagAdapter.beginSeek` (`SeekTagAdapter.swift:79`), and captured
by the shell in `activeSeekTag` (`GorAVEmbeddedSession.swift:1684`). Every later input hands the same tag back as
`capturedTag`: `:1708` video outcome, `:1749` and `:1767` gate polls, `:1796` resume refused, `:1811` ring reset done,
`:1824` and `:1826` audio ready or refused, `:1832` ring reset refused, `:2240` first audio landing, `:2246` tick,
`:2265` first presented frame. The driver substitutes the current tag only when a closure captured none
(`SeekLegDriver.swift:135-139`).

Semantics: the tag is the seek's identity and carries the machine generation (`SeekTagAdapter.swift:30`). Every input
except `beginSeek` is generation checked; a stale capture is dropped by the adapter with a typed `Drop`
(`SeekTagAdapter.swift:50`) and never reaches the machine. That is what makes a superseded seek harmless: its late
events die at the adapter.

Out of scope, with reason: the tag does not belong in `FramePump`. The pump is scoped by `presentationRevision` and
reports counters, not seeks; a tag in the pump would give two owners the right to decide staleness and would let a
pump side capture outlive the leg that minted it. The tag travels with the shell's closures, which are the only things
that know which seek they belong to.

## 2. Pre-target drops (item 2)

Source: `FramePump.liveSeekLandingDrops` (`PlaybackCore.swift:514`), with `liveSeekLandingLastDropPTS` beside it
(`:521`), counts frames dropped during a landing before the target.

Semantics: out of scope as a machine input, deliberately. `Frame0Poll` (`SeekLandingStateMachine.swift:70-83`) is
post-target by construction: `shown`, `submitted`, `nilSubmitIDs` and `refusalCount` are reads of the presentation
after the seek commit, and the machine's decision code has no branch on a pre-target drop. A pre-target drop is a
stale pull, and stale pulls are the `stalePulls` field (item 9). The counter stays visible in the pump for
diagnostics; nothing feeds it to the machine, and adding an event for it would create a decision the RUN4/RUN5
witnesses do not define.

## 3. Elapsed time at the fences (item 3)

Source: the session's own monotonic clock, `ContinuousClock`, through `seekLegElapsed(from:)`
(`GorAVEmbeddedSession.swift:2210`). It is the leg's clock, started at the seek entry, not the pump's.

Semantics, three carriers for the same number:

- `gatePoll(elapsedSeconds:)` from the frame0 gate loop (`:1749` in the loop, `:1767` as the backstop poll), cadence
  `driver.gatePollIntervalSeconds` (`SeekLegDriver.swift:54` default, `:73` the public read, 0.02 s), bound window plus two poll intervals.
- `tick(elapsedSeconds:)` from the landing watch (`:2246`), every 50 ms, bound window plus 0.1 s (`:2256`).
- `exactTick(seconds:attoseconds:)` (`SeekLegDriver.swift:133`) when the caller already holds the exact pair, for the
  strict L3 comparison against `ExactElapsed`.

The window itself is the machine's `gateWindowSeconds` (`SeekLegDriver.swift:53`, 10.0 s; grounded in the RUN4/RUN5
witnesses at `SeekLandingStateMachine.swift:25-26`), and the shell derives its bounds from it, never from a session
literal.

Out of scope, with reason: the pump owning the elapsed clock. The deadline is measured from the seek entry, which the
pump never sees; a pump side clock would restart on every pump re-arm and would time the wrong thing.

## 4. First presented frame (item 4)

Source: `acceptFirstFrame(anchor:generation:)` (`GorAVEmbeddedSession.swift:2262`), which runs only after
`tracker.firstFrame(anchor:clockNow:generation:)` accepts the frame, then feeds `.firstPresentedFrame` (`:2265`) and
only after that publishes time and emits the first frame.

Semantics: this is the video leg's landing witness, and the 189k rule hangs off it: the audio clock starts only after
frame 0 of the generation is decoded and presented, and a clock start before the anchor is refused, never silently
permitted (`SeekLandingStateMachine.swift:8-13`). One per generation; a superseded generation's frame is dropped by the
adapter's generation check.

## 5. Audio: first landing, and the two audio seek results (item 5)

Sources, all in the session's seek forward, from `SeekOrchestration.coordinateSeekAudio`:

- `.audioSeekReady` (`:1824`) when the provider reports native ready, `.audioSeekRefused` (`:1826`) when it refuses.
- `.firstAudioLanding` (`:2240`) from the landing watch, the first time `landingBox.admissionWall` is set
  (`:2238`), that is the first admitted PCM after resume. Fed once per leg (`landingFed`).

Semantics: `audioSeekRefused` closes the audio leg with the typed mute effect; `audioSeekReady` moves the machine to
awaiting the audio landing; `firstAudioLanding` lands it. A refusal after the video commit closes the audio leg only; a
refused video seek mutates nothing (producer resumed, ring intact) and is carried by `.videoRefused` (item 1's path,
`SeekTagAdapter.videoFeed` at `SeekTagAdapter.swift:102`).

## 6. Ring reset (item 6)

Sources: `.ringResetDone` (`:1811`) when `resetRingForSeek` returns a sink, `.ringResetRefused` (`:1832`) when it
returns nil.

Semantics: `ringResetDone` is the event whose effects the machine orders as
`[seekAudioProvider(targetSeconds:), resumeProducer(anchored:)]` (`SeekLandingStateMachine.swift:42-45`), so the
post-commit audio chain is the machine's ordering and the shell only performs it. `ringResetRefused` closes the audio
leg with the typed mute. `postCommitAudioChain()` remains a pure read of the same data.

## 7. Resume (item 7)

Source: `.resumeRefused` (`:1796`) when the producer re-arm refuses. The parked video path is the supported nil-anchor
shape: the producer is resumed with `anchored: false` and the landing discipline re-arms the presentation anchor at the
first accepted present after resume (`SeekLandingStateMachine.swift:18-22`).

Semantics: `resumeRefused` fails the leg with the audio state reported explicitly; the nil-anchor resume is not a
refusal and must not be fed as one.

## 8. Tick (item 8)

Source: the landing watch tick (`:2246`) and `exactTick` (`SeekLegDriver.swift:133`).

Semantics: the landing deadline L1/L2/L3. The machine fails only on a tick strictly past the window: `.greaterThan` is
the product default and is always passed explicitly by the driver (`SeekLegDriver.swift:56` default, passed through at `:61`), `.atLeast` survives
only as the RUN4 fixture construction. Ticks are generation tagged like every other late event, so a superseded leg's
tick cannot fail the new leg. The tick must reach the machine before the watch's bound expires: a bound that closes the
watch first would leave the machine gating forever, which is why the bound is window plus 0.1 s and the tick is fed
before it (`:2241-2256`).

## 9. What the pump may and may not supply

May: cumulative counters only, read through `seekLegCounters(pump:)` (`GorAVEmbeddedSession.swift:2199`):
`shown` = `livePresentedCount`, `submitted` = `liveSeekLandingSubmitMarks`, `nilSubmitIDs` =
`liveSeekLandingFencedAdmitNil`, `refusalCount` = `liveSeekLandingFencedSinkFalse` (`PlaybackCore.swift:507`, `:534`,
`:529`, `:530`), plus `tornDown` from `pumpDidFinish` and `cancelled` from a real cancel (`:1742-1745`). The adapter turns
cumulative readings into per seek deltas (T3), so the pump may restart them on `resetPresentation` without breaking
the leg.

May not: the tag, the elapsed clock, or any landing event.

`stalePulls`: unmapped today, and this is a fact about main, not an omission. There is no live stale-pull counter in
main. The four stale fences (`PlaybackCore.swift:918`, `:924`, `:1055`, `:1241`) increment a pump local `PumpStats`
field (`:475`, local at `:849`) that is only readable when the pump ends. The session leaves the adapter field at zero
on purpose (`GorAVEmbeddedSession.swift:2196-2198`). No machine decision reads `stalePulls`
(`SeekLandingStateMachine.swift:77-82` stores it; the decision code never branches on it), so wiring it would change no
landing verdict. It is diagnostic only, and it needs a live counter in the pump before it can be fed.

## 10. Invariants a caller must not break

- S1: one begin per user seek, through the adapter.
- T1-T4: every input but `beginSeek` is generation tagged; the adapter drops a stale capture with its reason and the
  machine never sees it.
- L1-L3: the landing deadline is the machine's, strictly past the window.
- Effects are performed in the order the machine emits them; the performer adds no ordering of its own.
- One failure event per leg: the shell never adds a second one (`:1755-1759`, `:1773`).
- The shell never invents a verdict: a machine that stays silent is traced, not converted (`:1779`).
- No session side literal for the window, the poll cadence or the watch bound; all derive from the driver
  (`SeekLegDriver.swift:51-73`).
