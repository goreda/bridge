# gate-counts-key-coverage

Project: gor. Kind: measure, the mode-disagreement behind `violation-classification`.

One claim: in `--counts` mode the gate can place every violation it can emit on a `(path, rule)` key, and the families
it cannot place are either unreachable in that mode or the mode's own refusal. The mode turns gate 12 off
(`gate.sh:177`, `g12 = is_gor and files_list is None and not counts_mode`), so the nine `gate12:` families it emits in
whole-tree mode never reach the counter. `rule_of` (`gate.sh:468`) maps the header, placement, F1, F2, S2 and S4
families; `count_key` (`gate.sh:486`) adds the gorav manifest and vendor-drift families and maps the zero-valid-header
state to its own key (`gate.sh:488`) instead of refusing it. What remains unmapped is exactly two families, both of them
"I could not evaluate this": `unevaluated file (read error: ...)` and `unevaluated path (walk error): ...`. An unmapped
finding is printed as `COUNTS INCOMPLETE` and the mode exits 1 (`gate.sh:531`, `gate.sh:529`).

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The count, and what it is a count of

The gate emits 40 distinct violation families. Nine are gate 12's and cannot occur in counts mode; 29 can, and every one
of them maps to a rule; the remaining two are the unevaluated ones, which refuse the mode rather than being counted. So
the 626 findings `violation-classification` measured are countable by construction, and the number that would make the
mode refuse is not a defect count but an evaluation failure.

## Why the unreachability is the load-bearing part

If gate 12 were on in counts mode, its nine families would all be unmapped and any tree with a gate 12 finding would
print `COUNTS INCOMPLETE` and exit 1 - the counts would stop being a count of anything. That is what the first red arm
does: it turns gate 12 on in counts mode and the check that pins `gate.sh:177` goes red. The second red arm removes the
`nothing checked` mapping at `gate.sh:488` and the check that pins it goes red.

## Scope, stated

The card reads the gate as text and models `rule_of` and `count_key` over the literal violation families it extracts. It
does not run the gate, does not produce a counts table, and does not claim the model is the interpreter: it pins the
model to the source by asserting the strings the source itself uses. A family built by string concatenation across
calls would not be extracted, and the card does not claim there is none.

## What the run proves

Seven checks, then three arms from a copy: gate 12 turned on in counts mode (must turn the `gate.sh:177` check red), the
`nothing checked` mapping removed (must turn that check red), and a comment-only control that must stay green.
