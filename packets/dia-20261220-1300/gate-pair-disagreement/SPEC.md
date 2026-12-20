# gate-pair-disagreement

Project: gor. Kind: measure.

One claim: for the 284 files the two gates split - 142 the older gate calls header-red and the newer gate's counts mode
does not, 142 the other way round - no file is decided by a difference between the two rules on the same content. 282 are
decided by which tree has the file at all: 142 of the counts-only files do not exist in the LATEST tree, and 140 of the
v5-only files do not exist in the newer one. The remaining 2 exist in both and their first line changed between the trees.

The rules do differ, in exactly one place, and it decides none of these 284: the topic token. v5 requires
`[A-Za-z][A-Za-z0-9]*`, v6 allows `[A-Za-z][A-Za-z0-9-]*` - v6's pattern is v5's with the hyphen added, nothing else. That
one character decides every hyphen-topic header in the newer tree: 15 files, all of them red under v5 and clean under v6.
13 of the 15 declare the hyphenated directory they live in, and there the older rule cannot express the tree's own
directory name; the other 2 (`open-intent-dispatch-tests` declared by files in `open-intent-composite-tests`) are a
location mismatch the topic rule flags separately, so the hyphen is not their only finding.

## The named set, classified

| class | count | what decides it |
| --- | --- | --- |
| in the newer tree only | 142 | the file is new; the older tree never had it |
| in the LATEST tree only | 140 | the file is gone from the newer tree |
| in both, first line changed | 2 | MetalRenderer.swift and N6NativeTests.swift gained a header |
| in both, same content, rules disagree | 0 | - |

The two in both are worth naming because they look like a rule disagreement and are not: in the LATEST copy neither file
has a 4-line header at all (MetalRenderer.swift opens with a prose comment, N6NativeTests.swift with `#if canImport(...)`),
so v5's red is right about the copy it was given, and v6's clean is right about the copy it was given.

## Which rule is wrong, and it belongs to the product

v5's topic regex cannot match a hyphenated module directory. The newer tree has 15 headers whose topic contains one, 13 of
them naming the directory the file sits in. A gate that rejects a file for naming its own directory correctly is wrong
about the tree, and the fix is one character in a regex - which is why it should be a product decision with the list of 15
files in front of it, not a gate edit made on the desk.

## Scope, stated

This card does not decide which tree is authoritative, does not claim the newer gate's other rules are right, and does not
touch the product tree. It answers one question for a named set: what each gate says, and which one is right by its own
rule. For 282 of the 284 the answer is that the question does not arise, because only one gate could see the file.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
