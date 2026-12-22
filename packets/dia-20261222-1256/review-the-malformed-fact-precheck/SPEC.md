# review-the-malformed-fact-precheck

Kind: review. Read-only. No implementation, no patch, no LEDGER row. The tree this card is about is not named in this packet and no product bytes travel with it.

Base: private unreproducible (the tree this review is about is not named here; the reviewer reads its own tree and this packet, and nothing is applied)

The commit this card was cut against is named in the private addendum that travels with it. The tree was **not compiled** when
this card was cut; the build came back after the cut and the result is recorded here as measured, not claimed: the slice's own
admission test target ran to exit 0 and printed `ALL_CHECKS_PASS n=21`; the two playback modules build; one module is not built
off the Mac by design; and the package manifest parses with 188 targets and one products block. The exact command, the module
names and the full record travel in the private addendum.

**What is being reviewed.** One admission decision has just been given a pre-check: a malformed fact - a name that is empty or
carries nothing but spaces, or a stream count below zero - is now refused by its own rule name before an admission rule reads
it. Before the pre-check, a malformed fact answered with a container, codec or shape rule's name, and a negative audio or
subtitle count was admitted outright. The review asks whether the pre-check is placed and shaped so that claim is true, and
whether the witness that lands with it can hold it.

## The four questions

1. **Order.** Does the malformed pre-check run before the admission rules, so that a malformed fact cannot answer with a
   container, codec or shape rule's name? A finding names the place the pre-check sits and the first admission rule after it.
2. **Shapes and names.** Are the four name shapes - the container name, the video codec name and the audio codec name, each
   empty and each whitespace-only - and the four count shapes - the video, audio, other and subtitle counts, each below zero -
   refused by their own rule name, while an absent codec keeps its own rule and is not called malformed? Four name shapes and
   four count shapes is the whole set: the witness's negative control - an absent video codec must not be malformed - is a
   ninth check and not a fifth name shape, and a reviewer who counts five names has misread it. A finding names the shape that
   is not covered, if one is not.
3. **The reason text.** Is the reason the rule name plus the field it is about, so a reader can tell a malformed container from a
   malformed count without parsing prose? A finding names the reason shape it read.
4. **The witness.** Does the witness that lands with the pre-check pin both directions - each malformed shape refused by its own
   rule name, the admitted rows still admitted including a two-audio row whose selected codec is admitted, and the negative
   control that an absent video codec is not malformed? The witness the slice lands carries twenty-one checks: eight for the
   malformed shapes, one negative control, and twelve for the answers that must not move. A finding names the witness check it
   is about, or says which direction the witness does not pin.

The reviewer reads that witness in its own tree and says what it pins; the desk's own reading of it is a count and a shape, and
a disagreement about what a check proves is a finding.

## What is out of scope

The admission sets themselves, the multi-audio decision that a two-audio row is admitted, the source-class axis whose refusal no
input reaches, and whether the admit decision should carry a subtitle count. None of those is this card's question, and a
verdict that spends its sentences on them has not answered the four.

## What the review must answer, and how

A verdict is four blocks, one per question, in `files/verdict-template.txt`'s shape: `answer=` is `holds`, `does-not-hold` or
`unclear`; `names=` points at the line, the rule or the witness check the answer is about; `note=` is the reviewer's sentence.
`files/check.py` measures a returned verdict and refuses one that answers three questions of four, answers with a word outside
the three, names nothing, or carries a field twice. The checker measures shape, not substance: the desk reads the notes, and a
verdict whose notes carry the shape fixture's placeholder words is not a verdict and comes back.

## What the packet carries

`files/verdict-template.txt` is the shape to fill in, `files/check.py` measures a returned verdict, `files/fixtures/` carries the
shape fixture and the arms, and `files/arms.tsv` says which rule each arm breaks. `bash run.sh` measures the shape fixture green,
the template red on its three content rules, and each arm red on its own check alone. Run `bash run.sh <verdict>` to measure a
verdict of your own.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape fixture green, the unfilled template red on its three content rules, and each arm red on its own check alone, and prints a receipt with zero failures; the reviewer returns a verdict with a written answer to each of the four questions, each naming the line, the rule or the witness check it is about, and this packet carries no patch and asks for none.
