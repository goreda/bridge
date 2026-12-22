# report-audit-todays-sourceless-cards

Project: gorav / gor (audit only; no product code is read, changed or asked for). Kind: report.

Base: gorav 3d3be705

The ask: today's four sourceless cards went out on the strength of the desk's own checks. This card asks a lab to audit the
cards themselves - their SPEC, `files/arms.tsv`, `files/check.py` and the fixtures they name - so that a card which would
embarrass us is caught before it reaches a lab seat. Nothing here touches product source, and the audit is the lab's own: the
desk's packet supplies the card list and an executable statement of the four questions, not the answers.

Pre-check, as each cut carries one: the four cards in `files/cards.tsv` carry no product source in their packets (the desk
re-cut them at 07:12, 07:28 and 07:44 for exactly that reason), and no card in the bridge states these four questions.

## What the audit must answer, per card

(a) every arm turns its own check red, and only its own check;
(b) the check's assertion is the same claim the SPEC makes;
(c) there is no empty or tautological check - nothing that passes whatever the card says;
(d) the card runs on its own, from its own packet, with nothing else present.

The answer is one line per card - `PASS` or `FAIL` plus the reason - and one verdict line: can this card go to a lab as it
stands, or not.

## What the desk's packet carries

`files/cards.tsv` names the four cards, their packets and their products. `files/check.py` is the desk's own executable
reading of the four questions over four synthetic mini-cards - `bad-arm`, `claim-mismatch`, `tautology` and `honest` - one
per failure mode plus an honest control, so the questions are testable without any product source. `run.sh` runs that audit
and checks each mini-card is caught on the question it is built to break.

## What the lab owes

An independent audit of the four cards named in `files/cards.tsv`, written by the lab, in the shape the SPEC states: one
`PASS`/`FAIL` line per card with its reason, and the go/no-go verdict per card. The lab says which parts of each card it
could not run and why, and it does not reuse the desk's `files/check.py` as its method - that file states the questions, not
the answer.

## What it must not do

The audit reads no product source, asks for no patch, and changes no card. A card the audit cannot judge is `FAIL` with the
reason "not judgeable from the packet", never a pass by default.

Executable acceptance: the desk runs `bash run.sh` here and its output stands alone - each of the three synthetic mini-cards is caught on its own question, the honest control passes, and the card list names four cards; the lab's own audit returns one PASS/FAIL line per card with a reason and a go/no-go verdict for each of the four, as a report only, read-only, no patch.
