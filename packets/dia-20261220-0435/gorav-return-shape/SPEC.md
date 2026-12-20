# gorav-return-shape
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

Project: gorav. One claim: The two declarations MAIN-SHA.txt calls bare-Bool (replaceVideoSource at 823, commitFrame at 468) still declare `-> Bool`.

## The gap

Several cards exist because a call returns a bare Bool with no outcome type to read. That shape is a measurement in MAIN-SHA.txt and a premise of those cards; nothing re-reads the signature, so a later widening to an outcome type would quietly remove the gap the cards were cut on.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `SHAPE_OK 2/2`, exit 0
- Red: `-> Bool` widened to `-> SeekBarrierOutcome` at the named declaration in a copy that is green first -> `return shape replaceVideoSource -> SeekBarrierOutcome`, `SHAPE_FAIL 1/2`, exit 1
- `run.sh` prints `ALL_CHECKS_PASS n=2`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Pin candidate

- `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/PlaybackCore.swift:823` anchor `public func replaceVideoSource` - the declaration whose return shape the card pins

Pin generation stays with ops; this is the candidate, read off the snapshot named above.
