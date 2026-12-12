# 1ns-319 - sub-pos answers "no value", "zero" and "not a number" as three different things

**Acceptance, one sentence:** a reader of `sub-pos` gets `.value(0)` when the position is genuinely zero, `.unavailable` when the property was never published, and `notADouble(v)` when it was published as anything other than a double - so no caller can read a missing position as the top of the screen, and a wrong-typed publish is named instead of converted.

**This card is a delta, not a whole file.** `files/subpos.delta.patch` applies to `Sources/GorAVPlaybackCore/ObservationSurface.swift`:

```
hunks=1 removed=0 added=26 outside_region=0
```

One hunk at `@@ -43,6 +43,32 @@`, because the card adds the `subPos` case to the property set and the reader in one contiguous block right after it.

Base pinned by (ref, sha256, lines): `returns/1ns-264/1ns-264/ObservationSurface.swift`, sha256 `6f09dc5255f34143...`, **164 lines** - the newest copy of the file the bridge holds. The bridge cannot read gorav main, so the pin is that ref and not "main".

## Why this row

`BACKLOG-1NS` rank 6 (`PROP-sub-pos`, state `none` in `snapshots/LATEST/gorav/docs/LEDGER.tsv`). The surface has `ObservationProperty` with twenty-one cases and none of them is `sub-pos`, so the position mpv exposes to scripts has no read path at all; and the one reader that exists, `read(_:)`, returns `ObservationValue`, which forces every caller to re-decide the same three-way question.

What the owner sees: subtitle position on the HUD and in any script-side observer table ported from mpv. A position that is genuinely 0 (top of the screen) and a position nobody has published look identical today, and a producer that publishes an integer or a string silently becomes "unavailable" rather than a named refusal.

## Refusal -> condition

```
unavailable       the property was never published (read returns .none)
notADouble(v)     published as int, bool, string or stringDict; v is carried
value(0)          a real zero, which is not the same answer as unavailable
value(37.5)       a real position, in mpv's percent-of-screen-height units
```

Deliberate: an `.int` publish is **refused**, not converted to `Double`. mpv's `sub-pos` is a float; a producer publishing an integer is a different contract, and converting it would hide that.

## Wiring (rule 58)

`reachable but not wired by gor; consumer is the observation publish path`. No caller in the closure; `ObservationSurface.swift` compiles in `GorAVPlaybackCore` and the surface is published from `GorAVEmbeddedSession` (Darwin target, UNCOMPILED on Linux).

## The run, measured in the desk's own box (rule 64)

```
toolchain: Swift 6.0.3 (swift-6.0.3-RELEASE), x86_64-unknown-linux-gnu, /tmp/swift/swift-6.0.3-RELEASE-ubuntu22.04
command:   swiftc patched.swift main.swift -o t && ./t
result:    ALL_CHECKS_PASS n=11, rc 0
base run:  RED, and it is the red the card claims -
           main.swift:12:54: error: value of type 'ObservationStore' has no member 'subPosition'
```

The eleven checks: unpublished reads unavailable; a published zero reads as a value and is not unavailable; a real position reads back; an int publish is refused and carried; a string publish is refused and carried; a bool publish is refused rather than read as zero; the raw value is `sub-pos`; the case is in `ObservationProperty.allCases`; an observer sees each change exactly once; an unchanged re-publish notifies nobody; a cancelled observer hears nothing.

**Applied on top of 1ns-318, measured:** `patch -p1` of `1ns-318`'s delta and then this one applies clean, and the combined file typechecks (215 lines). The two cards add their readers in different regions (`:162` and `:43`) and do not collide.

## Files

```
file: 7f309ca5396ed620... subpos-tests-main.swift        (the card's own check, never copied into the tree)
file: b71bb47db06bf53e... patched result                  (what the delta produces, byte-identical, for the reviewer)
basefile: 6f09dc5255f34143... base                        (the pinned base above)
```

## LEDGER row

```
PROP-sub-pos	M1	sub-pos as a typed reading with unset and wrong-type named	Sources/GorAVPlaybackCore/ObservationSurface.swift	R2	code	1ns-319: `SubPositionReading` with `.value(0)` distinct from `.unavailable` and `notADouble` naming a wrong-typed publish; measured n=11 in the desk's box, base red; applies on top of 1ns-318
```
