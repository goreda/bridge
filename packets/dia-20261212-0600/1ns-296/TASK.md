# 1ns-296 - a live-control hold is a named kind, not only a sentence

Block dia-20261212-0600. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/LiveControlActuator.swift` sha256 `aeb444e8423792f5372e3c850f400588271f5f9816c4ee23affbfc91aab5c9bc` (264 lines).

## Why this row

The actuator records a hold as a sentence in `reason: String?` from eleven sites - `"invalid-profile"`, `"document"`, `"repeated-profile"`, `"unqualified"` twice, `"observation-gap"`, `"invalid-target"`, `"invalid-clock"`, `"callback-gap"`, `"stale"`, `"invalid-actuator"` - plus `"settlement-unresolved"`, which is assigned straight to `reason` without going through `hold`. A consumer that wants to react to a hold has to compare strings, and after 1ns-294 the unqualified sentence also carries a fault list, so the sentence is no longer a stable key at all.

## The rule this card pins

**A hold is a value with a name, and its sentence is that value's word.** `LiveControlHold` carries the eleven kinds, each raw value byte-identical to the sentence the actuator already records, so nothing that reads the sentence changes; `hold(_:_:)` now takes the kind, `reason` and `holdKind` are set together, and `diagnostics()` returns both. The kind is **not sticky**: wherever the actuator clears `reason` it clears `holdKind` in the same statement.

**One behaviour note, and it is a property of the existing code, not a change:** a document change holds and then reaches `.ready` in the same call, so that hold is transient by design; the card pins that in its test rather than claiming the kind survives.

## Required surface (product-file patch, no new file)

`files/LiveControlActuator.patched.swift` replaces `Sources/GorAVPlaybackCore/LiveControlActuator.swift` (base `files/LiveControlActuator.base.swift`, `aeb444e8`, 264 lines; patched `6f97cef4d670712f9dd286e99f37471d5ce555c185a1774693fffb91f6f9b2a5`, 288 lines). It adds:

1. `public enum LiveControlHold: String, Equatable, Sendable` with the eleven kinds.
2. `public private(set) var holdKind: LiveControlHold?` on the actuator, and `public var holdKind: LiveControlHold? = nil` on `LiveControlDecision`.
3. `hold(_ why: String, _ kind: LiveControlHold)`, with all eleven call sites passing their kind, and `holdKind` cleared wherever `reason` is cleared.

## The consumer (rule 50/52)

`call site: LiveControlActuator.swift:130 (producer: `hold`, which now records the kind) and :139 (consumer: `diagnostics()`, which returns it in the decision)`; the decision is what `observe` and `tick` return to the caller.

This is a **product-file patch**, not a new file.

## Tests

`files/HOLDKIND-tests.swift` (sha256 `38ba4079ff857756c992fb90149c9c267b644c08dd2e8d2c5c8b053abb49ba00`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: an invalid profile is its own kind and its sentence is unchanged; a document change resets and reads ready; a repeated profile is its own kind; an unqualified config is its own kind and its sentence still names the fault; a non-finite clock is its own kind; the decision carries the kind beside the sentence; a fresh actuator holds nothing; the vocabulary has eleven kinds; each kind's raw value is a recorded word; the settlement hold has its own word; the kind is not sticky.

## Base

**Base red by construction: at least one diagnostic** (`LiveControlHold` and `holdKind` do not exist at the base). Its text is whatever the run prints. `LiveControlActuator`, `LiveControlDecision`, `hold` and `diagnostics` exist at the base and must not appear as missing.

## Run

The module has subdirectories (`Sources/GorAVPlaybackCore/CaptureStats/`), so the module build must reach them (desk rule 55).

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVNativeProbeKit -lGorAVCore $XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/*/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC HOLDKIND-tests.swift -o .build/296-tests
LD_LIBRARY_PATH=.build ./.build/296-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=11`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
