# gor-hud-grain-state-01: the grain HUD state request answers with the state in effect

Cut 2026-12-19 22:45 (+03). For: 1ns. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at
each pinned line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

The HUD asks the grain side for its state and something must publish it back. This card pins the request line,
the file-loaded handler that fires it, the script-message registration that answers, the publisher, and the key
that shows the result.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `g1` | `archive/gor/Resources/vendor/mpv/scripts/photon-hud.lua:325` | `mp.commandv("script-message", "photon-grain-hud-state-request")` | target (the request line) |
| `g2` | `archive/gor/Resources/vendor/mpv/scripts/photon-hud.lua:313` | `mp.register_event("file-loaded", function()` | caller (fires the request) |
| `g3` | `archive/gor/Resources/vendor/mpv/scripts/photon-grain.lua:1736` | `mp.register_script_message("photon-grain-hud-state-request", function()` | response (receives and answers) |
| `g4` | `archive/gor/Resources/vendor/mpv/scripts/photon-grain.lua:1545` | `local function gr_publish_hud_state()` | target (publishes the state) |
| `g5` | `archive/gor/Resources/vendor/mpv/scripts/photon-hud.lua:873` | `mp.add_key_binding("F8", "toggle-hud", function()` | caller (the key that shows it) |

The desk cannot check these against a tree of its own: the bridge carries an older copy of these files and
the pinned lines do not land on these anchors there. `files/check_pins.py --tree DIR` is the mechanism for
that check, and `run.sh` proves it on a two-line fixture; run it against your tree and a row whose line
does not carry its anchor is refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin
error with your own line number.

## What the receipt must show

- The published state line, printed once, with the grain settings that were in effect when it was requested.
- The path it travelled, named by line: the file-loaded handler, the request, the script-message registration, the
- publisher.
- One run where the grain settings differ from the previous run, so the published numbers are shown to move with
- them rather than being a constant.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame or sample count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
