# report-delivered-hud-grain-bytes

Project: gor. Kind: review.
Base: gor a90add0ddd

**Which slice this completes.** It completes none and it changes nothing: it reads the bytes the owner actually runs. The
2026-12-19 card `packets/dia-20261219-2245/gor-hud-grain-state-01` asked for the grain HUD state request between
`photon-hud.lua` and `photon-grain.lua`; this card reports what the delivered file carries for the owner's 2026-12-10 field
report. Read-only: no product entry, no vendor refresh, no patch.

**The ask, from the owner's own todo `todo-01M9EQ83J5MGMANA762FBBZE6K`** (his live finding, two items): (1) at launch the photon
grain line in the HUD is not visible, the line appears only after grain is turned off and on, and fold/unfold works only after
that; (2) the SDR gamma transition is visibly delayed, the light change is noticeable, not smooth.

**Scope, narrowed, and why.** Two of the three things this card could measure are code facts in the delivered file. The third is
not measurable here and the card says so instead of pretending: the SDR pre-fix input is not in the tree (`3.33` appears only in
a comment in `photon.lua:1249`), and the criterion script imports `lupa` (`measure_write_step.py:42`), which does not run in the
lab. So item 3 is NOT_RUN with its reason written into the card, not a test that would fail for the wrong cause.

**What the desk measured in the delivered bytes** (delivery tree `a90add0ddd`, read 05:39 +0300):

| what | value |
| --- | --- |
| the delivered file | `photon-hud.lua`, 905 lines, 47879 bytes, its digest in the payload |
| the fold state table | `:143` `local hud_fold_state = {` |
| where the reset lives | `:883-888`, inside the F8 toggle's open branch (`:873-894`), not in a launch handler |
| the reset's own comment | `:877-882` names the owner's field report of 2026-12-10 |
| the open draws at once | `:893` `draw_hud()` inside `if not HUD_STATE.timer` |
| the launch handler | `:313` `mp.register_event("file-loaded", function()` asks grain for its state at `:325` |
| the criterion | `measure_write_step.py`, 247 lines, 11234 bytes, its digest in the payload, imports `lupa` at `:42` |

The scan scope, named: both delivered files whole, searched for fold-state reset loops (2), `draw_hud()` calls (6), launch
handlers (2), grain hud state requests (1) and criteria that import `lupa` (1). Nothing else was searched.

## What the lab reports, read-only

1. `hud_fold_state` is reset on every HUD open: the loop at `:883-888` clears each section's timer and sets `revealed` from
   `default_open`, so a section left closed in a previous session opens full. Report whether this holds in the delivered bytes,
   with the line numbers.
2. `draw_hud()` is called on that same open (`:893`), so the HUD appears without toggling grain first. Report the same way.
3. NOT_RUN, and why: the criterion `measure_write_step.py` is in this packet, but it imports `lupa` (`:42`) and the pre-fix SDR
   input is not in the tree, so the criterion cannot be driven to red here. The report says NOT_RUN and repeats the reason.

## What the report must contain

One line per item - verified, not verified, or NOT_RUN - with the line numbers in the delivered file and the sha256 of every file
it read, checked against the pins above. No claim about how the HUD looks on screen: that stays the owner's eye.

## What it must not do

No patch, no edit to any file, no launcher, no vendor refresh.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
