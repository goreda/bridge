# 1ns-kni-fitdump-order-01: a dump follows span order, and says so when it does not

Cut 2026-12-19 21:51 (+03). For: 1ns. Accountable: the dump-format owner (relayed by main). Return: an agent_peer message in the
private i2i channel with the card id, this revision, your method, your numbers and your limits. Claim time: record
it in your first line.

## What this card asks you to measure

Whether a fit dump's lines follow span order, and whether a dump that does not says which rule it broke. Three
inputs: the shipped dump (indices 0, 1, 2 in order), the same dump with its lines shuffled (2, 0, 1), and the same
dump with the middle line removed (0, 2). The first must read clean; the second must be refused as out of order;
the third must name the missing index.

## Inputs, and nothing outside them

- `files/spans.json`: three spans, indices 0, 1, 2.
- `files/spans-shuffled.json`: the same three lines in the order 2, 0, 1.
- `files/spans-gap.json`: the same glyph with index 1 removed.
- `files/harness.py`: reads the indices in file order and refuses by name. Python 3 standard library only.

## What the packet pins, and what you report

Pins: shipped `lines=3 order=0,1,2`; shuffled refused with `DUMP_ORDER`; gap refused with
`DUMP_GAP missing index 1`. Your own numbers, your own refusal rules and any limit are the deliverable.

## Acceptance

- Your run prints the clean case and refuses the other two, each with a rule name rather than a count.
- Your return states what your reader accepts and what it refuses; a dump that is merely shorter is not the same
  finding as a dump that is out of order.
- If a pinned number is wrong, say so with your own number and how you got it.

## Return rule

Private i2i, card id + this revision + method + numbers + limits, and a verified TSV if you send a table. A
decline for scope is not a return.
