# gor-toggle-keys-01: F9 and F8 reach their bodies, and the claim enum decides it

Cut 2026-12-19 22:45 (+03). For: 1ns. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at
each pinned line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

The key claim enum and its route function decide whether a key is a toggle, the mpv key name is the bridge to
the lua side, and each key has its own body. This card pins all of them, so the receipt shows the decision and
the body it reached for each key.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `t1` | `Sources/gor/Controller/Input.swift:822` | `enum PhotonKeyClaim {` | target (the claim) |
| `t2` | `Sources/gor/Controller/Input.swift:839` | `static func route(keyCode: UInt16, modifiers: NSEvent.ModifierFlags, iptvActive: Bool) -> Route {` | target (the decision) |
| `t3` | `Sources/gor/Controller/Input.swift:831` | `static func isToggleKey(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) -> Bool {` | target (the gate) |
| `t4` | `Sources/gor/Controller/Input.swift:567` | `private func mpvKeyName(_ event: NSEvent) -> String {` | caller (the bridge to lua) |
| `t5` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:7484` | `if SDR_STATE.toggle_gate("f9", common.photon_clock()) then photon_toggle_body() end` | caller (F9 body) |
| `t6` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:7483` | `mp.add_key_binding("F9", "toggle-photon", function()` | caller (F9 binding) |
| `t7` | `archive/gor/Resources/vendor/mpv/scripts/photon-hud.lua:873` | `mp.add_key_binding("F8", "toggle-hud", function()` | caller (F8 binding) |

The desk cannot check these against a tree of its own: the bridge carries an older copy of these files and
the pinned lines do not land on these anchors there. `files/check_pins.py --tree DIR` is the mechanism for
that check, and `run.sh` proves it on a two-line fixture; run it against your tree and a row whose line
does not carry its anchor is refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin
error with your own line number.

## What the receipt must show

- A table of keys pressed in one session: the key code, the claim the route function returned, and the body it
- reached. F9 and F8 must appear as toggles with their own bindings.
- At least one key that must not toggle, shown returning a non-toggle claim, so the table discriminates rather
- than listing only the keys that work.
- The mpv key name each toggle was forwarded under, so the lua side's entry is named rather than assumed.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame or sample count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
