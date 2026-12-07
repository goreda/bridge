# 1ns-25 NEEDS-FILE: declarations of ThreeDDiskLine, CameraPipFormat, CameraPipServer

Bridge repo https://github.com/goreda/bridge.git, HEAD e689bb05ecab9f6d01ef2eb5b151118d1ef34b2c.
Searched: snapshots/LATEST/archive/gor (2164 files, including Sources/gor/Camera, 11 files). Snapshot source_commit per MANIFEST.txt is 2ddfc14e381ea308d68b38e8a81b583dd1ffc3e8, not the row base ffb1ee73. snapshots/README.md says LATEST stopped on 2026-11-07 and is stale.

Method (EXECUTED on Linux, grep only): `grep -rlw <name> .` for each of the three names, then a looser `grep -rlE "DiskLine|PipFormat|PipServer|PipHeader" .` and `grep -rl CameraPip .`. File names only (-l); no line text printed. No file was opened or quoted. No hit was in Sensing.swift or Eyes.swift, so no type is 'held'.

| Type | Result | file:line | Signature | Test text still matches? | Port text |
| --- | --- | --- | --- | --- | --- |
| ThreeDDiskLine | not on the bridge (0 files name it in this snapshot) | none | none | cannot tell, no declaration to compare | none |
| CameraPipFormat | not on the bridge (0 files) | none | none | cannot tell | none |
| CameraPipServer | not on the bridge (0 files) | none | none | cannot tell | none |

Not 'held': a held file does not declare any of them in this snapshot. The names are absent everywhere, including the Camera/ directory, which exists here (Sensing.swift is present, never opened).

Consequences:
- The 6 needs-file checks from returns/1ns-21 (rows 7-11 and 13, plus the darwin-only row 14) stay needs-file. No port text can be written.
- The 1ns-21 note that the declaring file is "probably in Camera/" is not supported by this snapshot. The declarations are probably in a newer commit (the snapshot is older than ffb1ee73), or in a file that is not exported.

Not done / not measured:
- Nothing compiled or run. No Swift test run.
- Did not check the delivery tip ffb1ee73 or the goreda/instinct branch mac-source-sync-20261103; only the bridge snapshot is reachable.
- Did not look for the names in snapshots other than LATEST, or in gorav.

Next step for goreda: grep the three names at ffb1ee73 on the Mac side and put the declaring files on the bridge whole.
