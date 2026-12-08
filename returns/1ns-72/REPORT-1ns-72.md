# 1ns-72 — text corrections for the hushu v8 header and README (from 1ns-70)

Status: EXECUTED (Linux g++ -std=c++17 -O2). Swift/macOS NOT_RUN.
Base: the rev10 tree of 1ns-71 (itself the published rev9 + the onset fix);
E1 (wrapper) stays an integration note, not done by the lab.

Edits (rev10-text-edits.diff, 33 lines, README.md + include/hushu/hushu.h only):
- E2 README.md: "transient_restore_hd ... (46.4 ms lookahead, reported)" ->
  "(2048 frames lookahead, 46.4 ms at 44.1 kHz, reported)".
- E3 README.md CPU row: "3.2% ... 4.6% at 10 ms blocks (Xeon 2.6 GHz,
  measured before rev7, pending re-bench on the current core; Linux-only,
  not a pass/fail number)".
- E4 hushu.h bounds comments: no merge needed on this base. The second
  (1ns-68) comment block that E4 targeted was removed by the 1ns-73 reset;
  the rev6-era block at hushu.h:36-42 is already the single bounds comment
  and is accurate (8192 with TR, 2048+0.1*sr+4096 for hit_detect-only).
  Neither file contains an em-dash (grep verified).
- E5 hushu.h:74: "in and out may not alias" -> "in and out may not alias
  (not checked; aliasing is undefined behaviour)".

(a) Verification:
- Library bit-identical before/after: libhushu.so sha256
  48e7bfe5a787d6a2f408c5aa34aa9787b5313ab9096872ec13bf81274528a4a8 both
  before the edits (rev10 build) and after a rebuild from the edited tree
  (same build path, -O2, no debug info; comment/text-only changes).
  EXECUTED.
- Diff touches no code tokens: 8 changed lines, all inside comments or
  README prose (shown in the diff).
- ctest 13/13 pass on the edited tree. EXECUTED.
- SHA256SUMS: the tree's SHA256SUMS still held rev9 hashes for the three
  rev10 source files (inherited from the rev9 package in the 1ns-73 reset;
  the rev10 package itself had correct sums). Regenerated in full with the
  package convention (excludes itself, ./ paths, sorted): 84 entries,
  sha256sum -c 0 non-OK. Net effect vs the rev10 package sums: only the
  README.md and hushu.h lines differ, as the card asks.

(b) Optional re-bench of the README CPU rows: NOT_RUN (run-time limit;
the rows are now explicitly marked pre-rev7 pending re-bench, which is the
load-bearing part of E3).

secret scan: clean
