# stem-hyphen-defect

Project: gor. Kind: defect.

One claim: a file whose name contains a hyphen cannot pass the header rule, whatever its header says. The header pattern is

    ^// ([A-Za-z][A-Za-z0-9-]*)/([A-Za-z0-9_.+]+)\.swift\s*$

The topic group allows a hyphen - that was the fix carded earlier today. The file-stem group allows letters, digits,
underscore, dot and plus, and no hyphen. So `// Playback/Probe-Unit.swift` never parses.

## The pair

Two fixtures with the same content and the same header, differing in one character of the file name:

| fixture | findings |
| --- | --- |
| `Sources/gor/Playback/Probe-Unit.swift` | 2: `header: missing/inexact 4-line header`, and `F1: does not declare its namesake type Probe-Unit` |
| `Sources/gor/Playback/ProbeUnit.swift` | 0 |

The second finding is the one that shows the shape of the defect: the file declares `ProbeUnit`, and the namesake rule
compares it against a stem the header could never have produced, so a correctly named type is reported as missing.

## The two real instances

The tree has five Swift files whose name carries a hyphen. Three of them (`presenter-mac.swift`, `decode-vt-mac.swift`,
`presenter-embed-mac.swift` in `e1-headless-tests`) carry no header at all, so the hyphen is not their only defect. The other
two carry a header that would parse with the hyphen removed:

- `Sources/gor/App/AppDelegate-Menu.swift`
- `Sources/gor/Controller/PPController-Crop.swift`

Both declare `Engine: both` and both are among the three findings that stay in the S2 count under the header-bound rule - and
this is why. Their Engine line is readable; their header cannot parse; the exemption is gated on the header.

## What this card does not do

It does not change the pattern, does not rename anything, and is deliberately separate from the hyphen-topic card: one
pattern with two independent defects is two cards, or the second hides behind the first. The topic fix is landed; this is
the stem.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
