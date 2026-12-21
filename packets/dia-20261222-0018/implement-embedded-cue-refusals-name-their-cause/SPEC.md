# implement-embedded-cue-refusals-name-their-cause

Project: gorav. Kind: implement.
Base: gorav 1351be55
File: `Sources/GorAVSubtitles/EmbeddedCuePacket.swift`, 161 lines, 8,806 bytes, sha256 `11a30b20bb43e425689b0182f340f77769679afe99d75bf889d1768c5abb7195`.

One claim: `parseASS` names each refusal, and a caller can tell them apart. Today the function answers `[SubtitleCue]?`
and four different refusals are the same `nil` (`:82` no events-format fields, `:84` the Text column is missing,
duplicated or not last, `:86` the payload holds more than one line, `:88` the field count does not match). The synthetic
document's own parser refusal at `:101` is a fifth `nil` the same type hides.

The change:

- `ASSRefusal` names the five sites: `noEventsFormat`, `textColumnNotLastOrRepeated`, `multiLinePayload`,
  `fieldCountMismatch`, `syntheticDocumentRefused`.
- `parseASS` answers `Result<[SubtitleCue], ASSRefusal>`, one `.failure(.case)` per site.
- `assRefusal(payload:)` answers the refusal a payload would produce, so a caller can tell them apart without parsing.
- `cues(payload:pts:duration:)` keeps its shipped behaviour: a refusal still yields `[]`, and the header, `compactText`,
  the synthetic document and the timing rewrite are unchanged.

The tests the card owes, seven checks in `files/witness/main.swift`: each of the four payload refusals answers its own
case, a well-formed packet answers `nil` from `assRefusal` and one cue from `cues`, and every refusal still answers an
empty list from the public entry point.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - 6 checks, the carried slice pinned, red on the added group and green on the preserved group, the candidate green on both, and each arm red on its own group only; the lab's patch lands with its own seven-check witness and one LEDGER row; the DISPATCH `packet_commit` field is filled by the commit that carries these bytes, not by the card's cutter.
