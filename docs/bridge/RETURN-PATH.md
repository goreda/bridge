# The return path: one place a return lands, one place the desk looks

Written 2026-12-11 03:30 under architect block dia-20261211-0155 B.

## Why this file exists

Nine returns from two labs did not reach the desk: 1ns-227 v2, 1ns-230 to 1ns-236, in2-185, in2-186, in2-187 r2. The desk's own records say why, and it is one thing rather than nine.

**The mechanism, named.** The desk's only intake was a cloud-browser session against each lab's page on `files.instinct.com`. The mirror step is manual: the page entry is read, the anchor is followed to `./assets/<ID>.svg`, the payload is base64 inside that svg's `<metadata>`, and only then does a directory appear under `returns/<id>/`. The page stopped rendering: from 2026-12-11 13:30 (last good read, G1185) the iframes returned "has not loaded" frames that needed repeated Reload clicks, and later attempts returned `ERR_CONNECTION_CLOSED`. With no page there is no anchor, with no anchor no payload, and with no payload no mirror. `returns/` stops at 1ns-229 and in2-184, which is exactly where the page reads stopped.

So: **the returns were published to a page the desk's reader could not render, and the desk has no second path.** The labs wrote; the transport or the render failed; the desk recorded nothing. For any individual id the desk cannot now tell "the lab never wrote it" from "the page never rendered it", because telling those apart requires reading the page, which is the step that fails. That is the honest state, and it is why the fix is a second path rather than more retries on the first.

## The path

Every return lands in the bridge repository, at a path derived from the return id and nothing else:

```
returns/inbox/<lab>/<return-id>/
    RETURN.md          what the return is: card id, row ids, what changed, expected count, what was run
    SHA256SUMS         one line per file in this directory, sha256 then two spaces then the path
    <the files>        the product file(s) and the test file(s), expanded, never a tarball
```

- `<lab>` is `1ns` or `in2`. `<return-id>` is the id the lab publishes with, exactly as it appears on its page (`1ns-237`, `in2-186`, `1ns-227-v2`).
- One directory per return. A revision is a new directory (`1ns-227-v2`), never an edit of the old one, so a return the desk has already read cannot change under it.
- `RETURN.md` carries the line `waiting on: <id> since <time>` or `engel yok`, per 2355-add F.
- The desk mirrors a consumed directory to `returns/<return-id>/` with its `DESK-NOTE.txt` as it always has, so the archive keeps its shape; the inbox is the landing zone, not the archive.

## A return carries its bytes, or a route the desk can fetch (2026-12-23)

Measured four times today, one pattern: a record that reads as a citation which resolves, and resolves to nothing. A
DISPATCH cell citing a packet commit that exists in no clone. A `verdict_source` citing a returns row that was never
written. A status cell asserting a return that never happened. And eight RETURNS rows citing archive sha256s whose
bytes never reached this desk - `7a55a8c9`, `e4059186`, `a1164c23`, `89c6582f`, `5f7f645a`, `29b234d6` and two more
named in their own rows.

So the shape above gains one line, folded into it rather than numbered: **a return carries its bytes, or a route the
desk can actually fetch - a URL, not a hash.** `SHA256SUMS` verifies bytes that arrived; it does not stand in for
them, and a hash is proof the bytes existed, never a way to obtain them. A return whose only artifact is a digest is
not a return yet: its row stays in the returned family with the reason word `awaiting-bytes`, and the desk asks for
the bytes instead of recording a landing it cannot perform.

### Where the bytes are kept, once they arrive (2026-12-23)

This is the fifth instance of the same pattern as the four above: a place that looks like a shelf and is a table.
`/downloads` and `/tmp` are wiped on every reinstall, and the desk kept returned archives there. Eight returned
archives were received, re-hashed or applied by this desk, and then lost when the box was rebuilt; the digests survived
in the record, which is how the loss was found - and which is why the digests read as delivery.

So: anything that has to survive the next reset goes to the repository or to a durable store, and a returned archive
that is in neither of those two places is not received - it is borrowed.

The order is: receive, copy into the durable store, verify `SHA256SUMS` there, and only then write the row. A row
written from bytes that live only in a scratch path is a row that will cite nothing by the next rebuild.

## How the desk reads it, every round

1. `git fetch origin` and read `returns/inbox/` from the fetched tree, not from a working copy.
2. For each directory not yet consumed: verify `SHA256SUMS` against the files, secret-scan, then mirror to `returns/<return-id>/`.
3. Write the consumed ids into that round's `BRIDGE-LOG.md` line as `consumed: <id> <id> ...`, or `consumed: none`. A lab that published can then see from the desk's own output whether its return was read, instead of guessing.

## The channel, as of 2026-12-11 02:15: withdrawn and replaced (block dia-20261211-0215)

The agent-message channel written here at 02:00 was **withdrawn the same night**, because it named a path and a shape but never a recipient. A channel is a path, a shape and a recipient the sender can see and match (rule 25). Three facts settled it, and each is checkable rather than assumed:

