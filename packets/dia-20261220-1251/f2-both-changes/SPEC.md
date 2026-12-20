# f2-both-changes

Project: gor. Kind: rule patch.

Both changes, measured together, as ruled: 48 F2 findings become 10. And the first of the two is not an addition - the
exemption is already in the gate, and it reads a spelling the tree does not use.

## The exemption that was already there

    if 'Tests' in parts and hit.group(1) in ('Test',):
        continue

`parts` are the path components, so this fires for a file under a directory named exactly `Tests`. On the newer tree, 0 of
the 48 findings sit under such a component, and 37 sit under a module named `-tests` or `-test`. The exemption is dead code:
it was written for the top-level `Tests/` directory and the tree's test modules are `subtitle-tests`, `audio-test`,
`shader-twin-tests`, and so on.

The fixture pair makes it visible: `media-tests/FooTests.swift` is flagged before this patch and silent after;
`Tests/FooTests.swift` is silent both times - the exemption working where it was written to, and nowhere else.

## The two changes

    -  F2_TOKEN = (Stub|Temp|Test|New|Old| ... )
    +  F2_TOKEN = ((?:Stub|Temp|Test|New|Old)(?=$|[A-Z]|s(?![a-z]))| ... )
    -  if 'Tests' in parts and hit.group(1) in ('Test',):
    +  if hit.group(1) == 'Test' and any(p == 'Tests' or p.endswith(('tests', 'test')) for p in parts):

The lookahead on the three literal tokens is what stops `Temp` matching inside `Temporal` and `Template`. The exemption
keeps the capital directory it was written for and learns the module's own spelling. It stays scoped to the `Test` token, so
a `Stub` inside a tests module is still reported.

## 48 to 10

| | findings |
| --- | --- |
| before | 48 |
| after | 10 |

The 10: 3 `Stub` (`PlayerViewStub` in `gor/Controller/PPController-Crop.swift`, `SoftwareStubDecoder` in `BridgeVTDecode`,
`StubValidator` in `prepared-shot-tests`), 5 `Test` on types that live in production directories (`ColorMathTests`,
`SeekLandingTests`, `SeekLegDriverTests`, `ThreeDSelfTest`, `ThreeDSelfTestCLI`), and 2 `V4` (`PhotonV4Model`,
`PhotonV4Error`).

The 5 are the residue worth keeping: a type named `...Tests` living in `GorAVPlaybackCore` or in `gor/ThreeD/Prepare.swift`
is either misplaced or misnamed, and the rule now says only that, without also saying it about every correctly named test
type in every test module.

## What this patch does not do

It does not move the 5, does not rename anything, and does not touch the `New`/`Old` tokens, which fire nowhere on this
tree. It is the two ruled changes, applied together, with the combined number on the page.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
