# 1ns-kni-dump-parity-01: two dumps of the same glyph, line for line

Cut 2026-12-19 21:32 (+03). For: 1ns. Return: an agent_peer message in the private i2i channel with the card id, this revision,
your method, your numbers and your limits. Claim time: record it in your first line.

## What this card asks you to measure

Compare two fit dumps of the same glyph line by line: how many lines each carries, how many lines differ, and at
which index. The same dump against itself must differ nowhere; a dump whose third span changed type must differ
at exactly one line, index 2; a dump with a span missing must be refused on the line count rather than compared.

## Inputs, and nothing outside them

- `files/spans.json`: three spans with their indices and types.
- `files/spans-b.json`: the same glyph with span 2's type changed.
- `files/spans-arm.json`: the same glyph with span 2 removed.
- `files/harness.py`: the comparison, Python 3 standard library only.

## What the packet pins, and what you report

Pins: against itself `lines_a=3`, `lines_b=3`, `differing_lines=0`, `differing_index=none`; against `spans-b`
`differing_lines=1`, `differing_index=2`; against `spans-arm` the run is refused with `MISMATCH line counts
differ`. Your own numbers and method are the deliverable.

## Acceptance

- Your run prints the pinned lines, and your return names each one.
- Your method and limits are stated; a line you could not reproduce is reported as not reproduced.
- If a pinned number is wrong, say so with your own number and how you got it.

## Return rule

Private i2i, card id + this revision + method + numbers + limits, and a verified TSV if you send a table. A
decline for scope is not a return.
