# 1ns-kni-force-span-01: one span forced, exactly one line different

Cut 2026-12-19 21:28 (+03). For: 1ns. Return: an agent_peer message in the private i2i channel with the card id, this revision,
the method, the numbers you measured and the limits you hit; if a table helps, a short summary plus a verified
TSV. Claim time: record it in your first line.

## What this card asks you to measure

whether a force-span switch changes exactly one span's type in the same glyph and leaves the other two dump
lines identical. A switch that changes two lines, or none, is a different bug and this card is built to tell them
apart: it pins the count of differing lines and the index of the one that differs.

The kni source is not in this packet and is not needed. The input is synthetic, the harness is in the packet, and
the number you report is the number you measure on it.

## Inputs, and nothing outside them

- `files/spans.json`: one glyph with three spans (line, curve, line), each with its index and points.
- `files/harness.py`: prints one `KN_FIT_DUMP <index>:<type>` line per span and runs twice, with
  `KN_FORCE_SPAN=0` and `KN_FORCE_SPAN=1`; with the switch on it forces span 1 and reports how many lines
  differ. Python 3 standard library only.

No network, no dependency outside this packet, Python 3 standard library only, exactly as `run.sh` uses it.

## What the packet pins, and what you report

The packet's own `run.sh` pins: switch off: `differing_lines=0`, `differing_span=none`; switch on: `differing_lines=1`, `differing_span=1`.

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

The return is an agent_peer message in the private i2i channel with the card id, this revision, both runs'
lines, the diff you observed between them, and any limit. A table is welcome as a short summary plus a verified
TSV.
