# implement-a-check-your-mail-must-be-true

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196).

Integrator: the middots seat. Target tree: goreda/middots main.

**What is being changed.** A person is told to check their mail and no mail is sent. The page answers success and asks them to
look for a message that will never arrive, so the person waits for something that is not coming and has no way to tell. This
card makes the page say the mail did not go out, and gives the person a way forward that does not need it.

## The question this card answers

when a send does not happen, does the page stop telling the person to check their mail, and does it say the mail did not go
out?

## Requirement

When a person is told to check their mail, a mail must have been sent to them. A page that says a mail is coming when none is
coming is a false statement about the person's own situation, and it leaves them waiting for something that will never arrive.

## The observable defect

A person asked to register an address. The page answered success and told them to check their mail. No mail arrived. Thirteen
checks over three minutes found nothing, on the same address, while the mail path itself was healthy and a control message to
the same mailbox arrived within seconds. Nothing anywhere told the person that the mail did not go out, and the page still says
to check.

Why this is not an outage: mail sending was up and answering, and the same mailbox received other mail during the window. Why
this is not the person's mail provider: that mailbox accepted and showed the control message. Whether the send was refused,
lost on the way, or never attempted is not established, and the card does not need it established to be true.

## Acceptance, written one by one

1. Simulate a send that does not happen, by whatever means the harness can make deterministic, then walk the flow as the
   person. The run passes only if the page stops telling them to check their mail and states that the mail did not go out, and
   the person has a way forward that does not require a mail they will never get.
2. It fails if the page still says to check the mail, if it goes silent instead of saying the send failed, or if the only
   recovery is to try again blindly.

## What must not change

- A successful send still reads as success, in the same words, and the person still gets one clear instruction.
- The page never discloses whether an address has an account, before the person proves they control it, in any wording.
- No retry loop: one attempt, one statement to the person. The daily send limit is the person's protection as much as the
  operator's.

## Base

The base revision, the files it holds and their byte counts and hashes travel in the private assignment. They are not in this
packet and not in this repository.

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM additions=send-failure-stated disclosure=none site=register-answer` line, and one
`CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

The mail transport, the mail provider, the registry's server side and the page's other panels are not exercised: this card is
about what the page says when a send does not happen, and about the person having a way forward.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection string
or user datum is present. No product source is carried here (rule 196). The line and its result are in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the files named in the private assignment, in the lab's own clone: the page states that the mail did not go out, in
words of its own, and offers a way forward that does not depend on a mail arriving. Nothing else changes.

## Out of scope

Whether the change is the right one for the product, and behaviour beyond the question above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`. `bash run.sh` measures the shape capture green
and each arm red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab returns the patch with its own run and `ALL_CHECKS_PASS n=5`; the change carries one LEDGER row recording the behaviour.
