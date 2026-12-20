# f2-discriminators

Project: gor. Kind: measure, extending `f2-both-changes`.

1ns verified `f2-both-changes` - 48 before, 10 after, 38 removals, no additions, 7/7 files - and then named what the fixtures
could not separate: a singular `test` module, the Temp substring removal, a non-Test token inside a test module, and the
version and date patterns. It also corrected the arithmetic: 37 was the before count of findings in test modules, not the
number removed.

## Nine fixtures, four cases and five controls

| fixture | before | after | what it separates |
| --- | --- | --- | --- |
| module named `media-test`, singular | fires | silent | the exemption is not limited to `-tests` |
| `Temp` inside `Temporal` | fires | silent | the word boundary |
| control: a type actually named `TempStore` | fires | fires | the boundary did not disarm the token |
| `Stub` inside a `-tests` module | fires | fires | the exemption is bound to the Test token |
| control: `FooTests` in the same module | fires | silent | the same module does exempt the Test token |
| version token `V4` | fires | fires | the version pattern still fires |
| control: `PhotonModel` | silent | silent | it fires on the token, not on the file |
| date shape `199bd` | fires | fires | the date pattern still fires |
| control: `FrameModel` | silent | silent | same |

Each control is there for one reason: a fixture that never fires would otherwise pass every "must be silent" row.

## The reconciliation, from the shipped lists

48 before = `Stub` 3, `Temp` 3, `Test` 40, `V4` 2. 10 after = `Stub` 3, `Test` 5, `V4` 2. The 38 removals are 35 `Test`
findings and 3 `Temp` findings; no `Stub` and no `V4` was removed. `StubValidator` in `prepared-shot-tests` still appears,
because the exemption is bound to the Test token and not to the module.

## The width of the exemption, stated as it is

The predicate is `any(p == 'Tests' or p.endswith(('tests', 'test')) for p in parts)`. It is not limited to hyphenated module
names: on this tree it captures 118 path components, of which three are not `-test`-suffixed and are still test modules -
`dovi-hdrtest`, `dovi-vectest`, `dovi-selftest` - and none of the 118 is anything other than a test module.

It is a suffix test, so a directory named `contests` or `fastest` would be treated as a test module. No such directory
exists in the tree, and the earlier card described the rule more narrowly than the code implements it. The width is right
for this tree; the boundary is recorded here rather than discovered later by someone reading the code.

## The standing requirement this produced

A rule or exemption card ships with at least one fixture that would fail if the change had been made the wrong way round.
Two independent reads in one day found a fixture set that could not tell the chosen change from a plausible wrong one; the
requirement is written into the desk rules so the third one is caught by the card, not by the lab.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
