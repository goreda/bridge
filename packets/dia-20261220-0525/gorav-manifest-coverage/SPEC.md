# gorav-manifest-coverage

Project: gorav. Kind: guard.

One claim: FILES.tsv lists every file under Sources and every path it lists exists.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

The manifest is the record every pin is read from. It is complete today by hand; nothing proves the next file added under Sources gets a row, and an unlisted file is invisible to every sha check that follows.

## What is on the bridge today

149 rows, 149 files under Sources, no unlisted path except FILES.tsv and MAIN-SHA.txt.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `COVERAGE_OK 149 listed, 149 present, 0 unlisted, 0 missing`, exit 0.
- Red, extra side: one file added under `Sources/GorAVCore` in that green copy -> `unlisted Sources/GorAVCore/Added.swift`, `COVERAGE_FAIL 149 listed, 150 present, 1 unlisted, 0 missing`, exit 1.
- Red, missing side: one listed file removed from disk in the same green copy -> `listed but absent Sources/GorAVCore/Boundary.swift`, `COVERAGE_FAIL 149 listed, 148 present, 0 unlisted, 1 missing`, exit 1. The claim has two directions and both are measured.
- The count base is files on both sides: listed and present are counted separately, and the unlisted count is the number of files found without a row, not a difference of the two totals.
- The red arm starts from a green copy.

## Pin candidate

- `FILES.tsv:1` anchor `path`

Pin generation stays with ops, from the same tree.
