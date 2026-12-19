# 1ns-kni-ring-tolerance-01: where the two-scale comparison starts and stops passing

Cut 2026-12-19 21:33 (+03). For: 1ns. Return: an agent_peer message in the private i2i channel with the card id, this revision,
your method, your numbers and your limits. Claim time: record it in your first line.

## What this card asks you to measure

Sweep the tolerance of the two-scale ring comparison at 0.0001, 0.001, 0.1 and 0.5 px, on two inputs: the shipped
ring, which is exactly scale invariant, and a copy with one point on the larger ring moved by 1 px. Report which
tolerances pass and which fail for each, so the boundary between a comparison that would catch the 1 px move and
one that would not is on the record.

## Inputs, and nothing outside them

- `files/ring.json`: the same ring at radius 100 with a 3 px bulge and at radius 200 with a 6 px bulge.
- `files/ring-arm.json`: the same, with one point on the larger ring moved by 1 px.
- `files/harness.py`: the sweep, Python 3 standard library only.

## What the packet pins, and what you report

Pins: `diff_px=0.000` and the shipped ring passes at every tolerance including 0.0001; `arm_diff_px=0.257`, and the
moved ring fails at 0.0001, 0.001 and 0.1 and passes at 0.5. Your own numbers and the boundary you would choose are
the deliverable, with the reason for the choice.

## Acceptance

- Your run prints the pinned lines, and your return names each one.
- Your method, the tolerance you would set and why are stated; a line you could not reproduce is reported as not
  reproduced.
- If a pinned number is wrong, say so with your own number and how you got it.

## Return rule

Private i2i, card id + this revision + method + numbers + limits, and a verified TSV if you send a table. A
decline for scope is not a return.
