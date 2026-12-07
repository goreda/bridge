# in2-29 r2 return - manifest of my in2 returns and the list not yet on the bridge
Files: MANIFEST.tsv (return id, file, sha256, byte size, EXECUTED or NOT_RUN, test log line count), MISSING-ON-BRIDGE.md, build.py (the script that made both; Python 3 stdlib).
Columns: file is the path inside the return folder. executed_or_not_run is per return: EXECUTED when the return holds an executed test log, NOT_RUN when it holds none (the 20 W-gdb-199eb cards). test_log_lines is the line count of that return's test log (TEST-LOG*.txt, else test.log or the fixture log), 0 when none. The same value repeats on each file row of a return.
Command: python3 build.py  (reads /tmp/work/*-return.tar.gz, the archives I sent, and a pull of the bridge; the bridge path is set in the script)
EXECUTED: manifest built from the 57 archives, hashes recomputed; bridge comparison against tip c4b7353a (r2, recomputed after the desk mirrored in2-18..24).
Judgment calls: scope is all 57 return archives, not only H-0792 on (no H-number per return in my records); on-bridge means the same bytes exist under any returns/ path.
NOT_RUN: the lab page copies, bridge mirror of files by name rather than by bytes.
