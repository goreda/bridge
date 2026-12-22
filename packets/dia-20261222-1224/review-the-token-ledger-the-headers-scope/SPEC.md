# review-the-token-ledger-the-headers-scope

Kind: review. Read-only. No implementation, no patch, no LEDGER row. The tree this card is about is not named in this packet and no product bytes travel with it.

Base: private unreproducible (the tree this review is about is not named here; the reviewer reads its own tree and this packet, and nothing is applied)

**What is being reviewed.** One behaviour in a token ledger. A reservation moves through three states - reserved, committed,
released - and each call the caller makes is answered and leaves the reservation in some state. The statement below is the
table the ledger must follow, and the capture carries the chain each reservation went through. The review asks whether the
statement and the checker are good enough to hand to an implementer.

## The transition table

| call | start state | answer | state afterwards |
| --- | --- | --- | --- |
| commit | reserved | committed | committed |
| commit | committed | duplicateToken | committed |
| commit | released | releasedToken | released |
| release | reserved | released | released |
| release | committed | released | released |
| release | released | duplicateToken | released |

A refusal never changes the state: the three refusals leave the reservation where it was. The three answers are three different
facts - a second commit, a commit after a release, and a second release - and a reader must be able to tell which one a call
produces from the table alone.

## The chain

A row belongs to a reservation by its `res` field, and a reservation is a chain of rows in file order. The first row of a
reservation carries `start=yes` and no other row of that reservation may; a later row starts from the state the row before it
left, so a row can only claim a state the chain has actually reached. The start mark is `yes` or `no` and nothing else.

A refusal is a fact about a state the chain reached, not a state a row declared: the call it refuses must have been made on a
reservation that is already in that state, so the refusing row continues a chain and does not start one. Which route brought the
reservation there is the table's business - reserved, then release, then a commit is a route the table allows, and a refusal on
it is a refusal of a call that really happened. A refusal row that the chain does not carry is a row about nothing.

A row carries each field once. A field name that occurs twice in one row makes the row malformed, whatever the two values
are and whichever of them comes first: an ambiguous row is not resolved by taking the value the reader meets last. The checker
reads a row in one place and refuses a repeated field there, so the rule covers each field the row carries - the reservation,
the start mark, the row number, the start state, the operation, the answer and the state afterwards - rather than one of them.

The one-occurrence rule covers the CALL lines. The EVIDENCE header is metadata, not a call row: the rule does not read it.

File order is the only order. A row may carry `idx`, and when it does the value is a number and the numbers rise inside a
reservation; an empty or non-numeric mark is a malformed row and the checker says so. The checker reads the chain from the
file order and uses the numbers only to hold that they agree with it.

## What is out of scope, and why

A reservation id the capture never introduces, a call the table does not list, and a state the table does not name are out of
scope: the ledger states no behaviour for them, and this review does not ask for one. A capture of independent starts - one row
per reservation, every row `start=yes` - proves only that each row's answer matches the table for its own pair; it proves
nothing about a chain, and this packet does not use one.

## What the review must answer

1. Does the table settle every call and every start state, and does it say what the state is afterwards - including that a refusal leaves it unchanged?
2. Can a reader tell the three answers apart from this SPEC alone?
3. Does the checker force the table's coverage? A capture that drops one pair, or all three refusals, goes red.
4. Does the checker hold the chain - one start claim per reservation, each later row starting where the row before it left, each refusal carried by the call it refuses - the start mark's value, each field carried once per row, and the row numbers agreeing with the file order?
5. What does the SPEC leave open? Name the cases the table does not settle, the words two readers could take two ways, and the rules whose evidence a capture could carry without the behaviour being true.

The review reports findings; it does not implement. A finding names the sentence, the table row or the rule it is about and says
what a reader could conclude from it. "No finding" is a finding and has to say what was checked.

## What the packet carries

`files/check.py` is the checker the desk measures with, `files/fixtures/correct.txt` is the capture it is green on, and
`files/fixtures/arm1.txt` to `arm13.txt` are the arms; `files/arms.tsv` says which rule each arm breaks. `arm12` and `arm13`
carry one field twice in a row - the start mark in one, the operation in the other - with the copy that agrees with the correct
capture placed second, so a checker that keeps the last value reads the row as correct and only the occurrence rule can catch it.
`files/fixtures/control.txt` is a positive control: the same six pairs, with the commit-after-release row reached by the route
reserved, then release, then commit. That control has to be green, and the wrapper measures it beside the correct capture. `bash run.sh` runs the
checker over the correct capture and each arm, measures the scope sentence on a copy of this packet with the sentence taken out
(that run has to be red on the scope rule and nothing else), and prints a receipt. Run `bash run.sh <capture>` to measure a capture of your own.

Executable acceptance: the desk runs `bash run.sh`, which finds the correct capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the reviewer reads this SPEC and the checker and reports, in writing, an answer to each of the five questions with the sentence, table row or rule each finding is about.
