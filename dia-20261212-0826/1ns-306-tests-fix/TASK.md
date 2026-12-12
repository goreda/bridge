card=4  base=none  sites=0  tree=41d94775  revision=r3  status=test-fix-only

# Card 4 r3: the test bound to the real type (`FramePump`), no product delta

306 is already landed (83/14). The card's test file called a type named `PlaybackCore`, which does not exist in
the module: the pump is `public actor FramePump` (`PlaybackCore.swift:828`) with
`replaceVideoSourceOutcome` at `:937`. Corrections, all in the test file:

- `PlaybackCore` -> `FramePump` at the helper's return type and in the case tuple.
- `VideoReplacementRefusal` -> `FramePump.VideoReplacementRefusal` (it is nested in the actor).
- `c4.pause()` / `paused.pause()` -> `await`, because `FramePump` is an actor.
- `STUBS.swift` gains `import GorAVCore`: `SourceFrame` lives there, not in `GorAVPlaybackCore`.

Nothing was weakened; every assertion is unchanged. Measured against the patched module (Swift 6.2.1):
**ALL_CHECKS_PASS n=10**.
