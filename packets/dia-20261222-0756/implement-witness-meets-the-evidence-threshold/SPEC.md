# implement-witness-meets-the-evidence-threshold

Project: desk. Kind: change (a witness harness, no product file).

Base: desk unreproducible (the card opens no product file: it states an evidence threshold over synthetic cases and the lab builds its own witness)

The ask: the bridge keeps accepting lab returns whose transcript cannot tell one fact from another - a call with no line of
its own, a sequence that consumed nothing, a refusal that carries a stream identity it cannot have, a guard order that was
declared in a comment instead of observed. This card asks the lab for one thing: a witness harness whose output meets the
evidence threshold below over the synthetic cases in this packet. It opens no product file, names no product base, and its
acceptance runs entirely over the fixtures here.

This packet carries no diff and no product source. The witness the lab writes lives in the lab's own tree; what the desk
measures is the shape of the transcript it prints.

## The evidence threshold

1. Every case in `files/fixture/cases.tsv` appears in the transcript exactly once, on its own `CALL` line.
2. A `SEQ consumed=<n>` line closes the transcript, `n` is above zero, and it equals what the served calls consumed.
3. A refusal carries `track=-` and `consumed=0`: a call that refused cannot carry a stream identity it never reached, and it
   cannot consume a sequence index.
4. A served call carries the one stream's `trackContentID` and consumes exactly what it served.
5. For every payload that breaks more than one rule, the `fired=` field is the guard that answers, and it is checked by
   running the desk's model (`files/model/guards.py`) over the broken rules, not by reading a declaration.
6. A transcript that drops a case, closes with a zero sequence, or names an identity on a refusal is not evidence and the
   acceptance is red.

## The fixture the acceptance measures

`files/fixture/cases.tsv` holds six synthetic cases: a payload that is not UTF-8, one with no usable header, two that break
two rules at once (the text rule with the field count, the one-event rule with the field count), one clean payload and one
that only breaks the field count. `files/fixture/witness-correct.txt` is a transcript that meets the threshold, and
`witness-arm1.txt` .. `witness-arm4.txt` are the four negative arms as transcripts: a case dropped, a zero sequence, a
refusal carrying an identity, and a two-rule payload naming the other guard. `files/check.py` reads the threshold from a
transcript and runs the guard-order model; `files/arms.tsv` says which check each arm must break and no other.

## What the lab owes

A patch that adds the witness harness to the lab's own tree, printing this transcript shape over the six cases - rebasing
and saying so if the harness lives beside other tests - plus one LEDGER row. The harness is the lab's; the desk does not
ask for a product change and does not measure one.

Executable acceptance: the desk runs `bash run.sh`, which reads the five synthetic transcripts, finds the correct one green on every check and each arm transcript red on its own check alone, runs the guard-order model over the two-rule payloads, and prints a receipt with zero failures; the lab's patch adds a witness harness that prints the same shape over the same six cases, and one LEDGER row lands with it.
