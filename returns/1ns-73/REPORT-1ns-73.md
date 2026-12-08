# 1ns-73 — working master reset to published rev9

Status: EXECUTED (Linux g++ -std=c++17 -O2). Swift/macOS NOT_RUN.
Base package: hushu-v8-bridge-rev9.tgz, sha256 verified 5d5908b28ddb758a749e05541556d74a0a737cf5bb3f1ee038cc91d62cf69497.

(a) Archive before reset: the five 1ns-68 files were copied whole to archive-1ns-68/tree/ (kept, not deleted; also at /home/sandbox/hushu/archive-1ns-68/) plus archive-1ns-68/1ns-68-vs-rev9.diff (89-line unified diff old-master vs rev9, enough to re-apply). Master tree was then replaced by the rev9 package contents at the same path. All future packages (1ns-71 rev10 and later) build from this tree.

(b) Evidence:
- FILE-TABLE.txt: 83 files, sha256 per file vs rev9 SHA256SUMS, match=yes for all 83, match=no for 0. Tree holds 84 files; the only file not in SHA256SUMS is SHA256SUMS itself (by package convention). No SHA256SUMS entry missing from the tree.
- CTEST-LOG.txt: 12/12 tests pass on the reset tree (rev9 count is 12; the old master's 13th was test_minblock, now removed).
- GREP-LOG.txt: minBlockFrames / test_minblock / minblock over the reset tree (excluding build/): zero hits. The 1ns-68 interface is absent.

(c) Other differences: none. Apart from the 1ns-68 interface (Stage::minBlockFrames in stage.hpp, the create-time check in api.cpp, the bounds comment block in hushu.h, test_minblock.cpp and its CMakeLists.txt registration), the old master matched rev9 exactly; only build artifacts differed.

Attachments: FILE-TABLE.txt, CTEST-LOG.txt, GREP-LOG.txt, archive-1ns-68/ (tree + diff), this report, EXECUTED-LOG.txt.
secret scan: clean
