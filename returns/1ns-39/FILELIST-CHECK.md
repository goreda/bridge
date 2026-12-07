# 1ns-39 FILELIST-CHECK: in2-40 leave-out list against the desk decisions

Lab 1ns. Bridge clone HEAD e708a5201769d3daa799e50817fbeae772d4b471. Row text: packets/dia-20261207-1415/1ns-39/TASK.md.
Label: EXECUTED on Linux = grep, sha256sum and a python compare run on the clone (sha256 of every copy of each name under returns/in2-*). Everything else is READ-ONLY reading of bridge text. No Swift was built or run. Nothing was mocked.

Inputs: returns/in2-40/FILE-LIST.md (18 names, lines 3-20), returns/in2-40/README.md, returns/DESK-DECISIONS-20261207-1745.md, returns/DESK-DECISIONS-20261207-1815.md, returns/in2-34, in2-37, in2-38, in2-39. The packet names the 1745 decisions file; the 1815 file replaces its integration order (1815 line 17), so both are used.

## Table, one row per file name

"Chosen" is the in2-40 FILE-LIST.md row (cite is the line there). "Chosen row" is the newest return holding those exact bytes. "Newest row" is the highest-numbered return that holds any file of that name (r-numbered folders count by their number; in2-39 subfolders by path). Match = chosen bytes equal newest bytes (sha256, first 8 shown).

| file name | FILE-LIST line | chosen sha | chosen row | newest row | newest sha | match |
|---|---|---|---|---|---|---|
| ExactElapsed.swift | in2-40/FILE-LIST.md:3 | fb318c21 | in2-37 | in2-37 | fb318c21 | match |
| EyeRectResolver.swift | in2-40/FILE-LIST.md:4 | 4b915625 | in2-30 | in2-30 | 4b915625 | match |
| FaceHold.swift | in2-40/FILE-LIST.md:5 | 0de679a5 | in2-34 | in2-34 | 0de679a5 | match |
| FaceHoldMachine.swift | in2-40/FILE-LIST.md:6 | 79df2cef | in2-34 | in2-34 | 79df2cef | match |
| GorAVLogLines.swift | in2-40/FILE-LIST.md:7 | 7319dfe8 | in2-19 | in2-19 | 7319dfe8 | match |
| HandDepthStyle.swift | in2-40/FILE-LIST.md:8 | 484bb30a | in2-28 | in2-28 | 484bb30a | match |
| HandInputChoice.swift | in2-40/FILE-LIST.md:9 | a61cc02e | in2-30 | in2-30 | a61cc02e | match |
| MeshTriangles.swift | in2-40/FILE-LIST.md:10 | b0eba13e | in2-28 | in2-28 | b0eba13e | match |
| SeekLandingStateMachine.swift | in2-40/FILE-LIST.md:11 | f9c1ff63 | in2-37 | in2-39/seek | 4e991b5c | NOT |
| SeekTagAdapter.swift | in2-40/FILE-LIST.md:12 | bcf004e3 | in2-37 | in2-37 | bcf004e3 | match |
| StampQuads.swift | in2-40/FILE-LIST.md:13 | 4259449b | in2-31 | in2-31 | 4259449b | match |
| TriangleShade.swift | in2-40/FILE-LIST.md:14 | fda322ed | in2-28 | in2-28 | fda322ed | match |
| WireCropVariants.swift | in2-40/FILE-LIST.md:15 | 2f0e0a3b | in2-28 | in2-28 | 2f0e0a3b | match |
| WireFrameFill.swift | in2-40/FILE-LIST.md:16 | b24aaacc | in2-28 | in2-38 | 86caf35c | NOT |
| WireFrameStep.swift | in2-40/FILE-LIST.md:17 | 9327a5d7 | in2-28 | in2-39/wire | 2b6705a6 | NOT |
| WireGlyphRun.swift | in2-40/FILE-LIST.md:18 | edd93d50 | in2-31 | in2-31 | edd93d50 | match |
| WireLogCollector.swift | in2-40/FILE-LIST.md:19 | f64dc7a2 | in2-30 | in2-30 | f64dc7a2 | match |
| WireStroker.swift | in2-40/FILE-LIST.md:20 | 00b24cd5 | in2-31 | in2-31 | 00b24cd5 | match |

Count: 18 names, 15 match, 3 not a match (newer return exists with different bytes).

## The not-a-match names and what the desk decided

