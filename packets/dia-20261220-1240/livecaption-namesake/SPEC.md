# livecaption-namesake

Project: gor. Kind: guard.

One claim: `Sources/gor/Subtitles/LiveCaption.swift` at product commit `bea7bd8d...` declares four types -
`LiveCaptionRenderMode`, `LiveCaptionController`, `LiveCaptionBlocks` and `SubtitleSampleGovernor` - and none of them is
named `LiveCaption`, so `tools/check-structure.sh` reports `F1: ... does not declare its namesake type LiveCaption` for
the file while its 4-line header is valid.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## Why it matters, and how much

The F1 rule exists so a file can be found by its name. A 744-line unit whose four types all carry a prefix or a different
noun is findable by grep and not by the rule, and the gate says so on every run that touches it. That is the whole claim:
the file is red under F1 today, and it stays red until either the file declares a namesake type or the rule learns that a
station unit may be a bundle of related types. Which of those is right is a product decision, not this card's.

## Scope, stated

The checker reads the unit's declarations and runs the gate in `--changed-files` mode on a one-file fixture tree. It does
not read the product's other files, does not run the app, and makes no claim about whether the four types are the right
split. The header rule is checked at the same time only to show that F1 is the finding and not a broken header.
