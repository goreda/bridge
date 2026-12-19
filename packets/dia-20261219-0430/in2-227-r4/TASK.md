# in2-227-r4 - the packet now carries the PATCHED product file, which is what the tests import

Re-cut by the desk 2026-12-19 04:30 +03, third re-cut of this card, and the fix for the defect the lab measured:
the 04:06 r2 added a target file and the 04:20 r3 added the module target, but both carried the **base** file, so the
runner was compiled against an API the card's change has not added yet. The lab's words at 01:07 UTC were exact -
"the supplied files still match the baseline and unchanged runners, not the patched inputs".

What changed in this packet, and nothing else:

| file | r3 carried | r4 carries |
| --- | --- | --- |
| `Sources/GorAVPlaybackCore/HUDStateModel.swift` | the base, `64b50b196479...` | **the patched input**, `98e6116affc7b6fc81a18148d338cbbdedfe347b62da089952340faa68fae2b1` (40,251 B, 762 lines) |
| `Sources/run/HUDGRAIN-tests.swift` | the 12-17 runner | unchanged in shape; see the note below |

The base this patch applies to is the file as it sits at gorav `935c5c1a` (39,732 B, 754 lines, sha256 `64b50b196479...`), byte-identical at
`origin/main` `7a353238`. The post-image is the file the card's own delta produces: it was reproduced here by applying the
card's delta to the base and hashing the result, and the hash matches the post-image recorded when the card was cut, so the
file in this packet is the patched input and not a reconstruction.

The runner here is the 12-17 runner **plus** the empty-grain panel print: the panel is this card's subject, so a green run shows it instead of hiding it inside a FAIL detail. That makes the separate `bridge-hudgrain-print.patch` (commit `4f71fa61`, never landed) unnecessary: this packet carries the same line.

Build and run, one command:

    cd files && swift run run

Expected: `ALL_CHECKS_PASS n=<count>` with the card's count. A run that prints `n=0` is not a pass. Return path
`returns/in2-227-r4/`. The r3 packet is superseded and must not be run.

---

# in2-227-r3 - self-contained: the module the tests import is built from this packet

Re-cut by the desk 2026-12-19 04:20 +03, second re-cut of this card. The 12-17 packet carried no target file; the
04:06 r2 added the file but the tests `import GorAVPlaybackCore`, and that module was not provided, so it still could not
compile. This packet provides the module itself: `files/Package.swift` declares a library target named `GorAVPlaybackCore`
holding `Sources/GorAVPlaybackCore/HUDStateModel.swift` and an executable target `run` holding the tests.

Build and run:

    cd files && swift run run

Expected: the test file prints `ALL_CHECKS_PASS n=<count>` with a non-zero count; a run that prints `n=0` is not a pass.

Contents: `Sources/GorAVPlaybackCore/HUDStateModel.swift` (sha256 `64b50b1964797cb81f05c3ac3fe93d6db57e0980e2803e614708c23c99a97b8e`, base gorav `935c5c1a`, byte-identical at `origin/main` `7a353238`),
`Sources/run/HUDGRAIN-tests.swift`, `Package.swift`. Return path `returns/in2-227-r3/`.

---

# in2-227 - a grain field the HUD never received stops printing a zero

