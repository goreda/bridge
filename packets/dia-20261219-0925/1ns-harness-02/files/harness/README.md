# Synthetic SRT/WebVTT conformance harness

The second corpus, in the shape of `1ns-harness-01`: a fixture corpus, an expected-value
manifest in which every row carries the format-specification sentence its value comes from, and a
checker that re-derives each expected value from that sentence and asserts the manifest agrees.

**What it is.** A specification corpus over the two text subtitle formats: SRT and WebVTT. What
this corpus adds over the first one is the parts that are easy to get wrong - the two different
separators (SRT's comma, WebVTT's full stop), the optional hours group, cue identifiers and cue
settings (neither of which is cue text), multi-line cue text, and two inputs that look like a
timestamp but are not.

**What it is not.** A test of any product. No expected value was recorded from any parser's
behaviour. A corpus taken from a parser can only prove that the parser agrees with itself; a corpus
derived from the specification can disagree with a parser, which is the only thing that makes it a
test.

## Run it

    sh run.sh

Expected: `ALL_CHECKS_PASS n=19`.

## Point it at a candidate

    python3 check.py --candidate answers.json

`answers.json` is one value per manifest row id: `{"m01": 1.5, "m05": null, "m03": "Hello there\nsecond line", ...}`.
Every row must be answered, and `null` is the correct answer for a row whose expected value is a
refusal. With a candidate the run measures 31 checks instead of 19: the 19 above plus one
comparison per manifest row.

## Files

- `fixtures/mixed.srt` - two cues: a two-line text cue and a single-line cue with a later start.
- `fixtures/refusals.srt` - two near-miss timestamps: a full stop instead of the comma, and a
  one-digit hour.
- `fixtures/mixed.vtt` - a cue with an identifier line and cue settings, and a cue with neither.
- `manifest.tsv` - `id`, `fixture`, `rule`, `input`, `expected`, `spec`. `input` is either the
  literal text the rule is applied to, or `block N` for a rule that reads a whole cue block.
- `check.py` - the specification rules and the runner. Standard library only.

## The count rule

The runner prints `ALL_CHECKS_PASS n=N` only when the number of checks it measured equals the
number the corpus names (rows + fixtures x 2 + 1 for the count check itself, plus one comparison
per row when a candidate is given). A runner that measures fewer checks than the manifest names
cannot pass: a green over a subset is a green over nothing.
