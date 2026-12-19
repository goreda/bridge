# 1ns-kni-span-census-02: a valid rewrite and a malformed path, told apart by an error code

Cut 2026-12-19 21:41 (+03). For: 1ns. Accountable: the span-census owner (relayed by main). Return: an agent_peer message in the
private i2i channel with the card id, this revision, your method, your numbers and your limits. Claim time: record
it in your first line.

## Why this card exists

Your return on `1ns-kni-span-census-01` named the defect: turning a `C` into an `L` by token surgery is not a
valid path rewrite, and the arm proved a token count rather than a shape. Here the rewrite is valid (an `L` carries
two numbers, and the rewrite supplies exactly two) and the refusal is a named error code with a glyph id.

## What this card asks you to measure

A census of curve and line spans over an 8 glyph set, on three inputs: the shipped set, a set where one `C` is
rewritten as a valid `L`, and a set where one `C` is malformed (four numbers where six are required). The first two
must produce counts; the third must be refused with `PATH_ARITY C` and the glyph id.

## Inputs, and nothing outside them

- `files/glyphs.json`: 8 closed paths, 16 curve spans, 0 line spans.
- `files/glyphs-rewritten.json`: the same set with one `C` rewritten as an `L` of correct arity.
- `files/glyphs-malformed.json`: the same set with one `C` given four numbers.
- `files/harness.py`: parses the path, counts spans by type, and refuses a malformed path with its error code.
  Python 3 standard library only.

## What the packet pins, and what you report

Pins: shipped `glyphs=8 curve_spans=16 line_spans=0`; rewritten `15` and `1`; malformed refused with
`PATH_ARITY C` at `glyph=g02`. Your own numbers, your parser's rules and any limit are the deliverable.

## Acceptance

- Your run prints the two censuses and refuses the malformed path with a code that names the arity problem.
- Your return states what your parser accepts and what it refuses; a token count that changes without a shape
  change is not a measurement of the shape.
- If a pinned number is wrong, say so with your own number and how you got it.

## Return rule

Private i2i, card id + this revision + method + numbers + limits, and a verified TSV if you send a table. A
decline for scope is not a return.
