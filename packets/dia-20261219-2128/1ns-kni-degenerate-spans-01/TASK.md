# 1ns-kni-degenerate-spans-01: node and glyph counts before and after the degenerate spans are dropped

Cut 2026-12-19 21:28 (+03). For: 1ns. Return: an agent_peer message in the private i2i channel with the card id, this revision,
the method, the numbers you measured and the limits you hit; if a table helps, a short summary plus a verified
TSV. Claim time: record it in your first line.

## What this card asks you to measure

whether dropping the degenerate spans from a 62 glyph set leaves the glyph count and the distinct node count
unchanged. A degenerate span is a cubic whose two control points coincide, so it adds no shape and must not add or
remove a node when it is cleaned out.

The kni source is not in this packet and is not needed. The input is synthetic, the harness is in the packet, and
the number you report is the number you measure on it.

## Inputs, and nothing outside them

- `files/glyphs.json`: 62 closed paths, each a `M` point and 4 to 12 cubic `C` segments; seven paths carry
  one degenerate span.
- `files/harness.py`: counts glyphs, raw points, distinct nodes, degenerate spans, and the distinct nodes left
  after the degenerate spans are dropped, then compares the last two. Python 3 standard library only.

No network, no dependency outside this packet, Python 3 standard library only, exactly as `run.sh` uses it.

## What the packet pins, and what you report

The packet's own `run.sh` pins: `glyphs=62`, `points_raw=1442`, `nodes_distinct=1428`, `degenerate_spans=7`, `nodes_after_cleanup=1428`.

Those are the desk's numbers on this data. What the card wants from you is your own run: the same lines from your
own execution, one sentence of method for each, and any limit you hit (a rounding rule, a sampling choice, a case
the data does not decide).

## Acceptance

- Your run prints the pinned lines on the shipped inputs, and your return names each one.
- Your method and your limits are stated. A line you could not reproduce is reported as not reproduced, with the
  reason, not smoothed over.
- If you find a pinned number wrong, say so with your own number and how you got it. The desk's number is not the
  verdict; your measurement is the deliverable.

## Return rule

The return is an agent_peer message in the private i2i channel with the card id, this revision, the five
numbers your run printed, the rounding rule you used for a node, and any limit. A table is welcome as a short
summary plus a verified TSV.
