# 1ns-269 registry-retained: the lifetime registry's five counts as a typed reading, with no absence case

Product work from bridge rounds 287-288, packets/dia-20261211-1450/1ns-269
(active packet re-verified at origin/main ee53511a, read at cut time per
rule 33; reachable from origin/main via merge-base --is-ancestor). Row
milestone M1, assigned to this lane by the lab coordinator; 1ns-268 is
core's and is not touched here. Base pin gorav 1351be55, PRISTINE - this
card chains on no other card's return. One new file and nothing else, as
the card orders: LifetimeRegistry.swift is reference only and is NOT
edited. The packet's base copy files/LifetimeRegistry.swift
(sha256 e1845d11) re-verified byte-identical to the closure's own file at
snapshots/main-bytes/gorav-1351be55-modules (snapshot d99339ca), and the
packet's SYMBOL-ABSENCE.txt zero-hit grep (registryRetainedCounts,
RegistryRetainedCounts, RegistryRetainedRefusal) re-run here over the
146-file closure at 1351be55: 0 hits. Anchor lines verified in the file
itself: public init(testSeedNextID:) at :144, debugCounts() at :333 (the
architect table's :325 is the recorded drift, BACKLOG-1NS.md round 277),
state at :344-350 carrying the five-tuple (active, pending, faults,
tombstones, retainedObjects). PlaybackRegistry is public final, state and
the test-seed init are public, so a test in a separate module builds a
live registry with no visibility change. No held Photon/Grain file was
read or used.

## The rule this card pins: there is no absence case

Every other reading on this surface has an .unavailable because it reads a
property that may not have been published. The registry is process-wide
and always exists, so this type has NO .unavailable: a fresh registry is
.success with five zeros - exactly what a healthy process looks like - and
never an absence. The one refusal is a count below zero, which a registry
cannot produce; it names the first offending field in declaration order
(active, pending, faults, tombstones, retainedObjects) so the refusal is
deterministic.

## What the product adds (new file RegistryRetainedCounts.swift)

- RegistryRetainedCounts: public struct, Equatable, Sendable, exactly five
  Int members (active, pending, faults, tombstones, retainedObjects) with
  a public memberwise initialiser.
- RegistryRetainedRefusal: public enum, Error, Equatable, Sendable,
  CustomStringConvertible, exactly one case .negativeCount(field:count:);
  description names the field and the count in the module's refusal style
  ("tombstones: negative count: -9").
- registryRetainedCounts(_:) over the five-tuple: any count below zero is
  refused naming the first offending field in declaration order; otherwise
  .success carrying all five counts EXACTLY - faults and tombstones never
  summed, retainedObjects never folded into active.
- registryRetainedCounts(of:) over a live PlaybackRegistry: the registry's
  own state passed through the same function. One path, so the two entry
  points cannot disagree (S7 pins the agreement).
- All twelve check expectations reproduced with an independent review of
  the runner, including S1 (a live registry reads five zeros as a
  success), S6 (declaration order decides), S8 (Int.max carried without
  clamping), S9 (faults and tombstones apart) and S12 (description names
  field and count).
- No visibility change, no registration, no shell code; publishing the
  reading is out of scope per the card and is not claimed.

## Files

- RegistryRetainedCounts.swift   6520f4b791c7cf1a2e7726df287dcb0fbf71eaa0ce89c95a0b87f971d07223df  (product, new)
- REGISTRY-tests.swift           af63ae2ca421031a62cf3e0753d84564525b27e0279e4a041f4a05b2ccb98de6  (runner, the packet's own file carried fully verbatim, @main included)
- base-LifetimeRegistry.swift    e1845d11d671ff83daa627a499c3db6294c35bd7d2fbaca1cf0641ef4d5d575d  (base export, reference only, NOT edited; byte-identical to the packet copy and the closure's own file)

## Tests

The packet's own counting runner (enum REGISTRYRunner, template shape,
@main struct Main already included in the packet) is carried byte for
byte. 12 top-level check statements (S1-S12), no loop, so the run must
print ALL_CHECKS_PASS n=12; a zero-check green exits 1 by the runner's own
guard.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
# with RegistryRetainedCounts.swift sha256 6520f4b791c7cf1a2e7726df287dcb0fbf71eaa0ce89c95a0b87f971d07223df inside the module glob,
# against the 146-file dependency closure at 1351be55 (snapshot d99339ca)
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       REGISTRY-tests.swift -o .build/269-tests
LD_LIBRARY_PATH=.build ./.build/269-tests
```

Expected: ALL_CHECKS_PASS n=12, exit 0. The count 12 is derived from the
file before any run and is not adjusted after; it is the predicted count,
kept separate from any observed run. Native lab status: NOT_RUN.

## Base run (NOT_RUN here, same prerequisite)

Same runner against the 146-file dependency closure at 1351be55, pristine:
LifetimeRegistry.swift exactly as the base export (sha e1845d11) and this
card's new file absent.

Predicted red, per rule 39: cannot find 'registryRetainedCounts' in scope
at every call site (S1-S12; S7 and S11 each call it twice), cannot find
'RegistryRetainedCounts' in scope where the tests construct it (S1-S6,
S8-S10), and cannot find 'RegistryRetainedRefusal' in scope at S12.
PlaybackRegistry and state EXIST at the base and must not appear as
missing - if they do, the base was built wrong, not the card. A base run
that never links has no exit code: record a compile-time red with zero
checks executed, not a failing check.

## gor call-site and publication

gor call-site NOT_RUN on macOS, as the card marks it; not faked.
Publishing the reading into the session surface is out of scope per the
card and is not claimed.

## LEDGER row line (row registry-retained / OBS-P03)

registry-retained (OBS-P03): product sha256 6520f4b791c7cf1a2e7726df287dcb0fbf71eaa0ce89c95a0b87f971d07223df,
run count n=12 (predicted from the file before any run; NOT_RUN here, the
ops run confirms the observed count). Scope delivered: typed reading and
tests only - publication and the gor call site are excluded by the card,
not delivered and not claimed. Linux source scope only, NOT complete
capability.

Credential scan: 0 hits in the product file and the runner. The word
"token" appears 40 times, ALL of them in the base export
base-LifetimeRegistry.swift's own domain vocabulary (RegistrationToken is
the product's capability type) - no credential; the hits are recorded with
their direction instead of calling the scan clean, as the desk does. This
README stays outside the scanned glob so documenting the scan does not
trip it.

waiting on: 1ns-269 since 2026-12-11 11:52 UTC.
