# f1-namesake-hyphen

Project: gor. Kind: defect, the residue `stem-hyphen-defect-r2` measured and did not card.

One claim: the F1 namesake rule builds its expectation from the file's stem, so a file whose name carries a hyphen can
never satisfy it - no Swift type can be named `Probe-Unit` - and a file whose name is legal and whose header is correct
is reported as not declaring its own namesake.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The isolation

The header rule is taken out of the picture on purpose. `files/gate.sh` is the gate with the stem character class
already widened - sha256 `5ad59c90464ec3c96facef61666adab82d43d5293016cf6280b0af2c7bc24607`, the gate B the lab recorded
when it verified `stem-hyphen-defect-r2` - so both inputs parse their headers and the header rule cannot confound the
result.

| input | file | header line 1 | declared type | findings | exit |
| --- | --- | --- | --- | --- | --- |
| `files/in-a` | `Sources/gor/Playback/Probe-Unit.swift` | `// Playback/Probe-Unit.swift` | `struct ProbeUnit` | 1 - `F1: ... does not declare its namesake type Probe-Unit` | 1 |
| `files/in-b` | `Sources/gor/Playback/ProbeUnit.swift` | `// Playback/ProbeUnit.swift` | `struct ProbeUnit` | none - `check-structure: PASS` | 0 |

The two inputs hold the same file set but for that one name, the sources differ only on line 1 and only by the hyphen,
and `Consumer.swift` and `docs/STATIONS.tsv` are byte-identical in both. So the name is the only variable, and the rule
is what changes its answer.

## Why it is a defect and not a style note

The file name is legal: Swift allows a hyphen in a file name and forbids it in a type name, so the two halves of the F1
requirement cannot both hold for such a file. The rule's expectation is derived from the name it is given, and the gate
reports the file as wrong for a fact about its name that the file cannot change. `stem-hyphen-defect-r2` measured this
residue and did not claim it; this card claims it.

## Scope, stated

The card claims the rule's behaviour on one isolated pair. It does not claim how many files in the tree carry a hyphen,
does not run the product tree, and does not establish what the fix should be - dropping the namesake requirement for
names that cannot be type identifiers, comparing against a normalized stem, or refusing such names at intake are all
open, and choosing between them is not this card's job.

## What the run proves

Ten checks: the gate carries the recorded sha; the two inputs hold the same file set but for the name; the sources
differ only on the header line and only by the hyphen; `Consumer.swift` and `docs/STATIONS.tsv` are byte-identical; each
transcript matches its re-run; A reports the namesake finding alone and exits 1 with no header finding; B passes and
exits 0; the rule's expectation comes from the name; and the card claims no inventory.
