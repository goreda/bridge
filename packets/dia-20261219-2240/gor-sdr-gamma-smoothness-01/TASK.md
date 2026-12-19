# gor-sdr-gamma-smoothness-01: a gamma transition is judged by a step criterion or by a total duration, and the receipt says which

Cut 2026-12-19 22:40 (+03). For: the gor lane. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

A gamma transition runs through the writer, the settle-ramp branch and the quantiser, and four call sites reach
it. The open question is which criterion the current behaviour violates: the size of one step, or the total time
the transition takes. This card asks for both numbers per case, not an opinion about which matters.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `s1` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1141` | `function SDR_STATE.write_gamma(now)` | target (the writer) |
| `s2` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1230` | `g = SDR_STATE.sm.settle_ramp(SDR_STATE.adapted_gamma, target_g, dt_step, r_end - now)` | caller (the ramp branch) |
| `s3` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1271` | `local g_quant = clamp(SDR_STATE.sm.SETTLE_DEADBAND_RAMP * math_abs(SDR_STATE.adapted_gamma), 0.001, 0.005)` | target (the quantiser) |
| `s4` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1316` | `SDR_STATE.write_gamma(now)` | caller (caller 1) |
| `s5` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:6254` | `SDR_STATE.write_gamma(common.photon_clock())` | caller (caller 2) |
| `s6` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:6413` | `SDR_STATE.write_gamma(common.photon_clock())` | caller (caller 3) |
| `s7` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:7342` | `SDR_STATE.write_gamma(common.photon_clock())` | caller (caller 4) |

The recorded figure relayed to the desk is a transition from 1.6 to 1.0 at 24 fps taking 37 writes over
1.54 s. It is quoted, not measured here, and the card asks you to reproduce or refute it.

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- For each case: the number of writes, the largest single step, the smallest step and the total duration, each
- named against the line that produced it.
- The two criteria stated separately: what a step criterion would allow at this frame rate, and what a duration
- criterion would allow, with the number each one gives for the recorded transition.
- A case at a second frame rate, so the receipt shows which criterion moves with the frame rate and which does
- not.
- If the transition cannot be observed from the writer alone, say which call site you had to drive and what you
- could not see.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
