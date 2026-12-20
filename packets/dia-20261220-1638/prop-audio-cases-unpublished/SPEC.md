# prop-audio-cases-unpublished

Project: gor. Kind: measure.

One claim: the surface carries the three audio cases and the product's audio state never publishes them.
`ObservationSurface.swift:42` is `case volume = "volume"`, `:43` is `case mute = "mute"` and `:44` is `case sid = "sid"`.
The session audio state is its own type in `EmbeddedVolumeState.swift` (206 lines, one `set(level:muted:)` transaction and
the launch state), and that file names neither `publish(` nor `ObservationProperty`: it changes volume and mute inside its
own type and never hands them to the observation surface. A scan of the 146-file module snapshot at `4b651d8d` returns zero
member references to any of the three case names outside their declarations.

## The numbers, each recomputed in this run from the shipped files and scan

| what | value |
| --- | --- |
| the three cases | `:42`, `:43`, `:44` |
| member references to `volume` / `mute` / `sid` outside the declarations | 0 / 0 / 0 |
| `publish(` occurrences in `EmbeddedVolumeState.swift` | 0 |
| `ObservationProperty` occurrences in `EmbeddedVolumeState.swift` | 0 |
| Swift files scanned | 146 |

## What this card does not say

It does not say the audio state is unreachable or wrong: `EmbeddedVolumeState` is a real type with a documented
transaction, and a UI that reads it directly does not need the surface. It says the two do not meet - the surface carries
the cases and the audio state does not publish them - so a reader who sees `volume` and `mute` on the surface cannot
conclude that a volume change is observable through it.

The slices ship whole and the scan is desk-produced over the snapshot named above; the lab can re-run the grep read-only.
Reverse arms: `files/fixture/arm1` records one reference to `volume`, `files/fixture/arm2` renames the `mute` case; each
must turn its own CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
