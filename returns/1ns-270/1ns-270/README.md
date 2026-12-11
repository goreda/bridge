# 1ns-270: Seek preroll skipped (OBS-P01)

M1, round 289, packet dia-20261211-1452. Tested source pin for the ops legs is pristine gorav 1351be55 (146-file closure, snapshot d99339ca), not a previous return. The packet's three hashes and byte identity of its reference ObservationSurface.swift to the pinned closure were checked. The base export is reference only and is not a source replacement. The existing mpv namespace remains at twenty cases; the product namespace has one case, with no overlap in raw names.

The shell reference is outside the module build: `GorAVEmbeddedSession.swift` at export commit 1d2a6579, SHA-256 813693cca26906dea2bfd782fef1c3a1493e696c62a312d3f1f2dd9837e80e82. The optional field is at line 221 and reads from the optional decoder at line 2440. No edits to the shell or to ObservationSurface.swift.

The new reader returns `.noDecoder` for nil, `.skipped(value)` for a nonnegative count (including zero and Int.max), and a refusal carrying the original count when negative. The packet runner is unchanged, including its entry point and zero-check failure guard.

EXECUTED: base checks, reader-name absence check, runner count and independent model/static checks. Swift build and run, both card and base: NOT_RUN here. On Linux Swift 6.0.3, add ProductSurfaceReading.swift only in the card tree and use the whole module glob with its pinned closure:

```sh
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       PREROLL-tests.swift -o .build/270-tests
LD_LIBRARY_PATH=.build ./.build/270-tests
```

Expected card result: `ALL_CHECKS_PASS n=12`, exit 0. Twelve pass-path checks counted before any run; no Swift result observed. Expected base red on rebuilding without the new file: missing `seekPrerollSkippedReading` where called, `ProductSurfaceProperty` at S6-S8 and `SeekPrerollSkippedRefusal` at S12. Success results use inferred cases; exact diagnostics are unobserved. `ObservationProperty` already exists and must not be missing.

macOS gor call site: NOT_RUN. Session publication and integration are outside this card and not claimed.

LEDGER OBS-P01: ProductSurfaceReading.swift (digest in SHA256SUMS), expected n=12, Swift NOT_RUN, ops result pending.

Credential scan: clean. Pattern matches in the unchanged reference export refer to observation registration handles, not credentials.
