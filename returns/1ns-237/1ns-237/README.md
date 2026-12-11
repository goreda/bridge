# 1ns-237 B11 CONF-global-sub-file-paths: the configured sidecar search path order

Product work from bridge rounds 173-177 (46a520f9), packets/dia-20261211-0140/1ns-237,
rank 1 of the round-175 order list. Base pin verified against the snapshot:
files/base-SubtitleAutoLoad.swift is byte-identical to
snapshots/main-bytes/gorav-0c01c0c7/Sources/GorAVSubtitles/SubtitleAutoLoad.swift,
sha256 5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8
(FILES.tsv: 4162 bytes, git blob sha1 3b35314369d27261985c06f4e94635829fa0d1a9).

## What the product does

SubtitleAutoLoad.swift gains the configured search-path list on the discovery
seam: SubtitleSearchPathRefusal (.notADirectoryName), searchDirectories
(video's own directory first, then each configured entry as a subdirectory in
configured order, duplicates collapsing to the first occurrence, the four
refusals), the pure discover(forVideoPath:searchPaths:entriesByDirectory:)
(directory order, exact-before-tagged inside a directory, an absent listing is
not an error, an empty result is a fact), and a file-system overload
discover(forVideoPath:searchPaths:) that collects listings with the unchanged
symlink rule. The existing discover(forVideoPath:) keeps its signature and its
empty-list behaviour as a thin wrapper. Extension set, ssa-to-ass
normalisation, the 8-hop symlink rule and candidate identity are unchanged.
No behaviour change when sub-file-paths is empty, which is the default today.

One judgment call, flagged: the card's Done-means names the call site as
discover(forVideoPath:searchPaths:), so the file-system overload exists
alongside the pure function the card specifies; it is additive and the pure
function carries the tested behaviour.

## Files

- SubtitleAutoLoad.swift      02fbb3bdb0e6010dbf72670649cfa6b21caaad14a9e1d05157a4b4e0e2074b22  (product)
- B11-tests.swift             9398d5af4450d5a5965c783569954ea9304529bc84fc120d6322d22aeec66a1e  (runnable counting runner built around the packet fragment)
- base-SubtitleAutoLoad.swift 5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8  (base export)
- gor-callsite-237.diff.txt   (the controller's discovery call becomes discover(forVideoPath:searchPaths:), NOT_RUN on macOS)

## Tests

The packet fragment's 10 top-level check statements run verbatim inside a
runner that adds only the harness the counting rule requires (import, @main,
counting helper, count printed, exit codes). No statement sits in a loop, so
the run must print ALL_CHECKS_PASS n=10. The product logic was verified
against all ten check expectations with an independent reimplementation of the
path and matching rules; every expectation reproduced.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so SubtitleAutoLoad.swift
# module glob: SubtitleAutoLoad.swift sha256 02fbb3bdb0e6010dbf72670649cfa6b21caaad14a9e1d05157a4b4e0e2074b22
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       B11-tests.swift -o .build/237-tests
LD_LIBRARY_PATH=.build ./.build/237-tests
```

Expected: ALL_CHECKS_PASS n=10, exit 0 (10 top-level check statements, none in
a loop; derived from the file before any run and not adjusted after).

## Base run (NOT_RUN here, same prerequisite)

Same rewritten test, module built from base-SubtitleAutoLoad.swift sha256
5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8.

Predicted red: the base has no searchDirectories and no
discover(forVideoPath:searchPaths:entriesByDirectory:) (zero occurrences of
either name in the base, grep-verified), so the rewritten test does not
compile; the red names type 'SubtitleAutoLoad' has no member 'searchDirectories'
at the S1 check. Stated per the base-run rule: base: does not compile,
searchDirectories absent from base-SubtitleAutoLoad.swift sha256 5a99db1d.
No base test file is run against the base product; that green proves nothing.

## LEDGER row line (row CONF-global-sub-file-paths)

CONF-global-sub-file-paths: counted run used product sha256 02fbb3bdb0e6010dbf72670649cfa6b21caaad14a9e1d05157a4b4e0e2074b22, run count
n=10 (predicted from the file before any run; NOT_RUN here, the ops run
confirms the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.


v2 (2026-12-10 22:54 UTC): the runner is rebuilt to the packet's
RUNNER-TEMPLATE.swift shape, now required by the updated TASK.md (enum
runner plus @main struct Main, check counts successes in passed and
failures in failed, ALL_CHECKS_PASS n=0 with exit 1 on a zero-check
green, FAILURES=n with exit 1). Assertions byte for byte, expected
count unchanged (n=10 for B11, n=12 for B12); product file unchanged.

waiting on: 1ns-237 since 2026-12-10 22:50 UTC
