# The card format: private material, public record

2026-12-23. The bridge is public and the repositories are not, so a card that needs to describe private behaviour does not put
that description in a public file at all.

**The card is private.** The full card - the SPEC, the assignment, the paths, the lines, the pins, the behaviour and the
acceptance - is produced as private material and travels through the private channel to the lab.

**The bridge carries the record and the machinery.** For a card in this format the public tree carries one DISPATCH row - the
card, the lab, the date and the state - and the packet's tooling, because a lab that cannot check itself is a lab we have to
check.

Public, because it is machinery and names nothing private: `ref-0003`, `files/check.py`, `files/mutate.py`, the fixtures,
`files/arms.tsv`, `files/claim-fields.txt`, `files/dependencies.txt`, `files/receipt.txt`, `files/SECRET-SCAN.txt`,
`LANDING.txt`, `ref-0004`. The card name comes from the packet directory, so `ref-0003` names its own card without a description file.

Private, because it describes a private repository: the SPEC, the README, the pins, the base fingerprint, and the capture's
site field. Those travel through the private channel with the card.

**Why the abstraction failed.** Three rounds of rewriting one card's SPEC still named the private repository and branch, quoted
a private source comment, identified a predecessor module change and described how the private ledger handles stages. That is
not carelessness: a description written by the person who knows the code will describe the code. Wording cannot fix that, so the
format does.

**What this costs.** The public record becomes thinner. A reader of the bridge sees that a card went to a lab and what state it
is in, and does not see what it asked for. That is the correct trade: the record is ours, the repository is the owner's.

**Where the private material lives.** With the desk, and it travels with the bundle that declares it - never in the tree, and
never to a lab except through the private channel. A gate that resolves a private-assignment declaration checks that the file
exists in the desk's private directory and names the same card; a bundle that declares one carries the file.

**The row declares its target.** A card in this format has no public card text, so rule 187 is answered by the DISPATCH row:
`Landing target: private assignment <file>`. The check resolves it by existence and identity - the file is in the desk's
private directory and it names the same card - so the row passes because the target is real, not because the check was told
to look away.

## A line number carries the moment it was read

A card that cites a line number carries `files/measured-at.txt`: one line, `YYYY-MM-DD HH:MM +HHMM`, the moment its
lines were read. The number is a measurement at a moment and the moment passes: on 2026-12-28 a card reached a seat
carrying lines read on 2026-12-20, and the file had moved - the defect was real and already fixed at a line the card did
not know about. Nobody was wrong when it was cut; the packet simply did not say that its coordinate had an age. A reader
re-anchors before cutting, and the file is the thing that tells them to.

`tools/check-card-measured-at.py` holds it for cards cut on or after 2026-12-28, in prepush, with a five-case proof. It
fires only on a card that cites a line - a card whose words carry no coordinate owes no stamp - and it leaves older
packets alone and counts them.

## Exit codes a gate may return

A gate's status is a word, and the word is fixed (main, 2026-12-25 10:20):

| code | meaning |
| --- | --- |
| 0 | judged clean |
| 1 | judged red |
| 2 | could not judge - the run could not read its input |
| 3 | NOT_RUN - a required input is absent, and the run names it |

3 is not "unknown" and it is not a quiet pass. It is the same `NOT_RUN` the rig's own mark carries, so a reader of a
gate's status sees one word for one state. A gate that invents a fifth code has changed the vocabulary the reader relies
on, and the reader will read the new code as the nearest old one. A card whose source travels privately returns 3 with
`PRIVATE_PAYLOAD_REQUIRED` and the file it needs, because the payload is a required input that is absent from the public
bridge: the card could not judge, and it says which input it is missing rather than passing on files it cannot read.

## The landing assertion (2026-12-25)

**A return carries what the lab measured, not an assertion the landing step can be held to.** That is why the census of
"cards in the product but not recorded as landed" could not be answered: for 50 of 115 rows the packet never says what
would count as landed, and 23 name no machine-readable target at all. The harness built to read them got a quarter of
the known rows wrong for that reason alone. None of that is the labs' fault - nothing we sent them asked the question.

So the packet answers it when it is cut, in `LANDING.txt`, one line:

    assert symbol <name>     a product symbol the landing must make exist in the tree
    assert test <command>    a test the landing must make pass
    assert file <path>       a file the landing must create or change
    none - <reason>          the card genuinely cannot name one; the reason is required

`none` with no reason is refused, because an absence has to be a decision and not an omission. `tools/check-packet-landing.py`
refuses a packet cut from this date without one, and counts the packets that predate the rule by name in
`tools/landing-baseline.txt` rather than passing over them in silence. With the field present, the landing cell is a
join and the census stops being a measurement.

**The baseline is a debt, not an amnesty.** A baselined packet is a packet whose landing nobody can check yet. It leaves
the file by gaining an assertion or a reasoned `none` - not by the file being pruned for tidiness, and not by a new
packet being added to it. The file carries its own count and the gate fails when the list grows past it, because a
baseline that can grow is a gate that has taken the defect inside itself: the number `baselined=` may only fall.
