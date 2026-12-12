# in2-221 - the grain number that runs is not the number he set

Pin: `7e9446b5` (`goreda/gorav`). Reported by the owner on 2026-12-08 22:10 and open at the end of that
day: *"grain size and strength behaviour is faulty"* - after his manual interventions it *"pulls grain
size to odd values and applies too much grain"*. This card does not re-describe that sentence. It names
the place where the number he set stops being the number that runs.

## What is measured on the tree today

1. `Sources/GorAVPlaybackCore/PhotonGrainRuntime.swift:40` - `bases` starts at `GRAIN_SIZE: 0.8`,
   `BASE_STRENGTH: 6`, and **nothing outside the runtime writes it**: `init(floor480:ceiling480:)` takes
   two bounds and no value, and every write to `bases` is inside the runtime's own commands (`:103`,
   `:160-161`, `:165`, `:185`).
2. `Sources/GorAVPlaybackCore/PhotonPresenterProducer.swift:73` - the only live consumer builds
   `PhotonGrainRuntime()` with no arguments and never calls `command(...)`; it publishes
   `grain.parameters`, so what the shader sees is the runtime's own `p`.
3. `PhotonGrainRuntime.swift:126` - `seek()` sets `p["BASE_STRENGTH"] = 6`, a constant in the code, unless
   `manualStrength`. A stored strength that did not arrive as a manual command is overwritten on every
   seek.
4. `Sources/GorAVPlaybackCore/LookParameters.swift:141` and `:148` publish `GRAIN_SIZE` default `"1.2"`
   and `BASE_STRENGTH` default `"5.0"` - a second surface, with different numbers again.

So the same two knobs carry `0.8 / 1.2` and `6 / 5.0` in one tree, and the value the owner set is in
neither: his recorded baseline is `GRAIN_SIZE 1.00`, `BASE_STRENGTH 3.80` (decision 2026-09-30).

## What to change - the pipe, not the number

1. **A stored value must be able to reach the runtime.** Give `PhotonGrainRuntime` a way to accept the
   persisted look (an initialiser argument or the existing `command` path), so `bases` is written from
   the owner's saved setting rather than from a constant in the file.
2. **`seek()` must not choose a strength.** When a value exists for the strength, a seek keeps it; the
   constant `6` is not a decision a seek is allowed to make.

> **Errata (2026-12-12 13:54, after the card landed):** the numbers `1.00` / `3.80` above are the
> owner's record of 2026-09-30, quoted as **evidence of what he set**, not as a target. They are not
> a goal, not an acceptance value, and not a default to install. Which number wins is his decision;
> this card is satisfied when whatever is stored is what runs.

**Do not set `1.00` / `3.80` as constants anywhere.** Those are what he wrote down on 2026-09-30; his
stored setting may have moved since. A pipe carries whatever is stored; a constant carries a guess that
looks measured.

## The witness

`files/GRAIN-PIPE-witness.swift` - four checks, no behaviour change, and it never calls a symbol the tree
does not have (the origin check is a presence probe on `MeasurementMirror`'s fields, so the target keeps
compiling whether or not the field exists).

Desk run on Linux, Swift 6.0.3, compiling the four shipped files standalone (the product test target
links `GorAVPlaybackCore`, which needs `GorAVAtomics` - see NOT_RUN below):

```
swiftc -O -o /tmp/m/grain-witness PhotonGrainRuntime.swift PhotonGrainClock.swift \
      PhotonSceneFeed.swift PhotonSharpRuntime.swift main.swift
```

Result on the base: **`FAILURES 3/4`**

```
FAIL GRAIN_SIZE: one number, not two: runtime 0.8 vs registry 1.2
FAIL BASE_STRENGTH: one number, not two: runtime 6 vs registry 5
ok   seek() does not pick a strength: before 6, after 6
FAIL the mirror says where GRAIN_SIZE came from: missing: an origin field on MeasurementMirror
```

The third check is a guard, not a red: it holds today and must keep holding after the pipe exists.

## Acceptance

Green means all four, and the first two green mean the two surfaces agree - not that they equal `1.2` or
`5.0`. Which number wins is the owner's, and the card is satisfied by the pipe: whatever is stored is
what runs.

## NOT_RUN

- **`Tests/PhotonPresenterProducerTests`** (the product home for these checks): **not run on the desk** -
  the target links `GorAVPlaybackCore`, which needs `GorAVAtomics`; the desk compiled the four shipped
  files standalone instead. This row covers the product-target wiring only.
- **macOS run**: not run - no macOS here. This row covers anything that needs the app to launch.

## Limit of the measurement

Everything above was measured in the tree. If the app writes his stored value from outside this repo (the
Lua side), that path is not here - so this card is about **the number that runs in the tree**, not "the
number that runs in the app". `photon-grain-set-size` appears only in the runtime and in `archive/`, with
no live caller, which is part of the measurement.
