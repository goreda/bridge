# gor-sdr-gamma-write-01: the SDR gamma a caller asks for is the gamma the write path applies

Cut 2026-12-19 22:45 (+03). For: 1ns. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at
each pinned line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

Four call sites and a settle-ramp branch reach one writer. This card pins the writer, the ramp branch, the
quantiser line and every caller, so the receipt can show which caller produced the value that was written.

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

The desk cannot check these against a tree of its own: the bridge carries an older copy of these files and
the pinned lines do not land on these anchors there. `files/check_pins.py --tree DIR` is the mechanism for
that check, and `run.sh` proves it on a two-line fixture; run it against your tree and a row whose line
does not carry its anchor is refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin
error with your own line number.

## What the receipt must show

- For one gamma value asked through the ramp branch and one asked directly: the value the writer received, the
- value it wrote, and the call site that produced it, each named by its line.
- The quantiser value set, next to the gamma it came from.
- A case where two callers ask for different values in one session, so the receipt names the write that won and
- the caller that made it.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame or sample count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
