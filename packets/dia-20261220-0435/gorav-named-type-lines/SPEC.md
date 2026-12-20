# gorav-named-type-lines
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

Project: gorav. One claim: The six outcome/refusal names MAIN-SHA.txt places on six lines of PlaybackCore.swift are declared on those lines.

## The gap

MAIN-SHA.txt states, as a measurement, that SeekBarrierOutcome is at 116, SeekRefusal at 357, EndOfStreamRefusal at 541, PauseRefusal at 618, PaceAnchorRefusal at 681 and PushOutcome at 1573. Cards are cut with those lines as pins, and a single inserted line above any of them moves every one: nothing recomputes the placement, so a pin reads as pointing at a declaration it no longer points at.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `LINES_OK 6/6`, exit 0
- Red: one line inserted at the top of a copy that is green first -> `line drift SeekBarrierOutcome expected 116 found [117...]`, `LINES_FAIL 0/6`, exit 1
- `run.sh` prints `ALL_CHECKS_PASS n=2`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Pin candidate

- `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/PlaybackCore.swift:116` anchor `public enum SeekBarrierOutcome` - the first of the six placements; the claim covers all six

Pin generation stays with ops; this is the candidate, read off the snapshot named above.
