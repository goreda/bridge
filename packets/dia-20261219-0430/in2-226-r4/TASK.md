# in2-226-r4 - the packet now carries the PATCHED product file, which is what the tests import

Re-cut by the desk 2026-12-19 04:30 +03, third re-cut of this card, and the fix for the defect the lab measured:
the 04:06 r2 added a target file and the 04:20 r3 added the module target, but both carried the **base** file, so the
runner was compiled against an API the card's change has not added yet. The lab's words at 01:07 UTC were exact -
"the supplied files still match the baseline and unchanged runners, not the patched inputs".

What changed in this packet, and nothing else:

| file | r3 carried | r4 carries |
| --- | --- | --- |
| `Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift` | the base, `0cd42dc18175...` | **the patched input**, `e21071e8791275f348276996e86e4e48ad8612590d42fa4bff49a40ad81dfd86` (9,994 B, 144 lines) |
| `Sources/run/SHARPCMD-tests.swift` | the 12-17 runner | unchanged in shape; see the note below |

The base this patch applies to is the file as it sits at gorav `935c5c1a` (9,259 B, 142 lines, sha256 `0cd42dc18175...`), byte-identical at
`origin/main` `7a353238`. The post-image is the file the card's own delta produces: it was reproduced here by applying the
card's delta to the base and hashing the result, and the hash matches the post-image recorded when the card was cut, so the
file in this packet is the patched input and not a reconstruction.

No other file in this packet changed.

Build and run, one command:

    cd files && swift run run

Expected: `ALL_CHECKS_PASS n=<count>` with the card's count. A run that prints `n=0` is not a pass. Return path
`returns/in2-226-r4/`. The r3 packet is superseded and must not be run.

---

# in2-226-r3 - self-contained: the module the tests import is built from this packet

Re-cut by the desk 2026-12-19 04:20 +03, second re-cut of this card. The 12-17 packet carried no target file; the
04:06 r2 added the file but the tests `import GorAVPlaybackCore`, and that module was not provided, so it still could not
compile. This packet provides the module itself: `files/Package.swift` declares a library target named `GorAVPlaybackCore`
holding `Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift` and an executable target `run` holding the tests.

Build and run:

    cd files && swift run run

Expected: the test file prints `ALL_CHECKS_PASS n=<count>` with a non-zero count; a run that prints `n=0` is not a pass.

Contents: `Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift` (sha256 `0cd42dc18175eed329b2f4d1ee66e8ae9a20a136f8b15e18eba04f3949385e82`, base gorav `935c5c1a`, byte-identical at `origin/main` `7a353238`),
`Sources/run/SHARPCMD-tests.swift`, `Package.swift`. Return path `returns/in2-226-r3/`.

---

# in2-226 - a sharp command that was not applied is refused by its own name

