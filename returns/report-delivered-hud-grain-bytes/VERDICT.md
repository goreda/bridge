# report-delivered-hud-grain-bytes - the desk's verdict

**Label: (b) measured, and the deliverable is the answer.** This is a read-only review card: it changes nothing
in the product, so there is no landing to owe and none to wait for. The card's own record dates it
`2026-12-21` (`RETURNS-1NS.md:159`, "RECEIVED - read-only"); this file is the desk's verification of it against
the delivered bytes, written 2027-01-02.

## The bytes it was measured on

`photon-hud.lua` at the gor delivery tree `a90add0ddd`, path
`archive/gor/Resources/vendor/mpv/scripts/photon-hud.lua`: **905 lines, 47879 B, sha256
`2752d3b0d4df51c0a8d916631f85fd4f176574f7365c49a24c1bd1731b0e6418`**. Supplied by main at 05:31 +03 and
measured here; the card's own line count and byte count match it exactly, which is why this is the revision the
card was written against and not a near one.

## The three items the card asks for

1. **Verified.** `hud_fold_state` is reset on every HUD open: `:873` `mp.add_key_binding("F8", "toggle-hud",
   function()` opens the toggle, and inside its open branch `:883-888` loops `for _, state in pairs(hud_fold_state)`
   killing each timer and setting `revealed = state.default_open and math.huge or 0`. The comment at `:877-882`
   names the owner's 2026-12-10 field report. The table itself is declared at `:143`.
2. **Verified.** `draw_hud()` is called on that same open, `:893`, inside `if not HUD_STATE.timer`, so the HUD
   appears without toggling grain first. The launch path is separate and also present: `:313`
   `mp.register_event("file-loaded", function()` asks grain for its state at `:325`
   (`mp.commandv("script-message", "photon-grain-hud-state-request")`).
3. **NOT_RUN, and the card says why.** The criterion `measure_write_step.py` imports `lupa` (`:42`) and the
   pre-fix SDR input is not in the tree, so the criterion cannot be driven to red here. This is the card's own
   item 3 and it stays NOT_RUN; nothing in this verdict upgrades it.

## What is not claimed

No claim about how the HUD looks on screen - that stays the owner's eye. No run of mpv: the desk read bytes, it
did not run the product.

## Why there is no landing commit

A read-only review's deliverable is its answer, and the answer is in the tree. A landing would be a change to
`photon-hud.lua`, which this card explicitly must not make ("No patch, no edit to any file, no launcher, no vendor
refresh"). The dispatch row therefore carries `landing_verified=not-applicable`, not `unmeasured`: nothing was
owed, so nothing was left unchecked.
