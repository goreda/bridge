# review-the-token-ledger-transition-table

Kind: review. Read-only. No implementation, no patch, no LEDGER row. The tree this card is about is not named in this packet and no product bytes travel with it.

Base: private unreproducible (the tree this review is about is not named here; the reviewer reads its own tree and this packet, and nothing is applied)

**What is being reviewed.** One behaviour in a token ledger. A reservation moves through three states - reserved, committed,
released - and each call the caller makes is answered and leaves the reservation in some state. The statement below is the
table the ledger must follow. The review asks whether the statement and the checker are good enough to hand to an implementer.

## The transition table

| call | start state | answer | state afterwards |
| --- | --- | --- | --- |
| commit | reserved | committed | committed |
| commit | committed | duplicateToken | committed |
| commit | released | releasedToken | released |
| release | reserved | released | released |
| release | committed | released | released |
| release | released | duplicateToken | released |

A refusal never changes the state: the three refusals leave the reservation exactly where it was. The three answers are three
different facts - a second commit, a commit after a release, and a second release - and a reader must be able to tell which one
a call produces from the table alone, without reading the checker.

A row of the capture belongs to a reservation by its `res` field. The first row of a reservation declares its start state
(`start=yes`) and no other row of that reservation may; every later row starts from the state the row before it left.

## What the review must answer

1. Does the table settle every call and every start state, and does it say what the state is afterwards - including that a refusal leaves it unchanged?
2. Can a reader tell the three answers apart from this SPEC alone?
3. Does the checker force the table's coverage? The checker asks for a row of its own for each call and start state, and a capture that drops one of them, or all three refusals, goes red.
4. Does the checker hold the reservation's continuity - one start claim per reservation, each later row starting where the row before it left - and the state afterwards?
5. What does the SPEC leave open? Name the cases the table does not settle, the words two readers could take two ways, and the rules whose evidence a capture could carry without the behaviour being true.

The review reports findings; it does not implement. A finding names the sentence, the table row or the rule it is about and says
what a reader could conclude from it. "No finding" is a finding and has to say what was checked.

## What the packet carries

`files/check.py` is the checker the desk measures with, `files/fixtures/correct.txt` is the capture it is green on, and
`files/fixtures/arm1.txt` to `arm5.txt` are the arms; `files/arms.tsv` says which rule each arm breaks. `bash run.sh` runs the
checker over the correct capture and each arm, and prints a receipt. Run `bash run.sh <capture>` to measure a capture of your own.

Executable acceptance: the desk runs `bash run.sh`, which finds the correct capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the reviewer reads this SPEC and the checker and reports, in writing, an answer to each of the five questions with the sentence, table row or rule each finding is about.
