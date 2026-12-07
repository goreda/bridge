# in2-29 r2 missing on the bridge (checked against bridge tip c4b7353a, pulled 13:31 UTC)

Method (EXECUTED): every file of every in2 return archive I sent was hashed (sha256) and looked up among the sha256 of every file under returns/ on the bridge. A file counts as on the bridge only when the same bytes exist there, under any name.

Scope: all 57 archives I sent (no H-number per return in my records). Rows 21-40 (W-gdb-199eb) are cards with no executed test log (NOT_RUN, static work).

## Fully on the bridge (14)
in2-1-r2, in2-1, in2-18, in2-19, in2-2, in2-20, in2-21, in2-22, in2-23, in2-24, in2-3, in2-P1, in2-P2, in2-P3

## Partly on the bridge (15): files whose bytes are not there
- in2-10: 1 of 4 files on the bridge; missing: README.md, TEST-LOG.txt, main.swift
- in2-12: 3 of 7 files on the bridge; missing: README.md, TEST-LOG.txt, WireFrameStep.swift, main.swift
- in2-13: 1 of 5 files on the bridge; missing: README.md, SeekTagAdapter.swift, TEST-LOG.txt, main.swift
- in2-14: 11 of 15 files on the bridge; missing: README.md, r2-on-fixture-r3.log, real-run-report-only.log, real-run.log
- in2-17: 1 of 4 files on the bridge; missing: README.md, TEST-LOG.txt, main.swift
- in2-1r3: 2 of 4 files on the bridge; missing: README.md, TEST-LOG.txt
- in2-25: 7 of 12 files on the bridge; missing: README.md, TEST-LOG.txt, WireFrameStep.swift, WireFrameStepR2Reference.swift, main.swift
- in2-28: 8 of 14 files on the bridge; missing: README.md, TEST-LOG.txt, WireFrameFill.swift, WireFrameStep.swift, WireFrameStepR3Reference.swift, main.swift
- in2-2v2: 9 of 16 files on the bridge; missing: README.md, VRMSLGenerator.swift, main.swift, msl/vr_look_extended.metal, msl/vr_look_legacy.metal, msl/vr_look_pack.metal, test.log
- in2-5: 4 of 9 files on the bridge; missing: README.md, fixture-run.log, layer_check.py, mirror-smoke.log, packet-parse.log
- in2-7: 1 of 4 files on the bridge; missing: README.md, TEST-LOG.txt, main.swift
- in2-8: 1 of 4 files on the bridge; missing: README.md, TEST-LOG.txt, main.swift
- in2-9r2: 1 of 4 files on the bridge; missing: README.md, TEST-LOG.txt, main.swift
- in2-P1r2: 1 of 5 files on the bridge; missing: CameraPipLayout.swift, LinuxShim.swift, README.md, TEST-LOG.txt
- in2-P2r2: 1 of 4 files on the bridge; missing: MaskSmoother.swift, README.md, TEST-LOG.txt

## Not on the bridge at all, in2 rows (9)
in2-11 (4 files), in2-15 (4 files), in2-16 (4 files), in2-26 (4 files), in2-27 (4 files), in2-29 (4 files), in2-4 (4 files), in2-6 (4 files), in2-9 (4 files)

## Not on the bridge at all, cards W-gdb-199eb-21..40 (20)
21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40

Totals: 58 returns, 283 files (MANIFEST.tsv). Not on the bridge: 29 returns fully, 15 partly.
NOT_RUN: comparison with the lab page copies; a file mirrored with changed bytes would show as missing.
