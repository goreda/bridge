# 1ns-238 B12 CONF-global-sub-auto: the auto-load mode as a typed value

Product work from bridge rounds 173-177 (46a520f9), packets/dia-20261211-0140/1ns-238,
rank 2 of the round-175 order list. Chained on 1ns-237 exactly as the card
requires: this product is 237's returned SubtitleAutoLoad.swift (sha256
02fbb3bdb0e6010dbf72670649cfa6b21caaad14a9e1d05157a4b4e0e2074b22) plus the 238 additions; 237's searchDirectories and
discover(forVideoPath:searchPaths:entriesByDirectory:) signatures are kept
verbatim. Base pin verified against the snapshot: files/base-SubtitleAutoLoad.swift
is byte-identical to the gorav-0c01c0c7 snapshot file, sha256
5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8.

## What the product adds

- SubtitleAutoLoadMode: String, Equatable, Sendable, CaseIterable with the raw
  values exactly "no", "exact", "fuzzy", "all", and init?(configured:) that
  returns nil for anything else (case-significant).
- SubtitleAutoLoadRefusal (.unknownMode) and parseMode, which never defaults:
  an unknown or empty value is .unknownMode(the value as given).
- candidates(mode:forVideoPath:searchPaths:entriesByDirectory:): .no returns
  empty and reads no listing; .exact keeps only exact-basename matches; .fuzzy
  is today's behaviour; .all also carries non-matching basenames with
  tag == nil, known subtitle extensions only; 237's directory order holds in
  every mode. A file-system overload candidates(mode:forVideoPath:searchPaths:)
  mirrors the 237 pair so the call site has a moded entry point.
- discover(forVideoPath:) keeps working for the .fuzzy default, unchanged.

One judgment call, flagged for the desk: the card defines
SubtitleAutoLoadRefusal "with .unknownMode(String)" but candidates takes
searchPaths, whose validation failure type is 237's SubtitleSearchPathRefusal.
To keep a configured candidates call from ever failing silently the enum
carries a second case, .badSearchPath(SubtitleSearchPathRefusal), used only
when a configured search path is refused. No test exercises it (every test
passes valid paths). If the desk wants the single-case enum, the alternatives
are a silent empty result (against the cards' never-silent rule) or a trap;
say which and it becomes a follow-up card.

## Reconciliation with the held 1ns-218 (flagged, not resolved here)

218 (AUTOLOAD-MODES, parked/held) defines the same type name
SubtitleAutoLoadMode with different semantics: its fuzzy is a CONTAINS match,
its legacy entry points default to .exact, and it chains on 203's
subFilePathsDefault/resolveSearchOrder API, which does not exist in the
0c01c0c7 base (grep-verified: zero occurrences). 238's fuzzy is today's exact
plus tagged behaviour and its default stays .fuzzy. The two cannot both land
as written: same type name, opposite defaults, different fuzzy meaning. This
return implements only 238's scope; 218 stays parked, and the conflict is the
desk's to settle before 218 is ever re-cut.

## Files

- SubtitleAutoLoad.swift      bbad8902acfa743ac94026aa2bf152cf396b0a9d9425bdf45d84980763a904cd  (product: 237's output plus the 238 additions)
- B12-tests.swift             f75f5b562449ba51b3c0ffbe3f509b9b5cb15f9ee5d807e47f0c2a248e963690  (runnable counting runner built around the packet fragment)
- base-SubtitleAutoLoad.swift 5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8  (base export)
- gor-callsite-238.diff.txt   (the mode reaching the controller's discovery call, NOT_RUN on macOS)

## Tests

The packet fragment's 12 top-level check statements run verbatim inside a
runner that adds only the harness the counting rule requires. No statement
sits in a loop, so the run must print ALL_CHECKS_PASS n=12. The product logic
was verified against the discovery checks (S8-S12) with an independent
reimplementation; every expectation reproduced, and the parse checks (S1-S7)
are direct readings of the raw values.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so SubtitleAutoLoad.swift
# module glob: SubtitleAutoLoad.swift sha256 bbad8902acfa743ac94026aa2bf152cf396b0a9d9425bdf45d84980763a904cd
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       B12-tests.swift -o .build/238-tests
LD_LIBRARY_PATH=.build ./.build/238-tests
```

Expected: ALL_CHECKS_PASS n=12, exit 0 (12 top-level check statements, none in
a loop; derived from the file before any run and not adjusted after).

## Base run (NOT_RUN here, same prerequisite)

Same rewritten test against the BASE file (5a99db1d), per the card. Predicted
red: the base has no SubtitleAutoLoadMode, no parseMode and no candidates
(zero occurrences of each, grep-verified), so the rewritten test does not
compile; the red names 'SubtitleAutoLoadMode' at the S1 check. Stated per the
base-run rule: base: does not compile, SubtitleAutoLoadMode absent from
base-SubtitleAutoLoad.swift sha256 5a99db1d. If the run is instead made
against 237's return, the same red shape holds (237 carries no mode API) and
that file's sha256 is 02fbb3bdb0e6010dbf72670649cfa6b21caaad14a9e1d05157a4b4e0e2074b22.

## LEDGER row line (row CONF-global-sub-auto)

CONF-global-sub-auto: counted run used product sha256 bbad8902acfa743ac94026aa2bf152cf396b0a9d9425bdf45d84980763a904cd, run count n=12
(predicted from the file before any run; NOT_RUN here, the ops run confirms
the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.


v2 (2026-12-10 22:54 UTC): the runner is rebuilt to the packet's
RUNNER-TEMPLATE.swift shape, now required by the updated TASK.md (enum
runner plus @main struct Main, check counts successes in passed and
failures in failed, ALL_CHECKS_PASS n=0 with exit 1 on a zero-check
green, FAILURES=n with exit 1). Assertions byte for byte, expected
count unchanged (n=10 for B11, n=12 for B12); product file unchanged.

waiting on: 1ns-238 since 2026-12-10 22:50 UTC
