# Card: c1_rule is SKIP-PENDING-ANCHOR and has never measured anything

**Opened** 2026-12-14. **Owner of the card:** the seat that lands the rule as a function.

## What is true today

`Tests/ZoomChromeGeometry/run.py` prints

    c1_rule: c1_rule SKIP-PENDING-ANCHOR (func routeStateCountsAsRegression not in tree; the rule is
    not yet expressed as a function this runner can call)

on every receipt. The case is listed beside `a3_vectors` in the behaviour step, so a reader counting
the cases sees two and the log carries one result and one skip. A skip that prints on every run and
blocks nothing is a label where a measurement belongs: the rule it names - a state count that counts
as a regression - is not checked anywhere.

## What this commit does

Nothing to the rule. The skip is recorded here instead of being read as a passing case, and the
`PROVES` line no longer counts the behaviour step as covering it.

## What closes it

`routeStateCountsAsRegression` becomes a function in the tree, `c1_rule` calls it with the vectors the
rule implies, and the case fails when the function is absent instead of skipping. Until then this card
is the record that the rule is unmeasured, and no receipt may claim it.
