# Returns whose attachments did not arrive

2026-12-23, 0735 (`implement-a-feed-refusal-names-which-refusal`): the lab reports it sent three files at 07:41:53,
07:42:13 and 07:42:50. On this side all three messages carry an empty `media_urls` and no attachment reached
`/downloads`, so the desk has the lab's text and none of its bytes. The same happened to the 0419 return at 04:31:02
and to the 0557 and 0602 returns at 06:42 and 06:43: every one of those messages is text-only here.

This is recorded, not blamed: either the sender wrote paths without attaching them, or the attachments did not transfer.
The desk cannot tell which from this side, and it cannot verify a return it does not hold. The rule that follows: a return
is not "received" for the desk until its bytes are on this side; until then the row says the return is reported and names
the files as held elsewhere, which is what RETURNS-1NS.md does.

For 0735 the bytes exist elsewhere: goreda/gorav main 98c1a014 under `evidence/witness/0735/`. That repository is private
and this seat has no credentials for it (measured 2026-12-23 07:50: `git clone https://github.com/goreda/gorav` ->
`could not read Username for 'https://github.com'`), so the desk runs the witness when the two files are forwarded to it,
and names the ref and sha it ran against.
