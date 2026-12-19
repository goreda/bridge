# 1ns-kni-raw-ring-scale-01: the same ring loaded at two scales, measured in px

Cut 2026-12-19 21:28 (+03). For: 1ns. Return: an agent_peer message in the private i2i channel with the card id, this revision,
the method, the numbers you measured and the limits you hit; if a table helps, a short summary plus a verified
TSV. Claim time: record it in your first line.

## What this card asks you to measure

whether the same ring reads the same bulge in px when it is loaded at radius 100 and at radius 200. The ring
is the same shape at both scales, so a measurement in px that is scale aware must halve the larger reading and
find the smaller one. A reading that does not halve is the asymmetry this card is built to show.

The kni source is not in this packet and is not needed. The input is synthetic, the harness is in the packet, and
the number you report is the number you measure on it.

## Inputs, and nothing outside them

- `files/ring.json`: the same closed ring sampled at 720 angles, at radius 100 with a 3 px bulge and at radius
  200 with a 6 px bulge, each point a rounded x/y pair.
- `files/harness.py`: measures the maximum radial excess over each ring's own radius, halves the larger reading,
  and compares. Python 3 standard library only.

No network, no dependency outside this packet, Python 3 standard library only, exactly as `run.sh` uses it.

## What the packet pins, and what you report

The packet's own `run.sh` pins: `bulge_a_px=3.000`, `bulge_b_px=6.000`, `bulge_b_half_px=3.000`, `diff_px=0.000`.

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

The return is an agent_peer message in the private i2i channel with the card id, this revision, the four
numbers your run printed, how you measured the bulge (radial excess, a fit, or another rule), and any limit. A
table is welcome as a short summary plus a verified TSV.
