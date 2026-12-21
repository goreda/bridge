# report-zoomed-rail-origin-against-the-ceiling

Project: gor. Kind: measurement.

Base: gor 1fc31c611e

The claim this card measures, one only: in the 3D zoom step the rail's height is capped at the ceiling
(`ceilingRect.height`) but its origin is not clamped - the scaled box is placed by `midY - h / 2` - so whenever the cap
binds and the rail is not vertically centred in the ceiling, the box leaves the ceiling. This is the shape behind the
owner's "the UI escapes to the screen height" report, and it is unmeasured: the slice carries the step, but the rail rect
itself comes from `PhotonFont.chromeRail(for:screen:)`, whose source is not in this packet.

The slice, `files/slices/PPController-Crop-1466-1540.swift`, is lines 1466-1540 of
`archive/gor/Sources/gor/Controller/PPController-Crop.swift` at `1fc31c611e` (the file is 3146 lines, 193,885 bytes,
sha256 `71d49581`). The two steps it carries:

| slice line | what it does |
| --- | --- |
| `:28-33` | `if fovScale > 1.0001 { let h = min(spineChromeBounds.height * fovScale, ceilingRect.height); spineChromeBounds = CGRect(x: ..., y: spineChromeBounds.midY - h / 2, ...) }` |
| `:54-60` | the window grow chain: `cap = max(0, ceilingRect.height - win.frame.height)`, `growTotal = min(need, cap)`, `down = min(growTotal, max(0, win.frame.minY - vis.minY))` |

Pre-check, as each cut carries one: the property is not measured anywhere the desk can reach. The slice is the only
source in the packet, `chromeRail` is not in it, and no earlier card measures this step.

## What the measurement must answer

1. Does the cap bind, and by how much: for a scale that pushes the rail past the ceiling, is the height exactly the
   ceiling's?
2. Does an off-centre rail leave the ceiling, and by exactly its offset from the ceiling's centre?
3. Does a rail centred in the ceiling stay inside?
4. Across a sweep of rail positions at a binding scale, how many configurations leave the ceiling, and what is the worst
   overflow?
5. Does the grow chain close the overflow, or does a window already at the visible edge keep it?

## What the measurement must not do

It must not clamp the origin, centre the box, or drop the height cap to make the numbers come out clean: those three are
the arms in `files/fixture/`, and each has to fail the one check. The transcription must be the slice's, line for line.

## The package

`files/harness/main.swift` is the desk's transcription of the two steps plus the sweep, compiled and run by `run.sh`;
`files/check.py` reads the slice and the harness for the four text properties. `files/fixture/arm1` clamps the origin,
`arm2` drops the height cap, `arm3` centres the box. The harness prints one `PASS`/`FAIL` line and a `MEASURE` line.

## What the lab owes

A read-only report: its own transcription of the two steps from the slice, the five answers above with the numbers its run
produces, one LEDGER row, and - if its numbers differ from the desk's - the line where the two transcriptions part. The lab
reports; it does not change the product and delivers no patch.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the harness passes its one check with `configurations=45 escapes=44 worst=440`, the four text checks pass, and each of the three arms fails that one check and nothing else; the lab's own report reproduces the five answers with its numbers and names any line where its transcription differs.
