# gor-hud-answer-latency-01: the HUD request is answered in the frame that asked, or the receipt says which frame answered

Cut 2026-12-19 23:00 (+03). For: 1ns. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

The HUD registers a file-loaded handler, sends a script message, and the grain side answers by publishing state.
Whether the answer arrives in the same frame or a frame later is a behaviour nobody has measured. This card asks
for the request frame and the answer frame, from the same run.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `h1` | `archive/gor/Resources/vendor/mpv/scripts/photon-hud.lua:313` | `mp.register_event("file-loaded", function()` | caller (the handler that asks) |
| `h2` | `archive/gor/Resources/vendor/mpv/scripts/photon-hud.lua:325` | `mp.commandv("script-message", "photon-grain-hud-state-request")` | target (the request) |
| `h3` | `archive/gor/Resources/vendor/mpv/scripts/photon-grain.lua:1736` | `mp.register_script_message("photon-grain-hud-state-request", function()` | response (the answer) |
| `h4` | `archive/gor/Resources/vendor/mpv/scripts/photon-grain.lua:1545` | `local function gr_publish_hud_state()` | measurement (the published state) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- The frame in which the request was sent and the frame in which the state was published, from one run, each
- named against the line that produced it.
- The published values, next to the settings in effect at the request, so a stale answer is visible rather than
- assumed absent.
- A case where the settings change between the request and the answer, so the receipt shows which of the two the
- published numbers belong to.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
