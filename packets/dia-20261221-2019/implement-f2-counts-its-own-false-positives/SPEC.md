# implement-f2-counts-its-own-false-positives

Project: gor. Kind: measure.
Base: gor 154f36a67

One claim: F2 fires 48 times on the newer tree, and 38 of those findings are the rule reading a name it was not written to
police - 35 are `Test` on a type inside a module the tree itself names tests, and 3 are `Temp` inside the ordinary words
`Temporal` and `Template`. 10 findings are names the rule exists for.

## The token list, as the gate has it

    F2_TOKEN = (Stub|Temp|Test|New|Old|(?<=[a-z0-9])V\d+(?![a-z0-9])|(?<=[a-z0-9])R\d+(?![a-z0-9])|\d{3,4}[a-z]{1,2})

`Stub`, `Temp` and `Test` have no word boundary on either side, so they match inside any identifier that contains them.
The version tokens and the date shape do have boundaries, which is why `V4` only matches after a lowercase letter or digit.

## The 48, classified

| class | findings | what it is |
| --- | --- | --- |
| `Test` inside a `*-tests` module | 35 | the tree's own naming convention for its test modules |
| `Test` on a test type in a production directory | 5 | a test living where the tree does not put tests |
| `Temp` inside `Temporal` / `Template` | 3 | a substring, not a token |
| `Stub` / `V4` in production | 4 | the names the rule exists for |
| `Stub` inside a tests module | 1 | a test double, named as one |

The three substring hits are `DepthTemporalEMA` and `TemporalDepth` in `gor/ThreeD/Depth.swift`, and `VRLookTemplate` in
`shader-twin-tests`. A rule that declares `TemporalDepth` a forbidden name is not measuring the tree's naming; it is
measuring the alphabet.

## What the rule would need, and what this card does not decide

A word boundary on the three literal tokens would drop the 3 substring hits and keep the 35, because `ASSTests` and
`AudioTest` still end in `Test`. Exempting names inside a `*-tests` module would drop the 35 and leave the 5 that live in
production directories - which are arguably the interesting ones, since a test type in `GorAVPlaybackCore/` is a test the
tree has put where its own convention says not to.

Which of those two changes the product wants is not this card's question. It measures that 38 of 48 findings are the rule
against the tree's convention and against three substrings, and that the 10 remaining are the ones a reviewer would look at.

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `findings`, `class`, `substring` - and `files/check.py` reads each of them out of `files/f2-violations.txt` and `files/f2-classified.tsv`.

**Deliverable.** One patch, `implement-f2-counts-its-own-false-positives.patch`, carrying the classification of the 48 findings, the acceptance tests named above, and exactly one LEDGER row.

**What this image is.** A measurement, not a change: the packet carries the gate as the tree ships it and the recorded findings, and the seven checks count and classify those recorded lines. Nothing in the gate changes here, and the product is NOT_RUN.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to the gate at `154f36a67`, the acceptance tests named above, and one LEDGER row.
