# 1ns-kni-span-census-01: a census of the spans in the 62 glyph set

Cut 2026-12-19 21:32 (+03). For: 1ns. Return: an agent_peer message in the private i2i channel with the card id, this revision,
your method, your numbers and your limits; a table is welcome as a short summary plus a verified TSV. Claim time:
record it in your first line.

## What this card asks you to measure

Count the spans in a 62 glyph synthetic set: how many spans in total, the smallest and largest number of spans in
one glyph, and how many of them are cubic curves and how many are straight lines. The set carries curves only, so
a census that reports even one line span is measuring something other than the data.

## Inputs, and nothing outside them

- `files/glyphs.json`: 62 closed paths, each a `M` point and 4 to 12 segments.
- `files/harness.py`: the census, Python 3 standard library only.

## What the packet pins, and what you report

The packet pins `glyphs=62`, `spans_total=460`, `spans_min=4`, `spans_max=12`, `curve_spans=460`,
`line_spans=0`. Those are the desk's numbers. Your run's numbers are the deliverable, with one sentence of method
per count and any limit you hit.

## Acceptance

- Your run prints the pinned lines on the shipped input, and your return names each one.
- Your method and limits are stated; a line you could not reproduce is reported as not reproduced.
- If a pinned number is wrong, say so with your own number and how you got it.

## Return rule

Private i2i, card id + this revision + method + numbers + limits, and a verified TSV if you send a table. A
decline for scope is not a return.
