# gor-hdr-ramp-callers-01: do the two HDR apply callers write the same thing for the same input?

Cut 2026-12-20 03:21 (+03). For: 1ns. Class: product card (real product slice; the lines are the delivered
tree's, not a fixture the desk wrote). Accountable: the player lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

The HDR write is split off from the decision. `update_hdr` decides, `HDR_STATE.apply` writes, and the split has
two callers: the 10 Hz timer, which passes the raw target, and the time-pos frame driver, which re-applies
`HDR_STATE.target_nit` behind a cost gate. The note above the split says why it was split: `update_hdr`'s own
filters are per-call lerps, and running the whole function at frame rate would speed those up 2.6x and change the
design's time constants.

The question is whether the two callers produce the same write for the same input, and where they do not, whether
that difference is the intended one. The gate at `p4` is the place a difference would come from: the frame driver
returns without writing when the write's peak cost over the frame dt is above 50, so a ramp can go a frame with no
write while the timer path would have written.

Pins, read off the delivered tree `09f05a47c00d5d22d73aa25c9a204fa3f79a9e42`
(`archive/gor/Resources/vendor/mpv/scripts/photon.lua`, 8348 lines, blob `[product blob]`):

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `p1` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5679` | `HDR_STATE.apply = function(raw_target)` | target |
| `p2` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5903` | `HDR_STATE.apply(raw_target)` | caller |
| `p3` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5959` | `HDR_STATE.apply(HDR_STATE.target_nit)` | caller |
| `p4` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5958` | `if HDR_STATE.write_ms_peak and HDR_STATE.write_ms_peak / fdt > 50 then return end` | target |
| `p5` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5675` | `-- HDR application layer: update_hdr decides, this writes. The split exists` | measurement |

`files/pins.tsv` is the same table in machine form.

## What the receipt must show

- For one ramp, the writes both callers make: which caller wrote, with which target, on which frame, and the value
  the write carried. Numbers, not a reading of the diff.
- The `write_ms_peak` value each time the gate at `p4` returned early, and the frame dt it was compared against, so
  the reader can see whether the 50 threshold was crossed and how often.
- Whether `last_apply_frame` and `last_step_t` coalesce the two callers into one write per frame or allow two, and
  the count of writes per frame over the ramp.
- The lerp rates of `adapted_pq` and `drive_pq` at frame rate against the 10 Hz rate, so the note's 2.6x claim is
  checked rather than quoted.
- A ramp that crosses the gate's threshold in both directions, so the early return is shown happening and clearing.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is `files/pins.tsv` (the 5 rows), `files/check_pins.py` and `run.sh`; no product
file and no product bytes travel with it.

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- Each answer is backed by a printed number or line.
- The compile status is stated for the tree you read.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
