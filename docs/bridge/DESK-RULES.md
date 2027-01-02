# DESK-RULES moved to the private record, 2026-12-28

This guide instructs a reader to run or write a product file, so its filename is the instruction and it cannot be
served from a public surface without naming product files. It moved to the private record with the product source
(Block 2536: product source leaves the public bridge and travels over i2i, and the labs work from whole trees).

The file stays at this path so that the records that cite it still resolve. It carries no product file name and no
instruction: a reader who needs the guide needs the private record, not this page.

## Sweep rules: gates that cannot measure (2027-01-02)

Rules that came out of a measurement going wrong, each named with the night it was learned.
They bind the gates in `tools/` and every reader of a gate's line, including prepush.

## A gate with no population does not print `rows=0`

2027-01-02. `check-a-cut-has-an-owner.py` judges three words and prints one count per word, because
one number cannot carry three. On a night when the third word had no rows at all, its line read
`rows=0` - and prepush's zero-scope reader took that single field as the whole gate's scope. A gate
that had judged 27 rows was reported as passing over nothing.

The rule, in two halves:

1. A word or scope with no rows says so in words - `population=none NOTHING_TO_MEASURE` - and does
   not print a zero in a population field. A zero and an empty population are different facts, and
   only one of them is a measurement.
2. The gate prints its aggregate on its own line before its verdict (`UNOWNED_POPULATION rows=27
   cut=14 not-landed=13 cut_private=0`), and a gate whose total is zero exits 3 with a
   `NOTHING_TO_MEASURE` line instead of a green one.

Watch the token, not just the meaning: prepush classifies a run as not-measured when any line carries
`_(NOTHING|NO_CUT|NO_CUT_PENDING|NO_SPEC)`. A `NOTHING_TO_MEASURE` glued to an underscore turns a
gate that measured 27 rows into one that "could not measure". The word belongs in the line, not in a
token that the classifier reads as the whole verdict.

## No reader takes a whole gate's verdict from the last field of one line

2027-01-02, the same night. A gate may print several populations because it judges several
questions; a reader that reads one of them and calls it the scope is reading a number that was never
offered as a total. Read the aggregate the gate prints for that purpose, and when the gate prints
none, ask for one rather than inferring it.

The same shape has now been found seven times in one night under different names - a count with no
population, a population with no verdict word, a verdict word with no population. Each time the fix
was not a new gate but a line that says what it counted.