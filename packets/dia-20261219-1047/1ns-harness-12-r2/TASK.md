# 1ns-harness-12-r2 - de-duplication identity, with both of your defects fixed

Synthetic only: no product source, nothing outside this packet. This supersedes `1ns-harness-12`.

**The identity this packet intends: the parsed `(start, end, body)` triple.** Not the cue's number,
not the decoded block text. Stated once, then tested against the alternatives.

Two defects from your report, both fixed:

1. **The comparison reads decoded block text, and the packet no longer says raw.** r1 reserialised the
   parsed fields and called that raw. `decoded_dedupe` keys on the cue block's decoded text - newlines
   normalised, whitespace as it arrived, not the original file bytes: on the spacing timeline it
   reports `dropped=0` while the parsed identity reports `dropped=1`, and on two blocks whose decoded
   text is identical it reports `dropped=1`. The word raw is gone because the comparison was never on
   file bytes, and a packet that promises a stricter comparison than it makes is the same failure as a
   row that lies about its own expectation.
2. **The row that lied is fixed, and a gate stops the next one.** The "no duplicates" row now uses a
   timeline with no duplicate and expects `dropped=0`. Every case carries a `claim` column
   (`drops-none`, `drops-one`, `identity`, `order`, `settings-collapse`, `settings-no-collapse`), and the runner checks that the claim agrees with
   the expected answer - so a row whose label says one thing and whose data does another fails before
   its verdict can lie.

**The design question, stated in both readings and not decided here.** Under the parsed triple, two
cues equal in start, end and body but differing in style, placement or cue settings collapse. Two
cases carry that: `styled-cues-collapse` shows the pair collapsing (`dropped_under_triple=1`) under
this identity, and `styled-cues-under-the-alternative` shows the same pair not collapsing
(`would_drop=0`) if settings were part of identity. **The packet does not choose between them.** If
those fields matter to the pipeline, they belong in the identity and the second case is the one that
is right; if they do not, the first is, and the collapse is deliberate. That is a product decision,
flagged rather than settled here.

    sh run.sh        # -> ALL_CHECKS_PASS n=23

Red arm, measured before the cut: key de-duplication on the cue's index - the run prints
`CHECKS_FAILED n=3`, because the cases that expect a drop stop seeing one.

Limits: identity and de-duplication over synthetic cues. It does not parse real subtitle files, does
not test a player or product behaviour, and makes no claim about how a real parser assigns identity.
