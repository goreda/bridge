# 1ns-318 - the end-of-file flag answers "no" and "no answer" as two different things

**Acceptance, one sentence:** a reader of `eof-reached` gets `.value(false)` when the player is not at the end and `.unavailable` when the property has no value, and a property published as some other type is refused by name - so no caller can confuse "not at EOF" with "no answer".

**This card is a delta, not a whole file.** `files/ObservationSurface.delta.patch` applies to `Sources/GorAVPlaybackCore/ObservationSurface.swift`:

```
hunks=1 removed=0 added=25 outside_region=0
```

Base pinned by (ref, sha256, lines): `returns/1ns-264/1ns-264/ObservationSurface.swift`, sha256 `6f09dc5255f34143...`, **164 lines**. That is the newest copy of the file the bridge holds; the bridge cannot read gorav main, so the pin is that ref and not "main".

## Why this row

`ObservationValue` has `.none` for "unavailable" and `.bool(false)` for a real false, but the only reader on the surface is `read(_:)`, which returns `ObservationValue` - so every caller has to re-decide the same question, and the two most common mistakes are available: treating `.none` as false (a file that is not open reads as "not at end", which is true by accident) and treating a non-bool as `.none` (a broken producer silently becomes "no answer").

What the owner sees: the HUD's end-of-file and idle lines, and any script-side observer table ported from mpv, cannot tell a real `false` from a missing value, so a state that is genuinely off looks the same as a state nobody has reported yet.

## Refusal -> condition

```
unavailable     the property was never published (ObservationStore.read returns .none)
notABool(v)     the property was published as something other than a bool, and v is carried
value(false)    a real false, which is not the same answer as unavailable
```

## Wiring (rule 58)

`reachable but not wired by gor; consumer is the observation publish path`. No caller in the closure; `ObservationSurface.swift` is compiled by `GorAVPlaybackCore` and the surface is published from `GorAVEmbeddedSession` (Darwin target, UNCOMPILED on Linux).

## The run, measured in the desk's own box (rule 64)

```
toolchain: Swift 6.0.3 (swift-6.0.3-RELEASE), x86_64-unknown-linux-gnu, /tmp/swift/swift-6.0.3-RELEASE-ubuntu22.04
command:   swiftc patched.swift main.swift -o t && ./t
result:    ALL_CHECKS_PASS n=10, rc 0
base run:  RED, and it is the red the card claims -
           main.swift:11:13: error: value of type 'ObservationStore' has no member 'eofReached'
```

The ten checks: unpublished reads unavailable; `false` reads as a value and is not `unavailable`; `true` reads as a value; a non-bool is refused by name; the same rule on `idle-active`; a change notifies its observer once; an unchanged publish notifies nobody; `cancel()` removes the observer.

## Files

```
file: f081a2ec8f9dd95b... eof-tests-main.swift      (the card's own check, never copied into the tree)
file: bd5a5e3e3ebd6b04... patched result            (what the delta produces, byte-identical, for the reviewer)
basefile: 6f09dc5255f34143... base                 (the pinned base above)
```

## LEDGER row

```
PROP-eof-reached	M1	eof-reached as a typed bool reading	Sources/GorAVPlaybackCore/ObservationSurface.swift	R2	code	1ns-318: `BoolReading` with `.value(false)` distinct from `.unavailable` and `notABool` naming a wrong-typed publish; measured n=10 in the desk's box, base red
```
