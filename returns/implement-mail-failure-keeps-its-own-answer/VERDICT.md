# implement-mail-failure-keeps-its-own-answer - what the desk can and cannot say

**This is not a verdict of (a), (b), (c) or (d), and the reason is the card itself.** Written 2027-01-02.

**What the row carries.** `status=blocked`, `acceptance=accepted-pending-landing`, `verdict_source` the single word
"record", and no blocker named anywhere in the row. The card is a **middots** change card, not a gor or gorav card,
so main's instruction was to say that rather than classify it.

**What is missing, exactly.** A blocked row without a named blocker cannot be classified: (c) is "a blocker nobody
named" and this row does not name one, and (a)/(b)/(d) all require knowing what the card is waiting on. The record it
points at with the word "record" is not identified by path, so the desk cannot read the thing the row says it rests
on.

**What the desk did not do.** It did not classify the card, did not accept or reject it, and did not invent a blocker
to fill the gap.

## 2027-01-02 09:15 - the search, and what the row now says

Main's ruling (09:14): a blocked row with no blocker named is a card that never closes, so either the blocker is
written down or `status=blocked` comes off. The desk searched first, and found **no return anywhere it can read**:
no directory under `returns/`, no return in the desk's peer message record for 2026-12-20..24 (the only message that
names the card is the 2026-12-21T14:13:28 dispatch itself), and no file under `docs/feed/answers`. The packet is
complete and `docs/feed/ARMS-PRESENT.tsv` reads green for it.

So the row now reads `status=cut` with the acceptance and `accepted_at` withdrawn, and its `verdict_source` carries
that search in one sentence. The card is cut and out with the lab, and it is open until a return exists. If a return
does exist somewhere the desk cannot see - `goreda/instinct` is not readable from this box - then the row is wrong in
the other direction and that store is where the correction has to come from.
