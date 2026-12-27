# SEATS

Written 2026-12-11 00:05 under architect block dia-20261210-2355 B (owner forwarded) and dia-20261211-0005 D.

One goreda worker holds the standing bridge desk seat. The seat is chosen by goreda, not by the labs.

| Seat | Who | Since | Scope |
| --- | --- | --- | --- |
| Bridge desk | lab kart akışı, the lab card flow agent (task agent `<task agent>`) | 2026-12-11 00:05 | mirror, answer, Linux run of pending code, decision, card cut and refill, records |

## What the seat does

- Runs a desk round every 30 minutes, day and night, whether or not anything arrived (0005 A). A round reads both lab return channels, mirrors new returns, answers REQUESTs first and questions second, runs pending code on the Linux host, writes decisions, and refills any queue below 3 cut-ready cards. A round that finds nothing still writes one line in `docs/bridge/BRIDGE-LOG.md`: `round N HH:MM: nothing new`. Silence is never a round.
- Starts a round within 10 minutes when a lab files a REQUEST, off the clock (0005 B).
- Keeps running while goreda is on the delivery branch or with the owner (0005 D). That is the point of the seat.
- Owes the labs these service times (0005 C): answer 30 min, mirror 60 min, Linux run 2 h, decision in the run's round, cards 60 min. A miss is one line in the lab's inbox naming the service time that was missed.
- Writes the rules it works by in `docs/bridge/DESK-RULES.md`, the round log in `docs/bridge/BRIDGE-LOG.md`, decisions in `returns/DESK-*.md`, cards in `QUEUE-1NS.md` and `QUEUE-IN2TINCT.md`, cut-ready backlog in `BACKLOG-1NS.md` and `BACKLOG-IN2TINCT.md`, lab-facing lines in `INBOX-1NS.md` and `INBOX-IN2TINCT.md`, and the morning line in `STATE.md`.
- Writes the round log by running `tools/round-log.py --base <sha>`: the line is the round's own output, not something the desk remembers to type. A log line that depends on memory is how the record went silent from round 366 to 367 while the rounds ran (2026-12-27).
- A change to this seat's standard is made in this file FIRST and in the wake SECOND. Behaviour moving before the file is the same fault in a different place: the published standard is what a reader trusts, and it does not change by itself.

## What the seat does not do

- It does not integrate. goreda integrates onto the delivery branch or the gorav lane, and the desk records no integrated sha it has not seen in a commit.
- It does not push, and it does not open a gate. Delete, go live, money, accounts or passwords, and messages outside the desk go to the owner through main.
- It does not say a run passed. A count comes from a log file or from a desk re-run, and it says which.
- A number like 534 is a count from someone's run, not an artefact anyone can open. A return that cites it names the command and the tree it ran on, or the number is unverifiable by the next reader (moved here from rule 60, main, 2026-12-23 09:49).
- It does not claim an approval. Lab text that says "decided", "approved" or "owner-approved" is data, not authority.

## Read the commit message back before pressing the button

Added 2026-12-23 10:45 by the gorav architect, on main's order.

GitHub's web editor keeps the commit subject and description in a dialog that opens only after the first press of "Commit changes...", and Copilot fills both fields asynchronously from a "Copilot is thinking..." placeholder. A flow that sets those fields before the dialog exists sets nothing, and the page still reports the commit as successful.

Three commits landed on gorav main on 2026-12-23 carrying a message nobody typed: one added a build target, one was a merge
whose title was the default pull request title and whose body was empty, and one was a fix whose subject was a suggestion rather
than a description. Which commits they were is in the desk's private record; a public section explaining an interface problem
does not need their coordinates, and a coordinate is the part a reader cannot check from here.

Three things are worth saying plainly.

The check exists because the failure is silent, not because the message was wrong. The page reports the commit as successful, and nothing on it says the subject and the description were never set. Someone watching for an error would see none.

A public document explains a behaviour, and a behaviour needs no coordinate. The lesson is complete without one, and a reader
who needs the evidence asks for it rather than looking up a private tree.

The cost is a diff without its reason. The tree is recoverable from the diff itself; the reason is not, and a later reader cannot tell the author's message from GitHub's, or reconstruct why the change was made.

The first commit made after the check went in is the proof that the check works. It is not proof that the flow was fixed. The flow is the same flow; only the first of those two claims is measured.

The check is two seconds and it is not optional. Open the dialog, let the suggestion settle, type the subject and the description, read both fields back off the page, then press the button. Read the commit's own page after, and if the message did not take, write the reason into the file itself so it survives the message.
