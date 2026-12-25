# implement-a-bare-component-word-is-not-a-product-path - rule 4 refuses the English word for the test tree

Cut 2026-12-25 15:00 +03. A desk card: `tools/check-bridge-no-source.py` is bridge tooling, the card is worked on
the bridge, and it has no lab queue because it has no lab.

## The observable defect

Rule 4 (`PRODUCT_PATH_IN_RECORD`) refuses a record when a token matches a product component name. Its pattern,
`tools/check-bridge-no-source.py` line 60, begins `(?:^|/)`, which lets a component stand alone - so the bare English
word for the test tree is a finding when it opens a sentence. That is what happened: `rig/tests/test_decisions.py`
line 2 was refused for the first word of its docstring, next to two findings in the same record that were real
paths, so a true refusal and a false one arrived in the same line and the record had to be reworded to get past a
word.

The two prose inputs and the four path shapes are measured against the gate's own `record_paths()`; the numbers are
in the return, and the control table lives in `tools/tests/test_bridge_no_source.py` with the four shapes the rule
refuses. **This card does not spell those shapes in its own text**, on purpose: a record that copies the paths is a
record rule 4 refuses, and copying them here to prove a point about rule 4 would be the wrong reason to be exempt
from it.

## The change

A token that equals a component name with no path separator and no file extension is not a product path. It is the
English word, and rule 4 must not refuse it. A token with a separator on either side, or with a file extension, is a
path and stays refused:

- not refused: the component alone, standing as a word in a sentence, with no separator and no extension;
- still refused: the component followed by a separator and a file, the component preceded by a separator and
  another directory, a multi-part component such as the package path, and a single file whose name carries the
  component plus an extension.

The rule's intent is unchanged: a record may name a product path, and may not carry one. A bare component names no
path.

## The control, and where it lives

`tools/tests/test_bridge_no_source.py` carries a table of the shapes rule 4 refuses and the shapes it must stop
refusing. The run shows, in one output: the prose inputs clean after the change, and every path shape still
refused, **before and after**. A gate change nobody can see fail is the defect this day has been about, so the
return carries the red lines from the old pattern as well as the green from the new one.

One case is there for a specific reason: a component on the **right** of a separator. A fix that only looks at the
left edge passes the obvious cases and misses it, and that is the shape of the bug this card is about.

Rule 4 reads `.py` as a record, so the control file would be refused for containing exactly what it must contain.
`tools/check-bridge-no-source.py` gains one directory-prefixed class for it, with the reason beside it: a test whose
subject is a refusal must contain the thing refused. It is a prefix and not a row on purpose - a row can be cited by
the next card that wants one, and a prefix cannot.

## Acceptance

- the prose inputs are clean;
- every path shape in the control table is still refused, in both directions of the separator;
- the control file itself is not refused by rule 4, and no other file gains that exemption;
- the return carries the before and after output, not a summary of it.

## NOT_RUN

- No lab: bridge tooling.
- The two real findings in the record that raised this are being reworded by their own seats; this card does not
  touch those records.

## Return

A patch to `tools/check-bridge-no-source.py`, the new `tools/tests/test_bridge_no_source.py`, its before and after
output, and one row in `docs/bridge/BRIDGE-LOG.md` that records the over-reach, the word it caught, and the path
shapes that must stay refused.