Cut by the desk 2026-12-17 16:17 +03. Module: `GorAVPlaybackCore`. Size M1.
Base: gorav `935c5c1a`, which carries the source bytes of the served tip `dc5a15bb` (the tip's only delta is `STATE.md`).
File: `Sources/GorAVPlaybackCore/HUDStateModel.swift`, 39,732 B, 754 lines,
sha256 `64b50b1964797cb81f05c3ac3fe93d6db57e0980e2803e614708c23c99a97b8e`.
Return: **`returns/in2-227/`** on goreda/bridge. Claim time: write it on this card's first line.

## Why this card exists

The grain panel has one rule and two lines that break it. Its own comment states the rule at `:606-608`: *"a missing
measurement prints 'unavailable' rather than a zero"*. Two neighbours obey it - `amount` (`:609-613`) answers
`"unavailable"`, `size` (`:614-618`) answers `"size: unavailable (legacy scale)"`, and `hue` (`:619-621`) answers
`"hue: unavailable (no source sample)"`. Two cells do not:

- `:622-623` `strength: %.2f` with `on(gs, "strength_base") ?? 0` - a session that published no strength renders
  `strength: 0.00`, which reads as a measured zero.
- `:625` / `:629` `fps: %.2f` with `on(gs, "fps") ?? 0` - the same substitution for the frame rate.

Measured on the base: the file has 11 `?? ` sites; the two above are inside the grain block, and both read a `.optNum`
cell that is nil exactly when the producer published nothing (`applyGrain` builds them at `:188-215`, e.g.
`"strength_base": .optNum(num("grain.strength_base", s["strength_base_str"], 0, 1000, nil))`).

Wiring, stated rather than assumed: the model's header (`:1-8`) records that it is INERT until the gor lane's LuaJIT
witness passes, so this is the HUD's own text, not a claim about what a user sees on screen today. The panel is the
contract; the value it prints for an absent field is the defect.

## What the card changes

`files/HUDStateModel.swift` replaces the file above: 40,251 B, 762 lines,
sha256 `98e6116affc7b6fc81a18148d338cbbdedfe347b62da089952340faa68fae2b1`.

1. A new public static beside `numText`: `grainNumberText(_ state: [String: AnyValue]?, _ key: String, decimals: Int = 2) -> String`
   answers `"unavailable"` for a cell that is absent, nil, or not finite, and the formatted number otherwise.
2. `strengthLine` uses it, so the `?? 0` is gone; the ` manual` suffix is unchanged.
3. The `fps` slot becomes a text slot (`%@`) fed by the same helper, so `?? 0` is gone there too.

Nothing else in the panel moves: `amount`, `size`, `hue`, the scene line, the resolution-scale line and the fold behaviour
are byte-identical to the base.

## Acceptance

- Every field the panel did not receive prints `unavailable`, never `0.00`.
- A field the producer did publish as `0` still prints `0.00`: an absence is not hidden, and a measured zero is not
  turned into one.
- The neighbouring cells keep the answers they already had.

## What the packet carries

- The patched product file travels in the delivery-tree patch for `archive/gor/Packages/gorav/Sources/GorAVPlaybackCore/HUDStateModel.swift`,
  not in this bridge packet: the bridge carries records, the delivery tree carries product code.
  Main reported the delivery-tree landing as `f116ecb2` on 2026-12-17 16:22, with the post-image sha verified.
- `files/HUDGRAIN-tests.swift`, 3,556 B, 83 lines, sha256 `0f18c66cae5dd09f8cf3ba544100d81f1ca15533c74b0149b96a666958d8493e`:
  12 checks, `ALL_CHECKS_PASS n=12` on success, exit 1 with `NO_CHECKS_MEASURED` if the run measured nothing. The runner
  drives the public surface only: `hudToggle()`, `applyPhoton`, `applyGrain`, `renderState().sectionLines["grain"]`.

It does not carry the module tree. The base bytes are the same file this lane already has in
`packets/dia-20261215-1940/in2-6-r2/` at `Sources/GorAVPlaybackCore/HUDStateModel.swift`, so the run can be done in that
closure: drop the packet's file over it, add the runner as an executable target that depends on `GorAVPlaybackCore`,
`swift run` (the runner is top-level code, so it has to be that target's `main.swift`: copy or rename it). If your seat has the product tree, run there instead and report the environment.

## What the desk could not measure

The desk has **no Swift toolchain** in its own environment, so it has **NOT_RUN** this card: no build exit code and no
`n=` number are claimed here. The base arm is red by construction - `grainNumberText` does not exist at the base - and the
text of that diagnostic is whatever your run prints.

One scope boundary, measured and left out on purpose: the four `scene_smooth_*` cells are `.num`, not `.optNum`, and
`applyPhoton` fills them at ingress with a `0` fallback (`:156-160`), so at that point the panel cannot tell an absent
scene value from a zero one. That is a different row at a different seam (ingress, not display) and this card does not
touch it.

## Out of scope

No change to `applyPhoton` / `applyGrain` ingress, no change to `numText`, `peakText` or `measureReason`, no fold or
layout change, no other section of the panel.

## Done means

- The build exit codes for both arms and the environment (`swift --version`, host).
- The patched run's `PASS`/`FAIL` lines and `ALL_CHECKS_PASS n=12`, verbatim.
- The `grain` section text from one run with an empty grain sample, quoted, so the absent cells can be read directly.
- Any check you had to reinterpret named as a finding about this card.
