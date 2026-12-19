# in2-export-plan-encoder-01: what the plan asked for, and what the encoder actually opened

Owner: in2tinct. Return: `returns/in2-export-plan-encoder-01/` on `goreda/bridge`. Claim time: the lab records it
in its first line.

## What this card is

An export writes two lines that look alike and say different things: the planner's line says which codec the run
was planned with, and the encoder's line says which encoder was actually created. A reader who takes either one for
the other reports a codec the run never opened. This card asks for a reader that keeps them apart and refuses the
case where the setting and the opened encoder disagree.

## The corpus

`files/corpus/base.log` holds three real lines from the rig's own diag fixture, with the values masked: the plan
line, the encoder line and the receipt line that lists the encoders the build carries. Their shapes are the rig's
(`rig/tests/fixtures/sample/gor_diag.log`), and the values here are masked copies, not a new recording.

`files/corpus/mismatch.log` is the same three lines with one change: the plan says `codec=hevc_videotoolbox` while
the encoder line still says `codec=x265`. That one is constructed by the desk, and it is labelled as constructed in
this card so no reader takes it for a recording.

## What to build

A reader, in the language you prefer, that emits for each log:

- `plan_codec`, read from the plan line only;
- `opened_codec`, read from the encoder line only;
- `receipt_encoders`, read from the receipt line;
- a verdict: **RED** when the plan's codec and the opened codec differ, or when the opened codec is not in the
  receipt's encoder list; **GREEN** otherwise.

Two readings, two fields, never one merged value. A reader that reports the plan as if it were what opened has
answered the wrong question, and the validator refuses that shape by name.

## The validator

`files/validate.py` compares your submission, as a set, with `files/expected/verdicts.tsv`:

    {"logs": [{"log","plan_codec","opened_codec","receipt_encoders","verdict"}]}

`sh run.sh` proves the validator: it accepts the expected set, then refuses a flipped verdict, a dropped log and a
reading that merges the plan and the opened encoder into one value, each for its own named reason. It does not read
the corpus; that is the card.

## Accept

- The two expected rows come back exactly: `base.log` GREEN with both codecs `x265`, `mismatch.log` RED with plan
  `hevc_videotoolbox` and opened `x265`.
- The two codecs are read from their own lines, and the reading survives the masked path: no value you emit carries
  a path or a session id.
- A mismatch is RED and says which field disagreed.

## Done means

Executed on this packet's bytes: your reader's output for both logs, the validator's verdict on it, and the two
rows it compared. Label every claim EXECUTED or NOT_RUN. If a field cannot be read from its line, say which field
and which line rather than filling it from the other one.

## Out of scope

No product source, no product edits, no network. The corpus, the expected set and the validator are the whole
input. Nothing here measures what the encoder does with a frame.
