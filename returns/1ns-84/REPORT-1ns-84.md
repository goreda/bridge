# REPORT 1ns-84 - second-reader review of in2-59 and in2-60
Status: EXECUTED (all six checks)
Swift/macOS execution: NOT_RUN (review is read-only, as scoped)

## (a) SHA256SUMS
- in2-59: 8/8 files OK, 0 failures.
- in2-60: 6/6 files OK, 0 failures.

## (b) PASS counts vs README
- in2-59: log has 58 PASS lines, README claims 58; 0 FAIL lines. Confirmed.
- in2-60: log has 72 PASS lines, README claims 72; 0 FAIL lines. Confirmed.

## (c) Equality with in2-57
- cmp in2-57/EmbeddedCuePacket.swift in2-60/EmbeddedCuePacket.swift: byte-equal.
- First 55 PASS lines of in2-60 log equal the first 55 PASS lines of in2-57 log
  (checked in both swift5 and swift6 logs). Confirmed.

## (d) in2-60 finding F1 (Text must be last in Format)
Read in2-57/EmbeddedCuePacket.swift:74-95:
- :80 guards a single line only; :82 guards 9 packet fields.
- :85-91 map values by name into the header Format order. There is NO check that
  Text is the last Format field.
- :93 requires only parser success plus one cue.
So the code does NOT refuse a Format whose Text field is not last
(EmbeddedCuePacket.swift:85-91). F1 follows: cue text containing a comma breaks
value alignment whenever Text is not last; ASSParser's maxSplits keeps only the
last field comma-safe. F1 as written in in2-60 README.md:11-16 matches the code.
VALIDATED.

## (e) in2-59 output hygiene and exit codes
- No print( call anywhere in Sources/gorav-heat-compare (grep: 0 hits). Output
  goes only through FileHandle.standardOutput.write (main.swift:16) and
  FileHandle.standardError.write (main.swift:6); main.swift:4 comment states the
  tool never prints a path or log text.
- The only interpolation in an error message is main.swift:12
  fail("cannot read \(label) log"): a label, not a path.
- Tests enforce the claim (Tests/gorav-heat-compare-tests/main.swift): :163
  injects a path plus token into a log body line; :166 checks path and token
  never appear in output text; :195 checks stdout/stderr never contain the
  directory path; :198 checks the unreadable-file error carries no path.
- Exit codes, each produced by named test cases (Tests main.swift):
  - exit 0: "equal" :57, "cooler" :62, "exactly 5 samples: enough" :82
  - exit 1: "hotter (temp)" :42, "hotter (cpu only)" :48, "hotter (both)" :53,
    "barely hotter (0.1 C)" :67, "cooler temp but hotter cpu" :71
  - exit 2: "4 cpu samples (gorav): INSUFFICIENT" :77,
    "4 temp samples (mpv): INSUFFICIENT" :81
  - exit 3: "unreadable file exits 3" :197, "unreadable mpv file" :200,
    "one argument" :202, "no arguments" :203, "three arguments" :204

## (f) Snapshot checks (snapshots/2ddfc14e)
- Diag.swift:83 (archive/gor/Sources/gor/Session/Diag.swift): the playback-cost
  writer line includes the vr=%d field, as the README states.
- capture.py:7 (archive/gor/Tests/PlaybackCost/capture.py): PATTERN goes from
  ffmpegWorkers straight to sampleEvery_s; it has NO vr= field. README finding
  confirmed (capture regex predates the vr= field).
- build.sh:2283 (archive/gor/build.sh): emit() builds the
  cpu_system_pct=/cpu_temp_c=/cpu_temp_max_c=/sample_age_s=/temp_source= prefix.
  Confirmed.

Overall: both returns verify clean. No discrepancies found.

secret scan: clean
