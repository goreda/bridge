# gor-writer-order-01: when two callers write in one frame, the receipt names which write lands

Cut 2026-12-19 23:00 (+03). For: 1ns. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

Four call sites reach the same writer. If two of them run in one frame, the last write wins and the earlier one
leaves no trace. This card asks which caller won, and whether anything records the write that lost.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `w1` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1316` | `SDR_STATE.write_gamma(now)` | caller (caller 1) |
| `w2` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:6254` | `SDR_STATE.write_gamma(common.photon_clock())` | caller (caller 2) |
| `w3` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:6413` | `SDR_STATE.write_gamma(common.photon_clock())` | caller (caller 3) |
| `w4` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:7342` | `SDR_STATE.write_gamma(common.photon_clock())` | caller (caller 4) |
| `w5` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1141` | `function SDR_STATE.write_gamma(now)` | target (the writer they reach) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- A session in which two callers ask for different values in the same frame: the value written, the caller that
- produced it, and the line it came from.
- Whether the losing write leaves any trace, answered from the source with the line that would carry it, or the
- statement that nothing records it.
- A session in which the two callers agree, so the receipt shows the difference is in the disagreement, not in the
- order of two equal writes.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
