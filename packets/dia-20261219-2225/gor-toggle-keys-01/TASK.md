# gor-toggle-keys-01: F9 and F8 reach the toggle bodies, and the claim enum decides it

Cut 2026-12-19 22:25 (+03). For: the gor lane. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at
each pinned line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

The key claim enum and its route function decide whether a key is a toggle; the mpv key name is the bridge to
the lua side. This card pins all four, plus both toggle bodies, so the receipt shows the decision and the body
it reached for each key.

## Pins

The architect read these off the delivery tree at cut time (tip `8b43da40d8c04a4244a95390938519bcebe9e5b7`, fetched 2026-12-19 22:17 +03),
each with the anchor text that sits on the line, so a reader can check a row without opening the tree.
`files/pins.tsv` is the same table in machine form: pin, file, line, anchor, role, note. Where the
anchor is a bare function name or key name, that is the symbol the architect pinned, not the line's
whole text.

| pin | file:line | anchor on that line | role |
| --- | --- | --- | --- |
| `t1` | `Sources/gor/Controller/Input.swift:822` | `enum PhotonKeyClaim` | target (the claim) |
| `t2` | `Sources/gor/Controller/Input.swift:839` | `route(keyCode:modifiers:iptvActive:)` | target (the decision) |
| `t3` | `Sources/gor/Controller/Input.swift:831` | `isToggleKey` | target (the gate) |
| `t4` | `Sources/gor/Controller/Input.swift:567` | `mpvKeyName(_:)` | caller (the bridge to lua) |
| `t5` | `mpv/scripts/photon.lua:7483` | `photon_toggle_body` | caller (F9 body) |
| `t6` | `mpv/scripts/photon-hud.lua:873` | `F8` | caller (F8 body) |

The desk did not verify these against its own copy: the bridge's photon copy is a different revision
and the line numbers do not land on these anchors there, so the pin is taken as given and the receipt
is what settles it. If a row does not land on its anchor in your tree, say so with your own line
number and the revision you read.

## What the receipt must show

- A table of keys pressed in one session: the key code, the claim the route function returned, and the body it
- reached. F9 and F8 must appear as toggles with their own bodies.
- At least one key that must not toggle, shown returning a non-toggle claim, so the table discriminates rather
- than listing only the keys that work.
- The mpv key name each toggle was forwarded under, so the lua side's entry is named rather than assumed.

## Accept

- Every pinned row is named in the receipt by its file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame or sample count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
