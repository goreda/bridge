# in2-222 - zero and nil are two different answers, and the live-control path answers zero

Pin: `7e9446b5` (`goreda/gorav`). The owner's report, 2026-12-08 05:4x-06:07: on an archive.org stream
gamma was stuck at 0 - *"tabi ki calismali"* - and the cause recorded that day was that the network gamma
write had been dropped in a cleanup round. This card does not re-open that wiring. It names a place where
a stream is told something false, and it is one type away from the symptom.

## What is measured

`Sources/GorAVPlaybackCore/LiveControlActuator.swift` answers `returned: 0` on every hold path:

- `:150` invalid profile
- `:162` `unqualified` - the stream case
- `:171` `repeated-profile`
- `:213` the remaining hold in `observe`

and `returned: nil` on the tick paths (`:225`, `:231`, `:233`, `:237`, `:241`, `:244`, `:253`).

The caller applies `returned` as the gamma it writes. So on an unqualified stream the model says **"gamma
is zero"** when what it means is **"no proposal this call"** - and a stream that never qualifies never
gets a proposal, which is exactly what "stuck at 0" looks like from the outside.

**Both fixtures already say `null`, and neither says `0`:**

```
lua-reference/live-control-lua-reference.json   16,459 B   "returned": null x13   "returned": 0 x0
live-control-vectors.json                       24,339 B   "returned": null x13   "returned": 0 x0
```

So the Swift twin disagrees with its authoritative source (the Lua reference) and with its own model
vectors on the four hold sites. The comparison in `Sources/live-control-tests/main.swift:56-63` is honest -
`close(nil, 0)` is `false` - so this is not a comparison that hides it. **Whether the existing replay
catches it is NOT_RUN on the desk**: that target links `GorAVPlaybackCore`, which needs `GorAVAtomics`.

## What to change

Hold paths answer **no proposal** (`nil`), matching the Lua reference and the vectors. The ready/proposal
path is untouched: when the actuator has a target and a fresh observation it still returns a number.

**Do not touch the fixtures.** They already say `null`; a fixture edited to say `0` would be a test
weakened to match a defect, and the authoritative one is the Lua's own output.

## The witness

`files/LIVECONTROL-ZERO-witness.swift` - four checks, no behaviour change, compiled with the shipped file
alone (the actuator is Foundation-only by its own header):

```
swiftc -O -o /tmp/g/witness LiveControlActuator.swift main.swift
```

Result on the base: **`FAILURES 3/4`**

```
FAIL invalid observation proposes nothing: returned 0
FAIL unqualified stream proposes nothing: returned 0, reason unqualified
FAIL repeated profile proposes nothing: returned 0, reason repeated-profile
ok   tick with no target proposes nothing: returned nil
```

The fourth check is a guard: it holds today and must keep holding after the change.

## Acceptance

Green means all four, and the unqualified check green means a stream is told "no proposal", not "zero" -
which is the sentence the caller needs in order to stop writing a gamma it was never given.

## NOT_RUN

- **`Sources/live-control-tests`** (the product home for this replay): **not run on the desk** - the target
  links `GorAVPlaybackCore`, which needs `GorAVAtomics`. This row covers whether the existing replay
  already fails on these four sites; the desk measured the actuator directly instead.
- **macOS run**: not run - no macOS here. This row covers anything that needs the app to launch.
