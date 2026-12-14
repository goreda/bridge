# 1ns-321 - multi-audio: the first stream is the default, every other stream stays selectable, and a two-audio fixture proves the pipeline carries both

**Acceptance, one sentence:** given a source with two audio streams, the plan names exactly one stream as current - the one the container marks default, otherwise the lowest index - returns the whole inventory with that one marked so every other stream is selectable by index and by language, refuses a selection that names a stream the source does not carry, and the two-stream fixture in this packet plays the selected stream while the other stays listed; a plan that hard-codes one stream, or that reports the pick without the inventory, goes red.

## What exists at the base, measured

`Sources/GorAVPlaybackCore/AudioTrackPlan.swift`, **165 lines** as read 2026-12-14 18:21 +03 through the API (the extractor appends one newline, so no file digest is claimed for the product copy; the packet copy's digest is below). It carries `AudioTrackInfo` (index, language, title, isDefault), `AudioTrackSelector` (`.auto`, `.index`, `.language`), `AudioTrackSelection`, `AudioTrackRefusal` (`noAudioTracks`, `requestedIndexAbsent`, `requestedLanguageAbsent`, `duplicateIndex`), and `AudioTrackPlan.select`, `.selectPreferred`, `.current`. `.auto` already prefers `isDefault` and falls back to the lowest index.

**What is missing is the inventory, not the pick.** The plan answers "which one". Nothing answers "all of them, with the current one marked", so a menu cannot offer the others without re-deriving the rule, and two call sites can disagree about which stream is playing.

## The fixture travels with this card

`files/base-gorav-audio-track-fixture.sh`, **42 lines**, sha256 `eaa72da9029d8d9086cff20695bae6756cfac6ef4571bc5229e86a57346f480f`. It builds one video stream, stream-copied so the pixels are untouched, plus two audio streams where the **second** carries the container's default disposition: stream 1 vorbis mono 22050 Hz 440 Hz default=0, stream 2 aac stereo 44100 Hz 880 Hz default=1. Pass it any small H.264 video you already have as the source; it does not need the owner's k3 fixture, only a file it can stream-copy.

## Acceptance, stated so it can go red

1. An inventory read returns every stream in index order with exactly one marked current, and the marked stream equals what `select(_:from:)` returns for the same selector. Two call sites, one answer.
2. A selector naming an absent index or an absent language is refused with the existing refusal cases, not answered with an empty or one-element inventory.
3. On the two-stream fixture the default resolves to the stream carrying the default disposition, and the other stream is still returned as selectable by index and by language.
4. A plan that returns the same stream for both `.auto` and `.index(<the other>)` on the fixture is red.

## Return

Your new file or files, and one run line: `toolchain:`, the command that produced it, `result: ALL_CHECKS_PASS n=<your count>`, and a `file:` line for each file you mean to ship. If the fixture cannot be built on your host - no ffmpeg, or no video to stream-copy - say that in one line and return the inventory checks without it; the fixture case is then `NOT_RUN` with the reason, not silently dropped.

## Files

```
basefile: 902ec2005022d09f2aee623488280cf41f62005ae2cdff28b3c6d8869c827f00 base-AudioTrackPlan.swift        (165 lines, the pinned base)
basefile: eaa72da9029d8d9086cff20695bae6756cfac6ef4571bc5229e86a57346f480f base-gorav-audio-track-fixture.sh (42 lines, the two-audio fixture builder)
```
