# 1ns-299 - a packet that produces no cue says why, instead of looking like a packet with no cue

Block dia-20261212-0635. Module: GorAVSubtitles. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVSubtitles/EmbeddedCuePacket.swift` sha256 `11a30b20bb43e425689b0182f340f77769679afe99d75bf889d1768c5abb7195` (161 lines).

## Why this row

`EmbeddedCueDecoder.cues(payload:pts:duration:)` answers `[]` for **every** failure - a non-finite pts or duration, a zero duration, an empty packet, bytes that are not UTF-8, a packet with no cue text, a multi-line ASS event, a wrong ASS field count, a format line it cannot use, and a parser that threw - and `[]` is also the answer for a packet that simply carries no cue. The file's own doc comment says so: "Any failure ... returns []". Its consumer, `EmbeddedCueSession.swift:79`, therefore cannot tell a broken subtitle stream from an empty one: the viewer sees no subtitles either way and nothing is recorded.

## The rule this card pins

**A packet that produced no cue names the reason, and the boolean answer stays.** `cueOutcome(payload:pts:duration:)` returns `Result<[CueOutputEvent], EmbeddedCueRefusal>`; `cues` keeps its signature and returns `[]` exactly when the outcome fails, so no caller changes behaviour and the distinction is available. The acceptance set is unchanged: the same packets succeed, the same packets return nothing.

## Required surface (product-file patch, no new file)

`files/EmbeddedCuePacket.patched.swift` replaces `Sources/GorAVSubtitles/EmbeddedCuePacket.swift` (base `files/EmbeddedCuePacket.base.swift`, `11a30b20`, 161 lines; patched `79755760dc299242798bf95b1b75fe1b49cd4fdbfe33bb38bb33d4baf0fd4461`, 218 lines). It adds:

1. `public enum EmbeddedCueDecoder.EmbeddedCueRefusal: Equatable, Sendable, CustomStringConvertible` with `.nonFiniteTime(pts:duration:)`, `.nonPositiveDuration(Double)`, `.emptyPayload`, `.invalidUTF8(bytes:)`, `.noCueText`, `.formatLineNotUsable(fields:)`, `.multiLineEvent`, `.wrongFieldCount(Int)`, `.parserRefused(codec:reason:)` and `.noSingleCue(codec:)`.
2. `public func cueOutcome(payload:pts:duration:)`.
3. Private `parseResult` and `parseASSResult` that replace the `try?`-swallowing `parse`/`parseASS`: the parser's own thrown error is now carried as `.parserRefused` instead of being dropped.

## The consumer (rule 50/52)

`call site: EmbeddedCuePacket.swift:38 (consumer: `cues`, which now asks `cueOutcome`) and EmbeddedCueSession.swift:79 (the session that decoded packets and could not tell a refusal from an empty cue)`.

This is a **product-file patch**, not a new file.

## Tests

`files/CUEOUT-tests.swift` (sha256 `3a807e36be9fdf0db6a63ba81f81642711d2ae9edf93aa7c2c841763b4ecd9af`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: a valid SRT packet yields an event; a valid VTT packet yields an event; a valid ASS packet yields exactly one cue; a zero duration is named; a NaN pts is named (matched by case, because NaN is not equal to itself); an empty packet is named; invalid UTF-8 is named with its byte count; a blank packet carries no cue text; a multi-line ASS event is named; a wrong field count is named with the count it saw; and `cues` is empty exactly when `cueOutcome` fails.

## Base

**Base red by construction: at least one diagnostic** (`EmbeddedCueRefusal` and `cueOutcome` do not exist at the base). Its text is whatever the run prints. `EmbeddedCueDecoder`, `cues`, `SRTParser`, `VTTParser` and `ASSParser` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVSubtitles -I .build -L .build -lGorAVCore $XCC \
    Sources/GorAVSubtitles/*.swift -o .build/libGorAVSubtitles.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles -lGorAVCore $XCC CUEOUT-tests.swift -o .build/299-tests
LD_LIBRARY_PATH=.build ./.build/299-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=11`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
