# 1ns-kni-census-order-01: the same census on the same glyphs in a different order

Cut 2026-12-19 21:33 (+03). For: 1ns. Return: an agent_peer message in the private i2i channel with the card id, this revision,
your method, your numbers and your limits. Claim time: record it in your first line.

## What this card asks you to measure

Run the span census twice: once on the 62 glyph set, once on the same set shuffled into a different order. The
counts must not depend on the order, and the set of glyph ids must be the same set. A census whose total moves
when the order changes is counting something other than the data.

## Inputs, and nothing outside them

- `files/glyphs.json`: 62 closed paths.
- `files/glyphs-shuffled.json`: the same 62 paths in a shuffled order.
- `files/harness.py`: the two censuses and the comparison, Python 3 standard library only.

## What the packet pins, and what you report

Pins: `glyphs_a=62 glyphs_b=62`, `spans_total_a=460 spans_total_b=460`, `spans_min_a=4 spans_min_b=4`,
`spans_max_a=12 spans_max_b=12`, `same_ids=1`, `order_independent=1`. Your own numbers and method are the
deliverable.

## Acceptance

- Your run prints the pinned lines, and your return names each one.
- Your method and limits are stated; a line you could not reproduce is reported as not reproduced.
- If a pinned number is wrong, say so with your own number and how you got it.

## Return rule

Private i2i, card id + this revision + method + numbers + limits, and a verified TSV if you send a table. A
decline for scope is not a return.
