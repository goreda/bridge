# 1ns-308 - a persisted manual look that cannot be read says why, instead of falling to the default

**Acceptance, one sentence:** when the stored manual look cannot be read back, the answer names the condition - wrong schema, truncated write, empty value, extra lines, trailing characters, a non-finite number, a value outside the range - so the user's own look is not silently replaced by the default.

Block dia-20261212-0800. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/PhotonAdmission.swift` sha256 `d2b814639d359754765eea98ef36326b98d5dbf589bd2778f94737b85b9756f0` (434 lines). No landed card has touched this file.

## Why this row

`PhotonAdmission.decodeLook(_:)` (`:417`) is the read side of the manual look the user sets and the app persists at `~~state/gor_look_manual_v2.txt`. It answers `Double?` and collapses eight conditions into one `nil`: the file carries another schema, the write was truncated, the value line is empty, it holds more than one line, `strtod` stopped before the end of the line (so `1.5x` is accepted as `1.5` today - the one case that is not a refusal but a silent misread), the number is NaN or infinite, or it is outside the accepted range.

What the owner sees: the colour/gamma dial he set comes back at the default after a restart, the state file is right there, and nothing says whether it was the schema, a half-written file, or a value the codec refused.

**Wiring (rule 58):** `reachable but not wired by gor; consumer is the persistence path` - no caller in the 146-file closure; the IO adapter that persists and reports failures is outside it.

## The surface

`files/PhotonAdmission.patched.swift` replaces `Sources/GorAVPlaybackCore/PhotonAdmission.swift` (base `files/PhotonAdmission.base.swift`, sha256 `d2b81463…`, 434 lines; patched sha256 `4e6452ce6e1eed1384cdc55a08c9489e4621ab79f3253b57687ad23c32e3c75c`, 478 lines). It adds:

1. `public enum PhotonAdmission.LookDecodeRefusal: Equatable, Sendable, CustomStringConvertible` with `.wrongSchema(expected:)`, `.notTerminated`, `.emptyBody`, `.extraLines`, `.trailingGarbage(String)`, `.nonFinite(Double)`, `.outOfRange(Double)`;
2. `public static func decodeLookOutcome(_:) -> Result<Double, LookDecodeRefusal>` - same checks, same order, same acceptance;
3. `decodeLook(_:)` kept with its exact signature, one line: a value only when the named form succeeds.

`encodeLook` is untouched.

## Refusal -> condition

```
wrongSchema(expected:)  the text does not start with schema + newline
notTerminated           the text does not end with a newline (a truncated write)
emptyBody               the value line is empty
extraLines              the value line holds a newline
trailingGarbage(String) strtod stopped before the end of the line ("1.5x")
nonFinite(Double)       the number is NaN or infinite
outOfRange(Double)      value <= Limits.lookMin (0.0) or value >= Limits.lookMax (100.0)
```
Every arm is constructible from a string, so all seven are tested; none is marked unconstructible.

## Tooling, in the same commit

`tools/check-signature-labels.py` was fixed last round; this round's packet files are written with the body normalised to exactly one trailing newline (`rstrip("\n") + "\n"`), because 1ns-307's two `.swift` files landed with a blank line after the last line and `git apply` warned about it on every later patch. The landed 307 copies are left as they are - recorded, not rewritten. Rule 59 gains the sentence: the packet writer's output must not carry its own warning into the landed tip.

## Tests

`files/LOOK-tests.swift` (sha256 `8f94f9b4c738c90c58362a7222c8769b495ca64f390218f32977f557a6459e5a`), **twelve** checks executed, `ALL_CHECKS_PASS n=12`: a written value reads back to the same number; another schema is refused by name; a truncated write is refused; an empty value line is refused; a second line is refused; trailing characters are named; a non-finite value is named; a value at the ceiling is refused as out of range; the optional answer is nil exactly when the named form fails (eight inputs); just below the ceiling is accepted and the ceiling is not; an empty file is a schema refusal; and the seven refusals are seven different answers.

## Base

**Base red by construction: at least one diagnostic** (`LookDecodeRefusal` and `decodeLookOutcome` do not exist at the base). Its text is whatever the run prints. `PhotonAdmission`, `decodeLook`, `encodeLook`, `schema` and `Limits` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVCore \$XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/CaptureStats/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVCore \$XCC LOOK-tests.swift -o .build/308-tests
LD_LIBRARY_PATH=.build ./.build/308-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=12`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
