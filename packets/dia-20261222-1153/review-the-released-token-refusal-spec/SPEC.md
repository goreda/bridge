# review-the-released-token-refusal-spec

Kind: review. Read-only. No implementation, no patch, no LEDGER row. The tree this card is about is not named in this packet and no product bytes travel with it.

Base: private unreproducible (the tree this review is about is not named here; the reviewer reads its own tree and this packet, and nothing is applied)

**What is being reviewed.** One behaviour in a token ledger: a token moves through three states - reserved, committed, released - and the ledger answers a commit or a release with a value the caller reads. This packet states what the ledger must answer, and carries a capture the desk measures. The review asks whether the statement is good enough to hand to an implementer, not whether the ledger is good.

## What the review must answer

1. Does this SPEC distinguish the three states, so that a reader can tell which state a call starts from and which state it leaves behind?
2. Are the two refusals named apart? The duplicate answer for a second commit, the released-token answer for a commit after a release, and the duplicate answer for a second release are three separate facts in the SPEC; a reader must be able to tell which one a given call produces.
3. Does the checker catch that distinction? `files/check.py` carries one rule per fact and `files/arms.tsv` names the rule each arm breaks. The review runs the checker and its arms and says whether each arm is red on its own rule alone, and whether any rule can pass on a capture that does not carry the fact.
4. What does the SPEC leave open? Any case the rules do not settle, any word that two readers could take two ways, and any rule whose evidence a capture could carry without the behaviour being true.

The review reports findings; it does not implement. A finding names the sentence or the rule it is about and says what a reader could conclude from it. "No finding" is a finding and has to say what was checked.

## What the packet carries

`files/check.py` is the checker the desk measures with, `files/fixtures/correct.txt` is the capture it is green on, and `files/fixtures/arm1.txt` to `arm5.txt` are the arms; `files/arms.tsv` says which rule each arm breaks. `bash run.sh` runs the checker over the correct capture and each arm, and prints a receipt. Run `bash run.sh <capture>` to measure a capture of your own instead.

Executable acceptance: the desk runs `bash run.sh`, which finds the correct capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the reviewer reads this SPEC and the checker and reports, in writing, an answer to each of the four questions with the sentence or rule each finding is about.
