# in2-161 return: 1ns-184/185 fixtures run against vtt-parser-tests and cue-output-tests
Bridge tip d098e153 (round 104 pull, read 00:40 UTC). Tree: public snapshot gorav-d323efd5 clean copy (not the in2-149 series), kits/ copied to its root as the card says. No Package.diff exists for 1ns-184/185 (the targets are already in Package.swift :23, :64); no product change, no check altered.
EXECUTED, Linux Swift 6.0.3 (build rc=0, run rc=0 for both):
- vtt-parser-tests: 84 PASS, 0 FAIL (reads kits/vtt-fixtures: the 35 manifest rows + expect.tsv).
- cue-output-tests: 146 PASS, 0 FAIL, which includes sidecar-fixture-rows 26 PASS 0 FAIL and cue-batch-fixture-rows 46 PASS 0 FAIL.
- Compared with my in2-149 baseline (cue-output 74P/2F, vtt 13P/1F, the failures being the missing fixture dirs): both now fully green; the fixture packs were the whole difference. No failing row, so no test-defect/product-defect calls to make and no corrected fixture files.
NOT_RUN: nothing for these two targets. Logs: vtt-parser-tests.log, cue-output-tests.log, build logs.
Note: README of 1ns-185 says closeFirst rows are skipped by the harness; the run shows no SKIP lines.
