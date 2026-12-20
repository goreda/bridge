# hyphen-topic-defect

Project: gor. Kind: defect.

One claim: the structure gate shipped in `snapshots/LATEST` carries a topic pattern that cannot contain a hyphen, so a file
whose header correctly names the directory it lives in is declared header-red by a rule that cannot express the name. v6 already fixed it: its pattern is v5's with the hyphen added and nothing else. The defect is therefore not that a fix must be
invented, it is that the tree the lab reads as current still ships the old rule.

## The two patterns, side by side

    v5:  ^// ([A-Za-z][A-Za-z0-9]*)/([A-Za-z0-9_.+]+)\.swift\s*$
    v6:  ^// ([A-Za-z][A-Za-z0-9-]*)/([A-Za-z0-9_.+]+)\.swift\s*$

One character. Both are read out of the gate sources in this run and compared as strings, so the difference is not a
reading of the diff, it is the diff.

## The demonstration: one directory name decides the verdict

Two fixtures, the same two files, correct 4-line headers, the same station table. The only difference is the directory and
topic name: `pixel-evidence` versus `pixelevidence`.

| gate, mode | `pixel-evidence` | `pixelevidence` |
| --- | --- | --- |
| v5, ordinary | FAIL, 2 header violations, "nothing checked" | PASS |
| v6, `--counts` | exit 0, no HEADER row | exit 0, no HEADER row |

Same content, same rule set, one hyphen. A rule that turns two correct headers into a red tree because of a character in a
directory name is the defect, and the fixture is small enough to read in one screen.

## The 15 headers it decides in the newer tree

`files/hyphen-topic-files.tsv` lists every header in the newer snapshot whose topic carries a hyphen, with its directory
and both verdicts: 15 files, all rejected by v5 and accepted by v6. 13 of them declare exactly the directory they live in,
which is the case the rule cannot express. The other 2 declare `open-intent-dispatch-tests` while living in
`open-intent-composite-tests`; the hyphen is not their only finding, because the topic does not match the location either.

## What this card asks for

Nothing to be invented. The newer gate already has the right pattern, so the question for the product is only whether the
tree named latest is allowed to keep shipping a rule that its own sibling has already superseded, and if so, that the
thirteen files above are red for a reason the tree does not agree with.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
