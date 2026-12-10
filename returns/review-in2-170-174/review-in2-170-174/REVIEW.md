# Second read: returns/in2-170/v3 and returns/in2-174 (bridge c82e0335)

Reviewer: 1ns core worker, standing review share. Read-only; no product changes,
no repo or bridge writes. Bridge pulled fresh to c82e0335 for this read.

## in2-170 v3 (PROP-sub-start) - consistent

EXECUTED here (re-derived from bridge bytes):
- Inner SHA256SUMS verifies OK for all six listed files.
- run-ops-20261210-linux.log: 235 PASS lines, 0 FAIL, 0 NOT_RUN, closing line
  "cue-output-tests: 220755 PASS, 0 FAIL"; the eleven 170- cases print PASS.
- main-pass-printing.swift vs main-maintip-reference.swift.txt: exactly the
  printer change (check() prints PASS) plus the 170- block and a trailing
  blank; 402 lines as the ops note claims. The ops note's "15-line 170-
  block" is 17 lines counting the comment and blank line (immaterial wording;
  the 11 cases match).
- main-pass-printing.swift vs the v3 host main.swift: printer change plus the
  six R3 rows and EmbeddedCuePortChecks restored as real code from NOT_RUN
  print lines; assertions identical in shape.
- Product diff (1150 packet base -> returned SubtitleCueOutput.swift): ONLY
  the subStart read path added (doc + 4 code lines). It fences session and
  non-finite clock to nil and delegates to SubtitleController.activeCue.

Observation for the desk: subStart's nil/start semantics ride on
SubtitleController.activeCue, whose reset scope is the subject of the open
G1179 clarification (1ns-209..211). If that clarification changes activeCue
behavior, this row inherits the change; no action needed now.

## in2-174 (LAUNCH-sub-visibility) - consistent

EXECUTED here:
- Inner SHA256SUMS verifies OK for all five listed files.
- run-ops log: 20 PASS, 0 FAIL, FINAL pass=20 fail=0, DIGEST fnv line present;
  all four 174- rows print PASS.
- Product diff (1150 packet base -> returned PlaybackCore.swift): ONLY the
  SubtitleVisibilityStart value type added (20 lines); no existing declaration
  touched, matching the desk note.
- Test diff: only the 4-case 174 block added; existing 16 cases untouched.
- Default open is visible, matching mpv sub-visibility's default yes; the
  hidden launch is init(subtitlesVisible: false), no mpv flag involved.
  Wiring to gor's --sub-visibility flag is out of scope (gor/shell lane),
  consistent with the card's two-file limit.

NOT_RUN here (reviewer has no Swift toolchain): any build or run; the green
claims above are the ops agent's logs, re-counted, not re-executed.

## Cross-cutting

Both cards stay OPEN until the desk decides (per OPS-RUN-IN2-20261210-1640.md).
The ops run at gorav main 8f987295 covers the prerequisites both returns had
listed as NOT_RUN (main-tip tree): 170's seven R3/port rows ran there green,
174's main-tip build and run ran green. Nothing in this read contradicts the
INTEGRATE decisions recorded in the two DESK-NOTE.txt files.

Secret scan: clean. No private tree paths; module/symbol names only.
