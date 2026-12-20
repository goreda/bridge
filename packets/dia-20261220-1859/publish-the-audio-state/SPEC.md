# publish-the-audio-state

Project: gor. Kind: change.

The ask: make the product's audio state publish the three properties the observation surface already carries. The surface has
`case volume = "volume"` at `ObservationSurface.swift:42`, `case mute = "mute"` at `:43` and `case sid = "sid"` at `:44`, and
`ObservationStore.publish(_:_:)` at `:118` is the only writer. `EmbeddedVolumeState.swift` owns the audio state - `setLevel`
at `:132`, `setMuted` at `:147`, `set(level:muted:)` at `:167` and the output-device mute at `:181` - and the file contains no
`publish(` and no `ObservationProperty` at all, so nothing hands volume, mute or sid to the store.

| what | value |
| --- | --- |
| the three cases | `ObservationSurface.swift:42`, `:43`, `:44` |
| the store's writer | `ObservationSurface.swift:118` `public func publish(` |
| the state's mutation points | `EmbeddedVolumeState.swift:132`, `:147`, `:167`, `:181` |
| `publish(` in `EmbeddedVolumeState.swift` | 0 |
| `ObservationProperty` in `EmbeddedVolumeState.swift` | 0 |

## What the change must do

1. `EmbeddedVolumeState` takes an `ObservationStore` it publishes to, and the three mutations above publish `volume`, `mute`
   and `sid` after they succeed - a refused mutation publishes nothing.
2. The store is handed in at the type's construction site, not reached through a global, and a state built without one keeps
   working exactly as today (the tests construct it directly).
3. A publish is not a side effect on the outcome: `EmbeddedVolumeOutcome` stays the only thing the mutators return.

## What it must not break

The outcome shape of `setLevel`/`setMuted`/`set` (`:132`, `:147`, `:167`), the launch-state constructor at `:97`, and the
device-mute helper at `:181`. The surface's change-only notification stays the store's job: publish the value, do not notify
directly.

The scope is desk-read: both files ship whole at `4b651d8d` with their whole-file sha256 in `files/pins.tsv`. The desk check
proves the gap exists at the pin; the build and the tests are the lab's. Reverse arms in `files/arms.tsv`: `arm1` adds a
publish call to the state, `arm2` drops one of the three cases.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
