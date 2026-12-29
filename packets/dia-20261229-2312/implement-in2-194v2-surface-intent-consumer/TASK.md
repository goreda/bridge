# implement-in2-194v2 - the surface intent the plan carries: a named consumer for `decideSurfaceIntent`

Block dia-20261229-2312. Module: GorAVPlaybackCore. Size M1. Source: `Sources/GorAVPlaybackCore/ColorStage.swift` in the
gor delivery tree, product root `archive/gor/Packages/gorav` (inside the base archive the same root is the top-level
`Packages/gorav`, because the archive's paths are relative to `archive/gor`), at commit `5b343a3e8`, sha256
`76d4206fc69feff11cc74c52846e42fd0381da610dbf9305453483079c41ef75`, 226 lines, 10364 B. The bytes themselves do not
travel in this packet: this repository is public and product source does not go into it. They reach the lab by a private
channel, and `files/measured-at.txt` carries the digest and the counts so the lab can check what it was handed against
what this card names.

**This is the re-cut of in2-194** (`packets/dia-20261211-1513/in2-194`), which asked for a new file
`Sources/GorAVPlaybackCore/SurfaceIntent.swift`. That card could not land: a new file with no caller is a declaration,
and a declaration is not a product change.

**The premise moved, measured at base `5b343a3e8`: the declaration half is already in the tree.** `SurfaceIntent`,
`SurfaceIntentReason`, `SurfaceIntentDecision` and `decideSurfaceIntent(hintEnabled:decoderIsHDR:screenSupportsEDR:)` all
sit in `Sources/GorAVPlaybackCore/StageGeometry.swift`, under the heading
`Surface intent (CONF-global-target-colorspace-hint)`. What is missing is the half that makes them product: **nothing
calls the decision.** Measured at that base over `Sources` and `Tests`: `decideSurfaceIntent` occurs once, which is its
own definition; the property name `surfaceIntent` occurs zero times; no test file mentions any of the four names. So this
card writes no decision again and moves nothing. It gives the decision a consumer, and the consumer is `ColorStage.plan`.
A card that said "the types are missing" would have shipped a second copy of them into the same module.

**Two lessons this card carries, so the next seat reads them here instead of rediscovering them.**
The declarations were already in the tree, so a card that asked for them again would have shipped a second copy of
them into the module they already live in: a card's first measurement is whether the thing it asks for is already
there. And a digest plus a name is not a byte: the first cut of 194 named its base file by sha256 and its lab still
could not write the seam, because a digest says which bytes exist somewhere, never what they say. This card is cut
only because the bytes were in hand and read.

## What to build

1. The `ToneMapPlan` struct in `Sources/GorAVPlaybackCore/ColorStage.swift` gains `public let surfaceIntent: SurfaceIntentDecision`, set by the
   initialiser the plan is built with. It is the field the presenter reads instead of re-deriving the surface from the
   same three booleans, and it travels with the plan the way `receipts` already does.
2. `ColorStage.plan` gains one overload carrying the two inputs the plan could not see:
   `plan(source:target:hardwareToneMapper:hintEnabled:screenSupportsEDR:)`. It asks
   `decideSurfaceIntent(hintEnabled:decoderIsHDR: source.trc.isHDR, screenSupportsEDR:)` and carries the answer on the
   plan.
3. The three-argument entry point keeps its exact signature. It delegates, and the intent it carries is derived from its
   own target: a target built for an HDR transfer is a screen that reports EDR headroom, an SDR target is not, and the
   hint is on. That is a named choice rather than a silent default, and it is why the choice lands in the receipt line
   (4): this entry point has no screen report and no profile in front of it, and an HDR target is the module's own
   statement that the surface will be HDR.
4. The plan's `receipts` name the intent it carries: `surface-intent:<intent>`, with the reason appended when there is
   one (`surface-intent:tonemappedHDRtoSDR:hintDisabled`). A decision that travels silently cannot be read in a log, and
   a choice made from the target has to be visible as a choice.
5. The curve policy is not touched. This card adds a decision to the plan and one line to its receipts; it changes no
   tone-map rule, no peak, and no fallback flag. `hintEnabled: false` with an HDR source keeps whatever curve the target
   pairing already produced - recomputing it would be a new pixel policy inside a card about carrying a decision.

## The rule this card pins

With the hint off, no combination of inputs may return `.nativeHDR` - and after this card the answer is reachable from
the product path: `ColorStage.plan(... hintEnabled: false ...)` over an HDR source carries `.tonemappedHDRtoSDR` with
`.hintDisabled`, whatever the screen reports. A surface that claims a negotiated HDR intent while the profile says the
hint is off is claiming a capability the profile turned off.

## Layer 1 - what the base does today, measured at `5b343a3e8`

The `plan` function in `ColorStage.swift` branches on `source.trc.isHDR` and `target.targetTRC.isHDR` four ways -
sdr-to-sdr `none`, hdr-to-sdr `mobius`, sdr-to-hdr passthrough `none`, hdr-to-hdr peak-fits or `mobius` - then sets
`softwareFallback` when the curve is not `none` and no hardware mapper is present, and again for Dolby Vision without
one. It returns a `ToneMapPlan` carrying curve, peaks, saturation, gamut, fallback and receipts. **The plan has no
surface-intent field, and `decideSurfaceIntent` in `StageGeometry.swift` has no caller.**

## Layer 2 - the presenter's vocabulary, which this card mirrors and does not edit

`HDRNegotiatedIntent` and `PresenterHDRFallbackReason`, both in
`GorAVMetalPresenter/core/HDRSurfaceState.swift`, are the presenter's own names, and that module does not build on Linux.
`StageGeometry.swift` already mirrors them for exactly that reason. `HDRSurfaceState.swift` is reference only in this
card: it is not edited, nothing here imports the Metal module, and the presenter's call site is NOT_RUN on Linux and is
marked so.

## Layer 3 - what changes, and for whom

| caller | today | after |
| --- | --- | --- |
| `plan(source:target:hardwareToneMapper:)` | plan carries no intent | same curve, same peaks, same receipts plus one trailing `surface-intent:` line; carries the intent its target implies, hint on |
| `plan(...hintEnabled:screenSupportsEDR:)` | does not exist | carries the decision from the three booleans the caller actually holds |
| the presenter | re-derives the surface from its own enums | reads `plan.surfaceIntent`; the call site is macOS and is NOT_RUN here |

The one divergence this card writes down: the three-argument entry point answers EDR from the target, because it has no
screen report; the five-argument one answers it from the caller. Neither guesses, and both say so in the receipt.

## Done means

Eleven checks added to `Sources/color-stage-tests/main.swift`, named so the count cannot stand in for the set:

1. S1 hint off, HDR decoder: `.tonemappedHDRtoSDR` with `.hintDisabled` for **both** screen states - an EDR screen does
   not buy a negotiated HDR surface when the hint is off.
2. S2 hint off, SDR decoder: `.nativeSDR` with no reason.
3. S3 hint on, SDR decoder: `.nativeSDR` with no reason (nothing to extend, and an SDR stream is not a fallback).
4. S4 hint on, HDR decoder, EDR screen: `.nativeHDR` with no reason.
5. S5 hint on, HDR decoder, no EDR headroom: `.tonemappedHDRtoSDR` with `.noExtendedDynamicRangeHeadroom`.
6. S6 the ban asserted directly rather than inferred: over the hint-off half, no answer is `.nativeHDR`, asserted on the
   answers themselves and not on a count.
7. S7 the exhaustive sweep of all eight input combinations, asserting `.nativeHDR` occurs exactly once and only for
   (hint on, HDR, EDR), with the offending combination named in the failure line so a wrong arm is not reported as a
   wrong total.
8. S8 every `.tonemappedHDRtoSDR` answer in that sweep names a reason, and no other answer names one.
9. S9 the consumer, asserted on the plan and not on the free function: `ColorStage.plan(source: SourceSignal(trc:
   .bt2020PQ), target: <HDR target>, hardwareToneMapper: true, hintEnabled: false, screenSupportsEDR: true).surfaceIntent`
   is `.tonemappedHDRtoSDR` with `.hintDisabled`, and its receipts contain
   `surface-intent:tonemappedHDRtoSDR:hintDisabled`.
10. S10 purity: the same three booleans asked twice give equal decisions, and two identical plan calls give equal plans -
    the decision reads no state and the plan holds none.
11. S11 the existing callers are unchanged, and this is the check that can hurt: measured at the base, the three-argument
    entry point has **thirteen** call sites - eleven in `Sources/color-stage-tests/main.swift` (p1, p2, p3, p4, p5, p6,
    p7, p8a, p8b, p9, p11) and two in `Sources/render-graph-tests/main.swift`. For each of the thirteen the check reports
    one line naming the call site and its curve, its source peak, its target peak and its receipt list, and asserts them
    equal to the same line produced by the same input at the base: same input, same output, per call site. Curve and
    peaks are equal exactly; the receipt list must equal the base list with exactly one trailing `surface-intent:` line
    added, so a changed, dropped or reordered pre-existing receipt fails this check. A run that reports a total instead
    of thirteen lines has not run S11. The intent each call site must carry is the decision its own three inputs
    produce - the hint on, the decoder from the source's transfer characteristic, and the screen report from the
    target's - and never the target alone: a table built from the target measures its author's model, not the
    product. An HDR source on an SDR target is a tone-map that names `noExtendedDynamicRangeHeadroom`; an SDR source
    on an HDR target is `.nativeSDR`, because there is nothing to extend.

Separately, and not one of the eleven: the checks already in `color-stage-tests` (T1 to T11, with T4b) still pass
unchanged, including the override, the Dolby Vision fallback and the peak-fits pair, and the return states they were
re-run. The presenter's call site is NOT_RUN on Linux and is reported as such, never as passed.

Run: `swift run color-stage-tests`. Paste the command, the `color-stage-tests: <n> PASS, <n> FAIL` line and the exit
code, and paste the base run of the same target beside the post run for S11.

LIGHT: no macOS run on the lab side. Linux Swift 6.0.3 only. A row that cannot run on Linux is written NOT_RUN with the
reason, never as passed. The `color-stage-tests` target declares one dependency, `GorAVPlaybackCore`, which builds on
Linux; the root package graph is macOS-bound - a root build reaches
`GorAVEmbeddedShell/EmbeddedSessionSeam.swift` and stops on `no such module 'AppKit'` - so this card does not claim, and
must not be read as claiming, that the tree compiles at its base. `render-graph-tests` is named above for its two call
sites; whether it builds on Linux at this base is not measured here, so if it does not, S11's two lines from it are
NOT_RUN with that reason and the eleven lines from `color-stage-tests` still stand.

Base: goreda/gorav 5b343a3e8

base: goreda/gorav 5b343a3e8
step: read Sources/GorAVPlaybackCore/ColorStage.swift at that base - `ToneMapPlan` carries no `surfaceIntent`, and
      `ColorStage.plan` decides its curve from `isHDR` without asking `decideSurfaceIntent`
step: read Sources/GorAVPlaybackCore/StageGeometry.swift at that base - the four surface-intent names are there and
      `grep -rn decideSurfaceIntent Sources Tests` returns one line, its own definition
step: the absence this card is cut against is a missing consumer, not a missing declaration; the digest in
      files/measured-at.txt says which bytes that answer is about
file: Sources/GorAVPlaybackCore/ColorStage.swift
station: GorAVPlaybackCore
new file: none - this card changes an existing file

**The full identity of that revision is not in this packet and is not lost:** it is on the private channel, in the base
archive whose tar sha256 the desk measured as `62a7a990a67b27cab720d7e7af88ae7bade3278f325b0b8a8c6d1e7436b6c7c8` at
2026-12-29T23:06+03:00. This packet names the revision by seven characters and proves the bytes by sha256, which is what a
public surface carries.

**Where that commit resolves, so a 404 is not read as a base mismatch:** `5b343a3e8` resolves in
`goreda/instinct` at `archive/gor/Packages/gorav`, the vendored delivery tree this card's own pins call a tree
this repository cannot open. In `goreda/gorav` the ref did not resolve when this was measured, and the bytes are
identical in both trees at that commit - `ColorStage.swift` there is 10,364 B, sha256
`76d4206fc69feff11cc74c52846e42fd0381da610dbf9305453483079c41ef75`, the same bytes this card pins.

**Base, said once so nobody re-derives it:** this card names base `5b343a3e8` and the file
`Sources/GorAVPlaybackCore/ColorStage.swift` at it, sha256
`76d4206fc69feff11cc74c52846e42fd0381da610dbf9305453483079c41ef75`, 226 lines, 10364 B. The packet does NOT carry those
bytes: this repository is public and product source does not go into it. The digest matches the base tree, the bytes
reach the lab on the private channel, and `files/measured-at.txt` is what the lab checks its copy against.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda
integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command
with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file
of the return.

Return the whole changed file, the whole test file, the base you started from (it is NOT in this packet; its digest and
counts are in `files/measured-at.txt`), and a README that names the run command and its output. Nothing else.

Mechanical fields, so the gates read the packet's own statement rather than inferring it:

integrator: goreda
toolchain: Linux Swift 6.0.3, no macOS run on the lab side
target tree: goreda/gorav
target file: Sources/GorAVPlaybackCore/ColorStage.swift
delivers: the lab's return - the whole changed `Sources/GorAVPlaybackCore/ColorStage.swift` at base `5b343a3e8` (sha256
  `76d4206fc69feff11cc74c52846e42fd0381da610dbf9305453483079c41ef75`, 226 lines, 10364 B) with the test file carrying the
  eleven checks and a README naming the run command; goreda applies it on the gorav lane, because the file's own location
  is that tree
result line: the return states `rc=<int>` and `ALL_CHECKS_PASS n=<int>` on their own lines, beside the command and the
  PASS/FAIL counts, so the result is a measurement and not a sentence
runnable=no reason=the card's measurement is the lab's `swift run color-stage-tests` on Linux Swift 6.0.3 over the files
  the return carries; this packet ships no code to run, and the base bytes the change is against are not in this
  repository, so a run here would measure the absence of the change and nothing about the change itself
