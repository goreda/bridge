# gor-deadband-step-01: a step smaller than the deadband floor is swallowed, and the receipt says where

Cut 2026-12-19 23:00 (+03). For: 1ns. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

The quantiser clamps the ramp's step to a floor and a ceiling. A transition whose step falls under the floor
writes nothing at all, so a slow transition can stall while the total duration grows. This card asks for the
step sizes on both sides of that floor and for the frame at which the writes stop.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `d1` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1271` | `local g_quant = clamp(SDR_STATE.sm.SETTLE_DEADBAND_RAMP * math_abs(SDR_STATE.adapted_gamma), 0.001, 0.005)` | target (the clamp) |
| `d2` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1230` | `g = SDR_STATE.sm.settle_ramp(SDR_STATE.adapted_gamma, target_g, dt_step, r_end - now)` | caller (the ramp that feeds it) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- The step the ramp produced and the value the clamp let through, per frame, for a transition that starts large
- and ends small, until the writes stop.
- The frame index where the writes stop, and the step size at that frame, next to the floor value the clamp line
- names.
- A transition that ends exactly at the floor, so the boundary is shown from both sides rather than inferred.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
