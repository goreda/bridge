# implement-counts-mode-names-its-unmapped-families

Project: gor. Kind: measure.
Base: gor 0c4100db1

One claim: in `--counts` mode the gate can place every violation it can emit on a `(path, rule)` key, and the families
it cannot place are either unreachable in that mode or the mode's own refusal. The mode turns gate 12 off
(`gate.sh:177`, `g12 = is_gor and files_list is None and not counts_mode`), so the nine `gate12:` families it emits in
whole-tree mode never reach the counter. `rule_of` (`gate.sh:468`) maps the header, placement, F1, F2, S2 and S4
families; `count_key` (`gate.sh:486`) adds the gorav manifest and vendor-drift families and maps the zero-valid-header
state to its own key (`gate.sh:488`) instead of refusing it. What remains unmapped is exactly two families, both of them
"I could not evaluate this": `unevaluated file (read error: ...)` and `unevaluated path (walk error): ...`. An unmapped
finding is printed as `COUNTS INCOMPLETE` and the mode exits 1 (`gate.sh:531`, `gate.sh:529`).

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `rule_of`, `count_key`, `COUNTS INCOMPLETE`, `g12` - and `files/check.py` reads each of them out of `files/gate.sh`.

**Deliverable.** One patch, `implement-counts-mode-names-its-unmapped-families.patch`, carrying the coverage model and its arms over the gate at `0c4100db1`, the acceptance tests named above, and exactly one LEDGER row.

**What this image is.** A measurement, not a change: the packet carries the gate as the tree ships it and models `rule_of` and `count_key` over the literal families the text uses. The gate is not modified, the product is NOT_RUN, and the model is pinned to the source by asserting the strings the source itself uses rather than by running it.

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `rule_of`, `count_key`, `COUNTS INCOMPLETE`, `g12` - and `files/check.py` reads each of them out of `files/gate.sh`.

**Deliverable.** One patch, `implement-counts-mode-names-its-unmapped-families.patch`, carrying the coverage model and its arms over the gate at `0c4100db1`, the acceptance tests named above, and exactly one LEDGER row.

**What this image is.** A measurement, not a change: the packet carries the gate as the tree ships it and models `rule_of` and `count_key` over the literal families the text uses. The gate is not modified, the product is NOT_RUN, and the model is pinned to the source by asserting the strings the source itself uses rather than by running it.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to the gate at `0c4100db1`, the acceptance tests named above, and one LEDGER row.
