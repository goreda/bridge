# equal-sum-two-populations

Project: gor. Kind: measure.

One claim: two different populations of files produce the same header total, 394. In v6 `--counts` the HEADER class is 394
across 394 files, 368 of them under `Packages/gorav` and 26 under `Sources/gor`. In v5 ordinary mode the header violations
under `archive/gor/Packages` are also 394. The two sets share 252 files and each has 142 the other does not, so the equal
sum is a coincidence of two populations, not two gates agreeing.

## The numbers, each recomputed in this run from the shipped outputs

| what | value |
| --- | --- |
| v5 header violations on the LATEST root | 968 files |
| of those, under `archive/gor/Packages` | 394 |
| v6 `--counts` HEADER findings on the `archive/gor` root | 394, across 394 files |
| of those, under `Packages/gorav` / `Sources/gor` | 368 / 26 |
| files in both 394s | 252 |
| files only in the v5 394 / only in the counts 394 | 142 / 142 |
| HEADER as one class of seven in the counts file | 394 + 232 = 626 |

## Why this is a gate that will be read as confirmation

Both sides call the finding by the same word: v5 prints `header: missing/inexact 4-line header`, v6's `rule_of` files the
same findings under `HEADER`. A reader who compares the two totals sees 394 next to 394 and concludes the newer gate
agrees with the older one about the same files. It agrees about 252 of them and disagrees about 284, half in each
direction: `Packages/gorav/Sources/GorAVMetalPresenter/core/MetalRenderer.swift` is red in v5 and not in the counts file,
`Packages/gorav/Sources/BridgeDemux/Cursor.swift` is the reverse.

The equal sum is not evidence of anything. It is two gates measuring two roots with two rule sets about header form, and landing on the same number.

## Scope, stated

This card does not decide which population is the right one, does not claim either gate is wrong, and makes no statement
about the product tree. It measures one thing: that an equal total across the two gates does not mean an equal set, and
it names the size of the disagreement so the next reader does not have to take the totals on trust.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## Supersedes

This is a re-cut of `packets/dia-20261220-1255/equal-sum-two-populations`. That packet's MANIFEST declared two files at
bytes it does not carry: SPEC.md 2,344 declared against 2,281 live, and files/check-coincidence.py 4,670 declared against
4,825 live, with both digests differing at dispatch and at review. The lab returned it as a hold on packet integrity, 4/6.
Nothing in the claim changed: the same SPEC text and the same checker are carried here byte for byte, and this packet's
MANIFEST was regenerated from the bytes that ship, so every row matches the file it names. The old packet stays on the
tree as the record of what was dispatched and is not servable.
