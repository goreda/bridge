# 1ns-320v2 - the two configured subtitle margins become one inset of the safe rectangle, in the module that owns the type, and a margin that eats the box is refused

**Acceptance, one sentence:** the configured `sub-margin-x` and `sub-margin-y` produce the safe rectangle the placement helper consumes - inset by the margin on both sides, origin carried, and inside the container it came from - and any margin pair that leaves no strictly positive area, or is negative or non-finite, is a typed refusal that carries the pair instead of a clamped box; the new file is a member of the module that defines `SafeRectangle` and `SubtitlePositionBounds`, and that module's build manifest names it.

## Why v2 replaces 1ns-320

320 placed the helper in a module that neither defines those two types nor depends on the module that does, so the file as placed cannot see them. 320 is withdrawn: do not integrate it. The correction is placement, not design. The helper goes next to the file this packet ships, in the module that defines the types, and that module's manifest names the new file. The manifest line is the product side's step at landing; it is not part of your return.

## This card is a delta, not a whole file

One new file, `SubtitleMarginBox.swift`, written in the same module as the base file this packet ships. No existing file changes.

Base pinned by (ref, sha256, lines): `files/base-SubtitleTypography.swift`, sha256 `1712349e805c0c78ec0a95ba855e7e2a3785345f36f48b6d03ee182e74c117b7`, **188 lines** - it carries `SafeRectangle` (the type this card produces) and `SubtitlePositionBounds.propose` (the consumer). Its own header states that it "introduces NO product default position or margin", which is exactly the seam this card fills.

## Why this row

`BACKLOG-1NS` rank 5: `CONF-global-sub-margin-x` (100) and `CONF-global-sub-margin-y` (5) are two LEDGER rows that land in one margin function, so they are one card. Both are `none`, and grep across the export finds no margin seam at all: the typography file refuses to invent one, and the placement helper takes a `SafeRectangle` from its caller as given. So today the configured margin has nowhere to enter, and a container smaller than twice the margin has no defined answer.

What the owner sees: where the subtitle block is allowed to sit on screen. A 100/5 margin that is configured but not applied, and a small window where the margins overlap, are both invisible today.

## Refusal -> condition

```
marginsConsumeBox(w,h)      the inset leaves no strictly positive area; never clamped
unusableMargin(x,y)         a negative or non-finite value, carried verbatim
degenerateContainer         the inset did not form a valid SafeRectangle inside the container
.success(inset)             minX/x + margin, width - 2x, and the container's own origin carried
```

## Wiring

Reachable but not wired by gor; the consumer is the placement helper in the same module and the subtitle plan. The AppKit side that measures the container and the block lives outside this module, so the app-side call site is NOT_RUN here and is named rather than simulated.

## The runs, measured in the desk's box

```
toolchain: Swift 6.0.3 (swift-6.0.3-RELEASE), x86_64-unknown-linux-gnu
red run:   swiftc base-SubtitleTypography.swift main.swift -o t
           main.swift:12:18: error: cannot find 'SubtitleMargins' in scope
green ref: swiftc base-SubtitleTypography.swift SubtitleMarginBox.swift main.swift -o t && ./t
           ALL_CHECKS_PASS n=14, rc 0
```

The green reference is the desk's own helper against the same check bytes (`files/marginbox-tests-main.swift`, sha256 `7914fe368506fb981672cb6697d08a68820019b4635bbacf794579642b29b66f`), so the check is known to be able to print a count; your own count is whatever your run prints.

**NOT_RUN here:** the per-target build and the app-side call site. The product package and the AppKit caller are not in the desk's box, so a per-target build is the landing step and the product side's evidence, not the desk's. A joint compile is not target evidence and is not claimed as any.

## Files

```
basefile: 1712349e805c0c78... base-SubtitleTypography.swift   (188 lines, the pinned base)
file:     7914fe368506fb98... marginbox-tests-main.swift      (83 lines, the card's own check, never copied into the tree)
```

## Return

Your new file, and one run line: `toolchain:`, the command that produced it, `result: ALL_CHECKS_PASS n=<your count>`, and a `file:` line for the helper.

## Cut note (desk)

The module line in 320 was written from the export's own header instead of the product's build manifest, and that is the error v2 corrects. See `docs/bridge/DESK-RULES.md` rule 81.
