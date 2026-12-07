# in2-29 missing on the bridge (checked against bridge tip e689bb05, pulled 13:22 UTC)

Method (EXECUTED): every file of every in2 return archive I sent was hashed (sha256) and looked up among the sha256 of every file under returns/ on the bridge. A file counts as on the bridge only when the same bytes exist there, under any name. Archives are the ones sent to the parent, extracted and hashed here.

Scope note: the packet says H-0792 to the latest. I do not hold an H-number per return, so the manifest covers every in2 return archive I sent (57), which includes the older ones; rows 21-40 (W-gdb-199eb) are cards with no executed test log (listed NOT_RUN, static work).

## Fully on the bridge (7)
in2-1-r2, in2-1, in2-2, in2-3, in2-P1, in2-P2, in2-P3

## Partly on the bridge (4): files whose bytes are not there
- in2-1r3: 1 of 4 files on the bridge; missing: README.md, SeekLandingStateMachine.swift, TEST-LOG.txt
- in2-2v2: 9 of 16 files on the bridge; missing: README.md, VRMSLGenerator.swift, main.swift, msl/vr_look_extended.metal, msl/vr_look_legacy.metal, msl/vr_look_pack.metal, test.log
- in2-P1r2: 1 of 5 files on the bridge; missing: CameraPipLayout.swift, LinuxShim.swift, README.md, TEST-LOG.txt
- in2-P2r2: 1 of 4 files on the bridge; missing: MaskSmoother.swift, README.md, TEST-LOG.txt

## Not on the bridge at all, in2 rows (26)
in2-10 (4 files), in2-11 (4 files), in2-12 (7 files), in2-13 (5 files), in2-14 (15 files), in2-15 (4 files), in2-16 (4 files), in2-17 (4 files), in2-18 (5 files), in2-19 (4 files), in2-20 (19 files), in2-21 (8 files), in2-22 (5 files), in2-23 (7 files), in2-24 (5 files), in2-25 (12 files), in2-26 (4 files), in2-27 (4 files), in2-28 (14 files), in2-4 (4 files), in2-5 (9 files), in2-6 (4 files), in2-7 (4 files), in2-8 (4 files), in2-9 (4 files), in2-9r2 (4 files)

## Not on the bridge at all, cards W-gdb-199eb-21..40 (20)
21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40

Totals: 57 returns, 279 files (MANIFEST.tsv). Not on the bridge: 46 returns fully, 4 partly.
NOT_RUN: comparison with the lab page copies and with the desk's mirror steps beyond returns/; a file mirrored under changed bytes would show here as missing.