| name | chosen | newer return (full sha256) | desk decision | verdict |
|---|---|---|---|---|
| SeekLandingStateMachine.swift | in2-40 f9c1ff63 (in2-37) | in2-39/seek/SeekLandingStateMachine.swift 4e991b5c83804811ef945155a9b83d3e3cbbbdcebbe308709209a075c666d920 | 1815:12 in2-37 replaces the machine in in2-32 and in2-18; 1815:14 in2-39 INTEGRATE; 1815:17 'in2-37, in2-39/seek'; in2-39/README.md:3 says seek/ builds on in2-37 | in2-40 choice is stale: the 1815 order uses the newer file |
| WireFrameFill.swift | in2-40 b24aaacc (in2-28) | in2-38/WireFrameFill.swift 86caf35cccf8cccde589cf5b8b745a685e721b5b1a14246867e38c4ed85e4ed8 | 1815:13 in2-38 INTEGRATE, winding default sorted; 1815:17 order puts in2-38 before in2-25 and in2-22 | in2-40 choice is stale: the 1815 order uses the newer file |
| WireFrameStep.swift | in2-40 9327a5d7 (in2-28) | in2-39/wire/WireFrameStep.swift 2b6705a616c539f6dd6270af83de35888624eecc6846f25521534771d564bb44 | 1815:17 'in2-39/wire (step, instead of in2-25 and in2-28's step)'; in2-39/README.md:3 says wire/ builds on in2-38 (so in2-38 step is itself superseded by in2-39/wire) | in2-40 choice is stale: the 1815 order uses the newer file |

in2-40/README.md:15 says in2-38 and in2-39 change WireFrameStep.swift and the machine and are "not in this set since they are not integrated". The 1815 decisions (lines 13, 14, 17) integrate both, so that note no longer holds. in2-40/README.md:11 also says in2-37 is "not on the bridge yet"; returns/in2-37/ is on the bridge now and its file sha256 f9c1ff63... equals the chosen one (EXECUTED, sha256sum).

## Leave-out list in in2-40/README.md lines 9-11, checked

- FaceHoldMachine.swift (README:9): use in2-34 79df2cef. Matches newest (in2-34). Left-out copies in2-24, in2-25, in2-28, in2-30 all hash 04a990dc (EXECUTED). OK. README names in2-25, 28, 30; in2-24 holds the same bytes too.
- WireFrameStep.swift (README:10): use in2-28 9327a5d7, leave out in2-21 and in2-25. Not current: in2-38 (3f9bdc70) and in2-39/wire (2b6705a6) are newer; per 1815:17 in2-39/wire is the step to use. Also in2-12 (46e1e392) is an older copy not named in the leave-out line.
- SeekLandingStateMachine.swift (README:11): use in2-37 f9c1ff63, leave out in2-18 a34dc6ee. in2-37 is right against 1815:12, but in2-39/seek (4e991b5c) is newer and listed at 1815:17 after in2-37. Other copies with different bytes not named in README: in2-1, in2-1-r2 (older), in2-1-r3 and in2-13 (both a34dc6ee, same as in2-18), in2-32 (313aa5c0, README:11 names it as still carrying the test enum).
- Not named in the README leave-out lines but with differing bytes (older, chosen is newest): GorAVLogLines.swift (in2-15 718903fa vs chosen in2-19), MeshTriangles.swift (in2-9 089de900 vs chosen in2-9-r2/22/23/25/28 b0eba13e), SeekTagAdapter.swift (in2-13 025cad61 vs chosen in2-18/32/37 bcf004e3). These match.
- WireFrameFill.swift is not on the README leave-out list at all (only in2-28 is in the set). in2-38 holds a different file (86caf35c); the decisions use it.

## Names with a single byte-identical copy line (no conflict)

ExactElapsed, EyeRectResolver, FaceHold, HandDepthStyle, HandInputChoice, StampQuads, TriangleShade, WireCropVariants, WireGlyphRun, WireLogCollector, WireStroker: every copy under returns/in2-* has the same sha256 as the chosen file, so any newer return is the same bytes (match).

## Also compared

- returns/in2-34: FaceHold.swift same bytes as chosen; FaceHoldMachine.swift is the chosen file. in2-34 also holds FaceHoldMachineR1Reference.swift (desk 1815 table: TEST-ONLY per REACH in2-34 row); it is correctly absent from FILE-LIST.
- returns/in2-37: ExactElapsed, SeekTagAdapter same bytes as chosen; SeekLandingTests.swift is not in the product list (1815:12 says keep it in the test target).
- returns/in2-38 and in2-39: see the not-a-match table. in2-38 and in2-39 SHA256SUMS verified with sha256sum -c (EXECUTED, all OK for the files I checked).

## Not done / not measured

- No Swift build. Whether the 18-file module still builds after swapping in the three newer files is NOT_RUN. in2-38 and in2-39 each built on the in2-28/in2-37 bases in their own logs (not re-run here), and in2-39/wire needs in2-38 WireFrameFill.swift plus its own step.
- Only returns/in2-* folders on the bridge were searched. The gor delivery tip ffb1ee73 was not read. Names inside in2-40/product were checked against FILE-LIST sha256 only for the copy-compare (product files hash equal to the listed values, EXECUTED).
- "Newest" is by return number, not by commit time. Desk 1815:17 order, not number, is the authority; it agrees with number here.
- The packet asks for a leave-out check against 1745 as well. 1745:18 order lists in2-25, in2-28 steps; 1815 replaces it, and the result above uses 1815.
