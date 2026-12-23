# The totals line a green suite must print

2026-12-23, card `implement-a-feed-refusal-names-which-refusal`: the suite run 51251845530 on gorav `5069fcd` is the
run that verifies the landing, and it is green. What it does not print is its own totals. The verdict gate says
green and the discovery count says 146; executed, passed and failed are not printed anywhere on main. The architect
read 146 test names and every per-suite line it could find and still could not produce a totals line, because the
log viewer is virtualised and the raw log endpoint 404s from its seat.

That is a defect in the tests job and not a caveat about this card. A suite that goes green without printing its own
totals cannot be audited after the fact: the only way to read the result is to trust the gate that produced it. The
count that is missing is the one that tells a reader whether the run executed what it discovered, and whether
anything failed quietly inside a suite whose per-test lines never rendered.

This is a card request, not a card. No packet was cut for it, it has no queue row and no DISPATCH row, and no lab
will return a verdict on it. The cut belongs to the desk that cuts cards.

What the card should ask for, in the shape the bridge already uses for a card demand:

- the tests job prints one totals line on every run, unconditionally, before the step's own exit status is decided;
- the line carries four counters, `discovered`, `executed`, `passed`, `failed`, each named, never a bare number;
- it prints on a red run as well as a green one, because the run that fails is the run whose totals are read;
- acceptance: a run whose log carries that line, with the four numbers agreeing with the per-suite lines in the same
  log. A green run whose log carries no such line is not acceptance for this card, which is the whole point of it.

Until the line exists, a green suite verdict is recorded with the gap inside it: verdict green, discovery count as
printed, and the executed/passed/failed split written as not printed rather than inferred. `docs/DISPATCH.tsv` row
`implement-a-feed-refusal-names-which-refusal` carries the first such `verified_at` cell.
