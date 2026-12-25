# implement-f2-exemption-reads-the-modules-own-spelling

Project: gor. Kind: rule patch.
Base: gor 5095046be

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
`the product file` is silent both times - the exemption working where it was written to, and nowhere else.

## The two changes

    -  F2_TOKEN = (Stub|Temp|Test|New|Old| ... )
    +  F2_TOKEN = ((?:Stub|Temp|Test|New|Old)(?=$|[A-Z]|s(?![a-z]))| ... )
    -  if 'Tests' in parts and hit.group(1) in ('Test',):
    +  if hit.group(1) == 'Test' and any(p == 'Tests' or p.endswith(('tests', 'test')) for p in parts):

The right-side lookahead applied to all five alternatives - `Stub`, `Temp`, `Test`, `New`, `Old` - is what stops `Temp` matching inside `Temporal` and `Template`; it is not a token boundary. The exemption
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

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `before`, `after`, `findings` - and `files/check.py` reads each of them out of the two recorded gate runs.

**Deliverable.** One patch, `implement-f2-exemption-reads-the-modules-own-spelling.patch`, carrying `files/check-structure-f2-both.diff` applicable to the gate the gor tree `5095046be` ships, the acceptance tests named above, and exactly one LEDGER row.

**What this image is.** Changed candidate: the diff changes two things in the gate's F2 rule - a right-side lookahead applied to all five alternatives - `Stub`, `Temp`, `Test`, `New`, `Old` - which is not a token boundary, so `Temp` no longer matches inside `Temporal` and `Template`, and an exemption that keeps the capital `Tests/` directory and accepts any path component ending in `tests` or `test` - and the 48-to-10 number is measured from the recorded before and after outputs, not from a fresh tree run.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to the gate at `5095046be`, the acceptance tests named above, and one LEDGER row.