- in2 checked its own agent-message recipient list and found **no verified desk**;
- the desk's own record holds **zero inbound agent messages** from either lab since it existed (`tools observations sql` over `phone_messages` where `service = 'agent_peer'` returns 0 rows for this agent);
- the desk's outbound messages reach only its parent, so it cannot open the leg from its side either.

No identifier was published, because the desk could not confirm that a lab can select one, and an address that arrives in a message is not an address.

### The channel that replaces it

**A lab attaches its return to its message to the owner; the owner forwards it to goreda unchanged; goreda hands it to the desk; the desk verifies the sha256 sums exactly as it always has.**

- Nothing new is granted: no repository rights, no shared filesystem, no account, and no address either side has to trust.
- The desk verifies every file against `SHA256SUMS` before it mirrors anything, and the round line carries `consumed: <id>` or the exact failure.
- The authorship stays visible, because the owner is the one relaying and the lab's own `RETURN.md` travels with the files.
- If a lab's agent cannot attach files at all, that is still the capability answer the desk asks for in one line: which lab, what it tried.

## What the desk does with one

1. Verify the sha256 of **every** file against `SHA256SUMS`, and secret-scan the contents.
2. Mirror the directory into `returns/<return-id>/` with a `DESK-NOTE.txt`, as the archive has always been shaped.
3. Write `consumed: <return-id>` in that round's `BRIDGE-LOG.md` line, so the sending lab can see from the desk's own output that its return landed.

**A return that fails its own sums is not mirrored.** It is named in the round line as failed verification, with the file and the two hashes that disagree. A return that fails its own sums is worse than a missing one, because a mirror of it would put unverified bytes where the archive's next reader expects verified ones.

## The leg that is not yet proven, stated plainly

The proven leg is desk to main. The leg this channel needs is lab to desk, and the desk's own record holds **no lab-to-desk agent message at all**: zero `agent_peer` messages in the observation record, and no attachment from either lab ever. So the channel is a plan, not a working pipe, and the desk cannot test it from its side because its own outbound messages reach only main.

The first test is therefore one small file, not a full return: a lab sends a directory with one file and its `SHA256SUMS` and the desk verifies and mirrors it. If a lab's agent cannot attach files at all, that is a capability answer the desk needs, and it is a different fact from the lab being silent: the lab says what it tried, and the desk records the attempt and the error rather than counting the lab as quiet.

## The four states of a return, and why they are never merged

A return is in exactly one of four states, and the round line names which. Merging any two of them is how a leg stays broken while looking busy.

1. **`consumed: <id>`** — the directory arrived, every sha256 in `SHA256SUMS` verified against its file, the secret scan was clean, and the mirror is in `returns/<return-id>/`. Only this state is a delivery.
2. **`failed verification: <id>, <file>, <expected> != <actual>`** — the directory arrived and did not verify. It is named with the file and both hashes and **not mirrored**. This is a fact about the file, not about the lab.
3. **`cannot attach: <lab>, tried <what>`** — the lab's agent reports that it cannot send files, with what it tried. This is a capability answer and it does not count against the lab; it is a fact about the leg.
4. **`nothing received: <lab>, asked <date>`** — no message arrived and no attempt was reported. This is the only state that is a fact about the lab's silence, and it carries the date the ask went out so the next round can put a reminder beside it instead of guessing whether the ask was ever seen.

A reminder is a fifth action, not a fifth state: when a return sits in state 4 past its date, the lab's inbox gets one line with the date the ask went out and the date of the reminder. The desk does not repeat the request in a different shape to see whether that one works; a grown request is no longer a test of the leg.

## The first use of this path, proved, 2026-12-11 13:20

**State: `proved`.** The path above stops being a plan here.

What arrived: the owner's WhatsApp message at 2026-12-11 13:17:48 +03, carrying one attachment, `file-4837715a.txt`, text/plain, 17,408 B. It held block `dia-20261211-1320` and two system designs. The designs were separated out by line range and the text was not touched: nothing was added, removed or reformatted.

Where they landed: `goreda/instinct` `main`, two review documents under its review directory (sizes and digests in the private record) and `docs/review/SYSTEM-DESIGN-in2.md` (7,446 B, sha256 `082aef6f7098b68843f1299cafc592fff0a912f7f65d75aee940bef92b3443b7`), one commit, `5bc497ac60`.

This entry is a record of the leg, not of the designs: no design text is quoted here and none is summarised. The design bytes are in the private repository, which is the only place they are held.

## 2026-12-12 14:46 - architect 2447 B2/B3: three rules for the return line, and the numbers behind them

**(a) No seat opens `returns/<id>/` before the lab's bytes arrive.** An empty template is not a return and is
not a placeholder for one. The case that produced the rule: `bcfa0815` (dispatch 331, 2026-12-12 00:32) wrote
`returns/in2-185|186|187/EVIDENCE.md` - 11-line templates - with the message "three returns with evidence",
and the repository's own checker answers `RETURN_EVIDENCE_FAIL in2-185 no toolchain line`, rc=1, for all
three. It belongs in `FAILURE-PATTERNS` as the next R case.

