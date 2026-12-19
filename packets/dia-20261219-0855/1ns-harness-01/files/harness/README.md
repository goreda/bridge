# Synthetic subtitle conformance harness

A fixture corpus, an expected-value manifest, and a checker that re-derives every expected value
from the format specification the manifest row cites.

**What it is.** A specification corpus. Each manifest row is a claim: an input, the value the
specification says that input has, and the sentence the value comes from. The checker implements
each cited rule from the specification and asserts the manifest agrees with it.

**What it is not.** A test of any product. The expected values are not recorded from any parser's
behaviour. A corpus recorded from a parser can only prove that a parser agrees with itself; a
corpus derived from the specification can disagree with a parser, which is the only thing that
makes it a test. A green run here says the corpus is sound and complete over its own rows. It does
not validate a product, and it is not a rerun of any card.

## Run it

    sh run.sh

Expected: `ALL_CHECKS_PASS n=20`.

## Point it at a candidate

    python3 check.py --candidate answers.json

`answers.json` is one object per manifest row id:

    {"r01": 3723.45, "r03": 16777215, "r10": null, ...}

Every row must be answered. `null` is the correct answer for a row whose expected value is a
refusal. With a candidate the run measures 31 checks instead of 20: the 20 above plus one
comparison per manifest row.

## Files

- `fixtures/` - four synthetic fixtures: ASS with timestamps and colours, ASS with two colour
  refusals, SRT, WebVTT. Written for this packet; no real media, no captured data.
- `manifest.tsv` - `id`, `fixture`, `rule`, `input`, `expected`, `spec`. The `spec` column is the
  sentence the expected value comes from; it is part of the claim, not a comment.
- `check.py` - the rules and the runner. Standard library only; no dependency outside this
  directory.

## The count rule

The runner prints `ALL_CHECKS_PASS n=N` only when the number of checks it measured equals the
number the manifest names (rows + fixtures x 2 + 1 for the count check itself, plus one comparison
per row when a candidate is given). A runner that measures fewer checks than the corpus names
cannot pass: a green over a subset is a green over nothing.
