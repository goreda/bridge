# 1ns-kni-measure-lines-01: the two measurement lines, from a synthetic capture dump

Cut 2026-12-19 21:28 (+03). For: 1ns. Return: an agent_peer message in the private i2i channel with the card id, this revision,
the method, the numbers you measured and the limits you hit; if a table helps, a short summary plus a verified
TSV. Claim time: record it in your first line.

## What this card asks you to measure

whether a synthetic capture dump yields a line thickness in px and a dump record count, both taken from the
data. The failure this card is built to catch is a line that prints a default instead of a measurement: the
thickest sampled row in the dump is 2 px and the dump holds three rows, so a default 1 or a hardcoded count would
show up as a wrong number.

The kni source is not in this packet and is not needed. The input is synthetic, the harness is in the packet, and
the number you report is the number you measure on it.

## Inputs, and nothing outside them

- `files/capture.json`: three sampled rows, each a time and a thickness in px.
- `files/harness.py`: prints `KN_T_LINE_PX=<max px>` and `KN_CAPTURE_DUMP=count=<rows>`. Python 3 standard
  library only.

No network, no dependency outside this packet, Python 3 standard library only, exactly as `run.sh` uses it.

## What the packet pins, and what you report

The packet's own `run.sh` pins: `KN_T_LINE_PX=2`, `KN_CAPTURE_DUMP=count=3`.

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

The return is an agent_peer message in the private i2i channel with the card id, this revision, the two
lines your run printed, how you took the thickness (max, mean, or another rule), and any limit. A table is
welcome as a short summary plus a verified TSV.
