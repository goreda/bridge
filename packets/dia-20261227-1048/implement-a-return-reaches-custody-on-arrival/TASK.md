# implement-a-return-reaches-custody-on-arrival - a return that arrives is not a return in custody

Cut 2026-12-27 10:48 +03. A desk card: the return path is the bridge's own procedure, the card is worked on the bridge, and it
has no lab queue because it has no lab.

## The observable defect

`docs/bridge/RETURN-PATH.md` describes one place a return lands - `returns/` in this repository - and stops there.
`goreda/returns-custody` was created 2026-12-24 and its README carries the rule the desk does not: a return is pushed
on arrival, so that it does not depend on an agent's workspace that dies with the agent. Nothing in this repository's
rules, procedure or tools pushes a return into that repository: measured 2026-12-27, `grep` over `docs/bridge/DESK-RULES.md`,
`docs/bridge/RETURN-PATH.md` and `docs/SEATS.md` finds no step that writes to it.

## Measured before the card was cut (2026-12-27, bridge `f8eeccefd`)

- `goreda/returns-custody` holds 256 returns: one pre-custody batch of 256, plus four dated record files from 23-24
  December. Its newest content is 2026-12-24.
- the bridge tree holds 496 return directories. 240 of them exist only in the public tree.
- arrivals in the last 7 days: 313 dispatch rows, of which 2 have a return directory - `livecaption-namesake` and
  `violation-classification`, both 1ns, both dispatched 2026-12-20 - and neither is in custody.

## The question this card asks, and only this

Why did those two returns not reach custody. Three answers, and the fix is different for each:

- (a) no push step exists: the mechanism is missing, and the rule has never run.
- (b) a push step exists but the custody path is wrong: the 240 are outside for the same reason.
- (c) those two arrived by another route - a lab writing directly, or something outside the card flow - and the rule's
  sentence "every return enters custody" does not describe what happens.
- (d) a step exists and runs, in someone's hands, and was never written down. It looks like (a) from the record and it
  is not (a): (a)'s fix is to write the step, (d)'s fix is to document a step that already works. A card that asks
  three questions files (d) under one of them and hides the one that is true.

The card does not assume the answer. It is cut because the weekly check measured the rule down, and the next step is
the cause, not the backfill: the 240 are not to be backfilled until the cause is named.

## Acceptance

- the cause is named as (a), (b) or (c) with the evidence that settles it;
- if (a): a step in the desk's own procedure that pushes a return to custody on arrival, and one return shown going
  through it;
- if (b): the wrong path named, corrected, and the 240 shown to be outside for that reason;
- if (c): the rule's sentence corrected to describe what actually happens, in the custody README and in the desk's
  return path, so the two do not disagree.

## Revision

r2, 2026-12-27 10:53 +03: the card gained the fourth answer, (d), after the desk said out loud that "a step could
exist in someone's hands and never have been written down, which is (a) with a different fix". A question with three
answers files the fourth under one of them; the target tree is told about the fourth on the dispatch row so it does
not read the old question.

## NOT_RUN

- No lab: bridge tooling.
