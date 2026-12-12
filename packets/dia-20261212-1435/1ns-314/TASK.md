# 1ns-314 - with the HUD open, the photon toggle does nothing

Block dia-20261212-1435. Size M1. Base: `goreda/instinct` @ `mac-source-sync-20261103`. The hook is
**`photon-hud.lua`** - the menu and the physical key enter the same path, and that path is inside the Lua.

Named at the cut, from the delivery tree: `Sources/gor/Controller/Input.swift:540` maps the key codes
(`100: "F8", 101: "F9"`), and `Sources/gor/App/MenuActions.swift:511` (`menuPhotonHUD()`) sends a
`keypress F8`, whose comment says the keypress is "the same path as the physical F8 binding in
photon-hud.lua". So the Swift side is one entry point, and the guard that swallows the toggle while the HUD
is open is in the Lua.

**The desk did not open `photon-hud.lua` at the version the HUD golden declares** (905 lines, sha256
`2752d3b0d4df...`) - GitHub code search returned HTTP 403 rate limit at the cut - so **this card does not
name the guard's line.** Naming it is the first thing the lab does, and the card is not accepted until the
guard is named by file:line.

## The measurement that turns red to green

The Lua already has a harness: `Sources/hud-state-tests/lua-harness.lua` exposes `H.key(name)` (around
**:74**) which calls the script's own key binding, plus `H.msg`, `H.setprop`, `H.setnow`. So the toggle is
measurable without a Mac:

1. open the HUD (`H.key("F8")`, the path the menu sends),
2. send the photon toggle (`H.key("F9")`),
3. read the photon enable state the script publishes.

**Today the state does not change while the HUD is open.** After the fix it flips, and the same sequence
with the HUD closed flips it as it does today - both runs, or the fix is a different bug.

## Red first, on the base

The base run shows the toggle leaving the state unchanged with the HUD open, and changing it with the HUD
closed. Both halves are in the base log: the second is the control proving the harness can see the toggle
at all.

## NOT_RUN

- **macOS: not claimed and not needed.** The measurement is the Lua under the harness.
- **`photon-hud.lua` at 905 lines / `2752d3b0` was not opened by the desk** (403 at the cut), so the guard
  is unnamed here and the lab names it.
