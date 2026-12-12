# in2-223 - the Lua names a user default for grain; the Swift twin has nowhere to put one

Pin: `7e9446b5` (`goreda/gorav`), with the Lua side read from the delivery tree
`goreda/instinct` @ `mac-source-sync-20261103`, `archive/gor/Resources/vendor/mpv/scripts/photon-grain.lua`
(2,518 lines, sha256 `77b9709d...`).

This card continues **in2-221** and it does not repeat it. 221 measured that a stored value cannot reach
`PhotonGrainRuntime.bases`. This card measures something sharper: **the two sides disagree about whether a
stored user value exists at all.**

## What is measured

- **Lua has the concept.** `photon-grain.lua:207` `local GRAIN_SIZE_BASE_USER_DEFAULT = GRAIN_SIZE_BASE`
  and `:217` `local GRAIN_STRENGTH_USER_DEFAULT = GRAIN_BASE_STRENGTH`. The size and strength dials have a
  named user default that adaptation multiplies against (`:423`), and a replay path restores a recorded
  value (`:456`).
- **Swift has no counterpart.** `PhotonGrainRuntime` publishes 29 parameters and **not one** carries a
  `USER`/`DEFAULT` key; `MeasurementMirror` has 16 fields and **none** names whether the running size or
  strength came from the user or from the factory.
- **Both sides ship the same default today** - Lua `GRAIN_SIZE 0.80` / `GRAIN_BASE_STRENGTH 6.00`
  (`:43-44`) against Swift `0.8` / `6`. That equality is why this is not a number card: the numbers agree,
  and the *concept* does not.

## What to change

Give the Swift twin the concept the Lua already has:

1. a stored user value for grain size and for strength, able to reach the runtime (this is 221's pipe, seen
   from the contract side), and
2. a field on `MeasurementMirror` that says which value is running - the user's or the factory's.

**Do not pick a number.** `1.00` / `3.80` are what the owner wrote down on 2026-09-30; the stored value may
have moved since, and this card is satisfied when the Swift side can say *whose* number is running, whatever
it is. Choosing the winner is the owner's decision, not the card's.

## The witness

`files/GRAIN-USERDEFAULT-witness.swift` - four checks, no behaviour change, and it never calls a symbol the
tree lacks (the two Swift checks are presence probes on the published dictionary and the mirror's field
labels, so the target keeps compiling either way).

Desk run, Linux Swift 6.0.3, the four shipped runtime files compiled standalone:

```
swiftc -O -o /tmp/g2/witness PhotonGrainRuntime.swift PhotonGrainClock.swift \
      PhotonSceneFeed.swift PhotonSharpRuntime.swift main.swift
./witness photon-grain.lua
```

Result on the base: **`FAILURES 2/4`**

```
ok   the Lua script names a user default for size and strength: GRAIN_SIZE_BASE_USER_DEFAULT=true GRAIN_STRENGTH_USER_DEFAULT=true
FAIL the Swift runtime publishes a user-default key: missing: no USER/DEFAULT key among 29 published parameters
FAIL the mirror says whether size/strength came from the user or the factory: missing: MeasurementMirror has 16 fields, none names the origin
ok   both sides ship the same default today (this is not the defect): size lua 0.8 vs swift 0.8; strength lua 6.0 vs swift 6.0
```

The first and last checks are evidence, not defects: they hold today and must keep holding.

## Acceptance

Green means the Swift side can answer "is the running grain size the user's value or the factory's?" - for
both size and strength. It does **not** mean any particular number.

## NOT_RUN

- **`Tests/PhotonPresenterProducerTests`** and any `GorAVPlaybackCore` target: **not run on the desk** - the
  module needs `GorAVAtomics`; the desk compiled the four shipped files standalone. This row covers the
  product-target wiring only.
- **macOS run**: not run - no macOS here. This row covers anything that needs the app to launch.
- **The Lua side is not executed**: the witness reads `photon-grain.lua` as text to confirm the two names
  exist; it does not run mpv. This row covers Lua behaviour.
