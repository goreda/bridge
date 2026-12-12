card=2  base=464eea88  lines=467  sites=0  tree=9a02c380  revision=t1  status=test-only

# Card 2 t1: the test that read a file-level refusal as a `filepos` verdict

No source change. `Sources/GorAVPlaybackCore/LabVobSubDecoder.swift` keeps every byte of the landed r2 result
(`464eea88...`, 467 lines). This delivery replaces one test file.

## What was wrong, and it was the instrument

The r2 test's check `H` drove a file whose only timestamp line had `filepos: ZZZZZZ`, got `.refused`, and read
that as "the filepos refuses the file". The source does not do that: it drops the **entry**, and the file is
refused for the card's rule (a) - no usable entry remains. The verdict was right and the sentence about it was
wrong, which is the failure this night keeps finding in a new place each time.

## What changed in `LOAD-tests.swift`

- `H` is relabelled and states the real reason: a file whose only entry had a bad filepos is refused for having
  no usable entry.
- `H2` is new: two good entries and one bad filepos **loads**, keeps two entries, and names the bad one with its
  line number. This is the case the old test could not express, and it is the case the card's own reasoning
  ("one bad line must not cost the whole subtitle") is about.
- `H3` is new: the bad entry is not silently replaced by offset 0 - two entries survive, not three.

Fourteen checks become sixteen. No assertion was weakened: `H2` and `H3` assert strictly more than `H` did.

## Measured in the desk's box (Swift 6.2.1, module from the landed tree)

- `files/LOAD-tests.swift`: **ALL_CHECKS_PASS n=16**.
- `Sources/GorAVPlaybackCore/LabVobSubDecoder.swift`: untouched by this delivery, sha256
  `464eea88694f9ed534145f370a0df498cc19bf82a83ff161bcfc4d3078c01739`, 467 lines.
