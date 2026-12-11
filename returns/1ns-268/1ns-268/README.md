# 1ns-268: Audio ring drop counts (OBS-P02)

M1, round 287, packet dia-20261211-1448, verified active at ee53511a. Base is pristine gorav 1351be55, not another card's return. The packet's base manifest verified 3/3. `base-SPSC.swift` matches the packet and the pinned closure at SHA-256 fcba3646ae6ce3430069c5153f26e3653d9692b97f1be61c7353b4f04919415a. The new reader names were absent in the closure.

- `SPSC.swift`: one public initializer, 28 additions and zero removals. It takes and assigns the thirteen existing fields in declaration order without defaults. No field, snapshot, ring or counter behavior changes.
- `AudioRingDropsReading.swift`: nil maps to `.unavailable`; a receipt with four zero counts maps to `.counts` with those zeros. Counts are carried without mixing frames, bytes, partial tails or underruns. The sticky latch is not a count. The inconsistency check uses `droppedFrames > droppedBytes / bytesPerFrame`, equivalent to the specified multiplication bound without overflow.
- `AUDIORING-tests.swift`: packet runner unchanged, including `@main`. S1-S12 are twelve top-level checks on the pass path. A zero-check run exits 1.

## Verification

EXECUTED: base manifest, byte comparisons, initializer diff, runner count, and independent Python model checks for all twelve expectations and arithmetic boundary cases. Those checks are not a Swift run.

NOT_RUN: card and base builds and runs. No Swift toolchain available here. Use Linux Swift 6.0.3 on the 146-file closure (snapshot d99339ca). For the card, replace `SPSC.swift` with the returned file and add `AudioRingDropsReading.swift` to `Sources/GorAVPlaybackCore`. Build the whole module glob with its pinned dependency closure:

```sh
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       AUDIORING-tests.swift -o .build/268-tests
LD_LIBRARY_PATH=.build ./.build/268-tests
```

Predicted card output: `ALL_CHECKS_PASS n=12`, exit 0. Not observed. For the base leg, rebuild from pristine 1351be55 with the base SPSC.swift and no new reading file. Expected compile-time red: missing `audioRingDrops` and inaccessible `PCMRingReceipt` initializer in the fixture helper. The comparison expressions use inferred cases; the exact compiler diagnostics, including whether any new reading type is named, are unobserved. Existing receipt and ring symbols must not be missing. No base binary is expected.

Session publication is out of scope. macOS gor call site: NOT_RUN. No integration or acceptance claimed.

LEDGER OBS-P02: SPSC.swift SHA-256 4a54b42a8f12a5c4e7a890bc6987e584f22b2002940d17bc3b673a7fde8a737a; AudioRingDropsReading.swift SHA-256 59701aed22e5214c905e348cedbac5b0c20fc210490b7d26270d563766154cc8; expected n=12, Swift NOT_RUN, ops result pending.

Credential scan: clean.
