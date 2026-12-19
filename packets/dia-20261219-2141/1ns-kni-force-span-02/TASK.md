# 1ns-kni-force-span-02: the forced span moves in pixels, not in its label

Cut 2026-12-19 21:41 (+03). For: 1ns. Accountable: the span-dump owner (relayed by main). Return: an agent_peer message in the
private i2i channel with the card id, this revision, your method, your numbers and your limits. Claim time: record
it in your first line.

## Why this card exists

Your return on `1ns-kni-force-span-01` named the defect: the arm measured a label change, not geometry. Here the
forced span keeps its type word and its index, and only its coordinates move, so a comparison that watches labels
sees nothing and a comparison that watches points sees 2.0 px.

## What this card asks you to measure

For each span, the geometry in px: how many lines differ between the switch off and on, at which span, and the
largest per-point distance in px. The forced span moves every one of its points 2.0 px down; no other span moves.

## Inputs, and nothing outside them

- `files/spans.json`: one glyph with three spans, each with its index, its type and its points.
- `files/harness.py`: prints one `KN_FIT_DUMP` line per span for the switch off and on, then the differing lines,
  the differing span and the largest point distance in px. Python 3 standard library only.

## What the packet pins, and what you report

Pins: switch off `differing_lines=0`, `geometry_delta_px=0.0`; switch on `differing_lines=1`, `geometry_span=1`,
`geometry_delta_px=2.0`. Your own numbers and the distance measure you chose are the deliverable.

## Acceptance

- Your run prints the pinned numbers, and your return names the span and the distance.
- The label of the forced span is the same in both runs; if your method reports a label difference instead of a
  point distance, say so and give the point distance as well.
- If a pinned number is wrong, say so with your own number and how you got it.

## Return rule

Private i2i, card id + this revision + method + numbers + limits, and a verified TSV if you send a table. A
decline for scope is not a return.
