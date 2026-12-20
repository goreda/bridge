# f2-plain-tests-component

Project: gor. Kind: measure, closing the last gap in `f2-discriminators`.

1ns verified `f2-discriminators` - 29 of 29 files against the manifest, nine fixtures against their paths, its own
multiset recount landing on 48 to 10 with 35 Test and 3 Temp removals - and named one gap: every fixture is a
hyphenated module name, while the predicate is a suffix test on any path component. The non-hyphenated half of the
sentence was asserted and exercised by nothing. This packet measures it.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The three fixtures and the wrong-way arm

| fixture | path | before | after | what it separates |
| --- | --- | --- | --- | --- |
| `fx-plain-tests-dir` | `Sources/gor/tests/FooTests.swift` | fires | silent | a component named `tests` with no hyphen is exempt |
| control `fx-testing-dir` | `Sources/gor/testing/FooTests.swift` | fires | fires | the exemption is the suffix, not the absence of a hyphen |
| control `fx-hyphen-tests` | `Sources/gor/media-tests/FooTests.swift` | fires | silent | the hyphenated case still behaves as before |

The wrong-way arm is the fourth case: the after gate with `('tests', 'test')` replaced by `('-tests', '-test')` - a
hyphen-only rule, the plausible wrong way round - fires on `fx-plain-tests-dir` (1) and stays silent on
`fx-hyphen-tests` (0). So the plain fixture is discriminating: it fails under the narrower rule and passes under the
shipped one, and the mutation is shown to narrow the width without breaking the case the earlier fixtures covered.

## The count, read from the tree

The gate runs on `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5/archive/gor`. In that tree:

- 118 directory names end in `tests` or `test`, the number `f2-discriminators` measured.
- 2 directory components are non-hyphenated, and both are named `tests`:
  `Packages/gorav/Sources/GorAVAudioClock/tests` and `Packages/gorav/Sources/GorAVE1CopyAudit/tests`.
- 0 Swift files sit beneath those two, so the non-hyphenated width exempts no finding in this tree today. The rule is
  wider than the tree needs, and the tree does not exercise it - which is exactly why the fixture exists.
- The tree holds 460 Swift files.

Every one of those numbers is computed in the run, from the tree, not carried in this sentence.

## What the 0 means

Nothing is exempted by the wide half today. The first Swift file anyone adds under either directory is the first
case, and an exemption that fires for the first time is silent by construction: no finding was ever raised there, so
there will be nothing to notice when it fires.

The exemption lives in the F2 block, not in S2: the line is `hit.group(1) == 'Test'` inside the F2 check, and a review
that calls this an S2 exemption is reading the wrong rule. It is bound to the `Test` token alone, so `Stub`, `Temp`,
`New`, `Old`, `V4` and `R` still fire under those directories - the width that is unexercised is the Test half, not the
whole rule.

## Scope, stated

The checker reads the two gate revisions as text and runs them over fixture directories. It does not run the product
tree through the gate, and it does not establish that no other component in another tree would be captured. The
before arm fires on all three fixtures because it exempted the capital-T directory only (`'Tests' in parts and
hit.group(1) in ('Test',)`), which is the defect `f2-both-changes` fixed; the fixtures here are evidence for the width
of the fix, not for the defect.
