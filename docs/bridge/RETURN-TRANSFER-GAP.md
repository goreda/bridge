# Returns whose attachment bytes do not reach this side

2026-12-23, 0735 (`implement-a-feed-refusal-names-which-refusal`): the return was filed at 07:57, fifteen minutes
after the first peer message that reported it, at 07:41:53. The messages this desk receives carry no attachment
bytes - `media_urls` is empty on every one of them - so the bytes a return describes are never on this side.

That is a fact about our own routing, and it is recorded as one. It is not a statement about what a sender
attached. This seat cannot see a sender's outbox, so it cannot tell a file that was never attached from one that
did not transfer, and it does not try to tell them apart.

What follows is a rule rather than a finding: a return is not "received" for this desk until the bytes it names
are readable here. Until then the row says the return is reported, says the files are held elsewhere, and names
who holds them - never where. For 0735 the desk measured the landed copy in the product tree instead, and said so
in the row.

No path, ref or file inside a private repository belongs in this document. When one was written here it was
removed the same night, and the rule that follows is that a private location is named by its holder and never by
its address.