Cut by the desk 2026-12-17 16:17 +03. Module: `GorAVPlaybackCore`. Size M1.
Base: gorav `935c5c1a`, which carries the source bytes of the served tip `dc5a15bb` (the tip's only delta is `STATE.md`).
File: `Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift`, 9,259 B, 142 lines,
sha256 `0cd42dc18175eed329b2f4d1ee66e8ae9a20a136f8b15e18eba04f3949385e82`.
Return: **`returns/in2-226/`** on goreda/bridge. Claim time: write it on this card's first line.

## Why this card exists

The command surface answers success for commands it did not apply. Measured on the base file:

- `command(_:value:now:)` is a 24-line body with **11 `return true`** and **1 `return false`**.
- **Eight** of those true answers are `guard let value else{return true}`: `photon-sharp-set-global` (`:112`),
  `set-halo` (`:117`), `set-texture` (`:118`), `set-fine` (`:119`), `set-medium` (`:120`), `set-coarse` (`:121`),
  `set-content-adapt` (`:122`), `set-temporal-mode` (`:123`). A caller that drops the value is told the command ran.
- **Three** more invent a value the caller never sent and apply it: `fine-coarse` runs `clamp(value ?? 0.5,0,1)` (`:113`),
  `noise-gate` runs `clamp(value ?? 0.1,0,1)` (`:114`), `set-algo` runs `Int(clamp(floor(value ?? 0),0,4))` (`:115`).
  The first two then set `manualFine = true` / `manualNoise = true`, so an invented default becomes a manual override
  that the scene feed will not clear for 20 seconds (`:85-86`).
- `photon-sharp-amount` (`:111`) answers true and changes nothing when no value arrives.
- The only false is `default:return false`, the unknown-message answer.

The file's own doc comment already promises the opposite ("Bad/unsupported values throw, so a host may retain the existing
visible refusal instead of no-oping", `:102-103`). The refusal channel it needs is already declared and unused:
`PhotonSharpRuntimeError.invalidCommand(String)` appears in the enum at `:3` and is thrown nowhere in the file.

The wiring is **unknown, not dead**: `grep -rn '\.command('` over the 156-file closure returns zero call sites, and this
lane's rule is that a public entry point whose caller sits outside the closure is a seam. The desk cannot say which host
calls it; the defect is in what the surface answers, not in who listens.

## What the card changes

`files/PhotonSharpRuntime.swift` replaces the file above: 9,994 B, 144 lines,
sha256 `e21071e8791275f348276996e86e4e48ad8612590d42fa4bff49a40ad81dfd86`.

1. `PhotonSharpRuntimeError` gains `case missingValue(String)`; no existing case is removed or reordered.
2. Each of the eight `guard let value else{return true}` throws `missingValue(name)` instead of answering true.
3. `fine-coarse`, `noise-gate` and `set-algo` require a value and use it: no `?? 0.5`, no `?? 0.1`, no `?? 0`. The manual
   flags are set only after a real value passed the guard.
4. `photon-sharp-amount` refuses a valueless call instead of doing nothing.
5. `default:return false` and the existing `invalidValue` / `invalidTime` throws are untouched.

After the patch the function has no `else{return true}` left; every true answer follows a command that ran.

## Acceptance

- A command that was not applied is refused **by name**, not answered true.
- No invented default survives: `fine-coarse`, `noise-gate` and `set-algo` apply only a value the caller sent.
- The manual flags open only when a real value arrived.
- A real zero is a real value: `set-fine` with `0` applies and is not refused.
- The unknown-message answer stays `false`, and `invalidValue` / `invalidTime` still throw.

## What the packet carries

- The patched product file travels in the delivery-tree patch for `archive/gor/Packages/gorav/Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift`,
  not in this bridge packet: the bridge carries records, the delivery tree carries product code.
  Main reported the delivery-tree landing as `f116ecb2` on 2026-12-17 16:22, with the post-image sha verified.
- `files/SHARPCMD-tests.swift`, 4,083 B, 91 lines, sha256 `f70e42c3d1fac8e6fc15888874a094c350b3359fa8a3b27cdd136b8a3d0a6f52`:
  18 checks, one `PASS`/`FAIL` line each, `ALL_CHECKS_PASS n=18` on success, exit 1 with `NO_CHECKS_MEASURED` if the run
  measured nothing.

It does not carry the module tree. The base bytes are the same file this lane already has in `packets/dia-20261215-1940/in2-6-r2/`
at `Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift`, so the run can be done in that closure: drop the packet's file over it,
add the runner as an executable target that depends on `GorAVPlaybackCore`, `swift run` (the runner is top-level code, so it has to be that target's `main.swift`: copy or rename it). If your seat has the product tree,
run there instead and report the environment.

## What the desk could not measure

The desk has **no Swift toolchain** in its own environment, so it has **NOT_RUN** this card: no build exit code and no
`n=` number are claimed here. The base arm is red by construction - `missingValue` does not exist at the base, so the runner
cannot compile against it - and the text of that diagnostic is whatever your run prints. Do not accept a number from this
card's prose; the number has to come from your run.

## Out of scope

No other file, no re-write of the runtime's smoothing, no change to `parameters` or to the Lua twin. The grain runtime's own
command surface (`PhotonGrainRuntime.command`) is a separate row and is not this card.

## Done means

- The build exit codes for the base arm and the patched arm, and the environment (`swift --version`, host).
- The patched run's `PASS`/`FAIL` lines and `ALL_CHECKS_PASS n=18`, verbatim.
- One line for any check that failed, with the value it printed.
- A return that names a check you had to reinterpret as a finding about this card, rather than bending the runner to match it.
