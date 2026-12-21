# implement-counts-mode-names-its-unmapped-families

Project: gor. Kind: measure.
Base: gor 0c4100db1

What `--counts` can count and what it refuses to: the mode places every violation it can emit on a `(path, rule)` key, and the families it cannot place are either unreachable there or the mode's own refusal. Gate 12 is off in counts mode by construction (`g12 = is_gor and files_list is None and not counts_mode`), so its nine families never reach the counter; what remains unmapped is two "I could not evaluate this" families, and an unmapped finding prints `COUNTS INCOMPLETE` and exits 1.

**This image is a measurement, not a change.** The gate travels as the tree ships it; the seven checks model `rule_of` and `count_key` over the literal families and pin the model to the source strings. The product is NOT_RUN.

Checks: 7, all green (`bash run.sh`). Fields the claim turns on: `rule_of`, `count_key`, `COUNTS INCOMPLETE`, `g12` - `files/claim-fields.txt`, read by `files/check.py`.
