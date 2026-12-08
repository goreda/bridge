# in2-49 SeekLandingStateMachine.swift with the line 5 comment fixed (LAB-BOARD last read 17:24 UTC, tip 29203b38)
Input: returns/in2-39/seek/SeekLandingStateMachine.swift (sha256 4e991b5c83804811ef945155a9b83d3e3cbbbdcebbe308709209a075c666d920). Output: the whole file, sha256 555c9dcba3abe27dcfc3f1094f91851852cfc5da25c854dda71c7d42515e7e76.
Change: line 5 only, from "// scheduling). Tests ride inside the module (SeekLandingTests.run())." to "// scheduling). The tests are in SeekLandingTests.swift (the test target), not in this file."
EXECUTED: `diff -u` (SeekLandingStateMachine.diff): one hunk, one line removed, one line added; `diff | grep -c '^<'` = 1.
EXECUTED (Linux swiftc 6.0.3): `swiftc -o t ExactElapsed.swift SeekLandingStateMachine.swift SeekTagAdapter.swift SeekLandingTests.swift main.swift && ./t` with main.swift from in2-39/seek and the other three files from in2-37 (byte-identical to the ones I used for in2-39): 174 PASS, 0 FAIL. The log is identical to the in2-39/seek TEST-LOG.txt (ignoring blank lines) and to my run on the unchanged file before the edit.
Note: in2-39/seek on the bridge holds only the changed files; ExactElapsed, SeekTagAdapter and SeekLandingTests come from in2-37.
NOT_RUN: Darwin, the 20-file module build with this file (the change is a comment, so I did not rerun it).
