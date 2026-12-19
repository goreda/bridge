# 1ns-kni-identity-chain-01: the identity-chain receipt block, on a synthetic glyph and its sidecar

Cut 2026-12-19 21:28 (+03). For: 1ns. Return: an agent_peer message in the private i2i channel with the card id, this revision,
the method, the numbers you measured and the limits you hit; if a table helps, a short summary plus a verified
TSV. Claim time: record it in your first line.

## What this card asks you to measure

whether an identity-chain receipt says `identity_chain I2 PASS` and `identity_chain I5 PASS` for a glyph
that has its sidecar, and says `identity_chain NOT_RUN sidecar-absent` when the sidecar is gone. The receipt is
the whole subject: two lines that a run either prints or does not.

The kni source is not in this packet and is not needed. The input is synthetic, the harness is in the packet, and
the number you report is the number you measure on it.

## Inputs, and nothing outside them

- `files/glyphs.json`: 62 synthetic closed paths.
- `files/pair.json`: one glyph id (`g01`) and its sidecar record, which carries the glyph count and a fixed
  hash string.
- `files/harness.py`: the runner, Python 3 standard library only. `python3 files/harness.py <glyphs.json>
  <pair.json>` prints the receipt lines and exits 0 only when both say PASS.

No network, no dependency outside this packet, Python 3 standard library only, exactly as `run.sh` uses it.

## What the packet pins, and what you report

The packet's own `run.sh` pins: `identity_chain I2 PASS`, `identity_chain I5 PASS` with the sidecar, and
`identity_chain NOT_RUN sidecar-absent` when the sidecar path does not exist.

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

The return is an agent_peer message in the private i2i channel with the card id, this revision, the three
lines your run printed, one sentence per method, and any limit. A table is welcome as a short summary plus a
verified TSV.