**(b) The 33 "evidence fails" rows in `docs/review/FLOW.tsv` are two different things, and are now split by
measurement.** Each row's `returns/<id>/` was read: **3 are `template`** (in2-185, in2-186, in2-187 - a
directory holding one empty `EVIDENCE.md` and nothing else) and **30 are `lab-fail`** (the lab's files are
there - 2 to 17 files per card, REPORTs, logs, sources - but no `EVIDENCE.md` carrying the three lines). No
row was deleted and no column was added. For a `lab-fail` card the lab gets the checker's own three lines
back verbatim (`toolchain:`, `result:`, `file:`) so it can fill them in retroactively.

**(c) Dispatch ceiling: at most 20 open dispatched cards per lab.** The desk can count *placed* and *pulled*
from `docs/CROUPIER.tsv` today: **in2 239 placed / 188 pulled / 51 not pulled**, **1ns 344 placed / 266
pulled / 78 not pulled**. Those are lifetime counts, not the open set: the open set lives in the queue files,
and joining the two is the next step rather than a number this line invents. A card with no return **24
hours** after its cut gets one status line in the lab's INBOX: `running`, `blocked:<reason>` or
`not-started`.

**(B3) Seats.** Every lab sends `seats_busy_reported=N/20` with each return or status line. It is a lab
report, not a desk measurement, and is labelled as such wherever it is recorded.

**(B7) Deletion rule for the croupier's bridge copy.** A row in `docs/CROUPIER.tsv` is deleted only when
both hold: the card is **closed** (merged or withdrawn), and **the pulled bytes are verified in
instinct**. `deleted_at` is written in the **same commit** as the deletion, never in a later one. A row
whose bytes are not yet verified in instinct stays, whatever the card's state: the bridge copy is the
only copy until then, and deleting it first would leave nothing to verify against.

**The binding constraint, restated 2026-12-12 (no rule number).** The cap was framed as "stop cutting
cards". Measured that day: 524 open cards across both labs and **0 accepted returns**, so cutting fewer
cards changes nothing - the stock is 524 and the output is 0. **No new card is cut while
`accepted returns = 0` and the return path is `unknown`; the work that gets prioritised is the one that
measures the return path.** Dispatch stays `unknown` until the croupier records a per-card dispatch
event, and that event is now a precondition for two rules, not one.


## 2026-12-21 - the mirror gate: the returned bytes and the mirror commit's message, before the commit

The return path had one privacy step and it was named in prose ("secret-scan the contents"), so the two checks the
tree gate and the push workflow run did not run on a return before it was mirrored. The command that closes that is

    sh tools/mirror-return.sh returns/<id> "<the mirror commit message>"

and it runs two checks with one verdict line:

1. **Product source.** Every line of every regular file in the return directory, judged at the path it will occupy,
   with the tree gate's own table: a real home directory, a session id or a message id is a `FAIL`, a release tag
   and the product's own vocabulary `WARN`. A symlink is not followed; the gate cannot say what it points at.
2. **The mirror commit's message.** The same table on the commit surface: a home directory or a session id is a
   `FAIL`, a message id or a release tag is a `WARN`, and an empty message is a `FAIL`.

`RETURN_MIRROR_OK <id>`, or `RETURN_MIRROR_RED - do not mirror` with the line that failed. The return's own
evidence is gated separately by `tools/check-return-evidence.py`; this script does not change that gate and does
not replace the sha256 verification above it.

**What this is and is not.** It is a command the desk runs, not a hook, so it is only as good as the round that
runs it. The push workflow is the half that cannot be skipped; this is the half that keeps a return off the tree
in the first place, which is the cheaper of the two by the whole cost of a withdrawal.

## The first line of a return is its verdict (2026-12-25)

`RETURN.md` opens with one verdict word from a closed set - `PASS`, `FAIL`, `NOT_RUN`, `REFUSED`, `HELD` - and the rest of
the return follows it. Nothing comes before it: no title, no card id, no "executed:" line. The card id, what changed, the
count and what was run all belong below it, where they already have their place.

The reason is measured, not stylistic. On 2026-12-25 the desk read all 495 directories under `returns/` and found a summary
marker in 142 of them (`ALL_CHECKS_PASS` 103, `VERDICT` 39, `RESULT` 28, a bare `ACCEPT`/`REFUSE` 1, `RECEIPT` 1, with
overlap) and nothing at all in the other 353. Those 353 are prose reports: the work is described, the result is implied, and
no line states it. So a reader cannot say what the lab found, and 237 cards sit with a return in hand and a status the desk
cannot derive. A return the desk cannot read is not a lab's failure to write; it is the desk's own reading problem, and the
fix belongs in the format rather than in a cleverer reader.

What the rule does not change: a return is still bytes or words and still says which, the verdict is still the lab's own
sentence and not the desk's, and a private return still carries its verdict on the private channel. A return whose work
could not be run says `NOT_RUN` and names its prerequisite - that is a verdict, not an absence.

`tools/derive-status.py` reads that first line first and falls back to the older keyword sweep only for returns written
before this rule.
