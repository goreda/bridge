# REPORT in2-81 (defect hunt: SubtitleCueDelivery, SubtitleCueOutput, VTTParser). Findings only, nothing applied.
Bridge last read: 2026-12-08 23:47 UTC, tip 13f7c65f (round 64). Line numbers are for src/ (stage-3 files, hashes in INPUT-SHA256S.txt).

## (a) Build  EXECUTED
Linux, Swift 6.0.3, modes 6 and 5, Foundation only. Module = the 10 stage-3 files (fixed SRT/ASS parsers, VTTParser, Delivery, Output, Controller, Schedule, Plan, Track, EmbeddedCuePacket). Stubs: none. Darwin/Xcode, MetalPresenter and the real film-clock observer: NOT_RUN (not public).

## (b)(c) Probes  EXECUTED
probes81.swift: 122 rows (O 31 output, D 28 producer/consumer, V 55 VTT, E 8 end-to-end) plus a 3-row big-file mode. Outputs: out/probes-swift{6,5}.txt, out/big-n*.
Crashes: 0. Wrong results: see findings. Hangs over 5 s: 1 (F1). Swift 6 vs 5: byte-identical on all 122 rows, and on the big-file rows (timings excluded).
Covered: delivery order across seeks (D04-D17, E02), cue starting exactly at the seek target (D13, O02, O04), re-delivery after reset (O15, D06), equal-time and duplicate cues (O23, O17), empty and 1,000,000-char text (O25, O26), NaN/inf clock, cue times and delays (O08-O12, O25, O29-O31, D11), VTT settings, NOTE, no hours, BOM, CRLF/CR/mixed, missing blank lines, overlap (V09-V17), 100000-cue file (B01-B03), limit edges (V46-V49).
What held: non-finite clocks never change output state; session and generation fences; close fences for good; seek clears are returned; same-time re-sample after reset re-delivers; disappear precedes appear in a sample; BOM, CRLF, CR, tabs, no-hours stamps parse; limits trip at exact edges (65536 ok / 65537 refused; 200000 ok / 200001 refused).

## Findings, worst first
F1 MEDIUM, hang over 5 s on a 100000-cue VTT. EXECUTED (both modes).
 Input: 100000 disjoint cues (4.09 MB). Expected: load in about a second. Actual: parse 0.85 s, then controller.selectPrimary (SubtitleSchedule.init) 7.74 s (Swift 6) / 7.88 s (Swift 5). 40000 cues: 0.93 s; 10000: 0.05 s. Steady sampling afterwards is fine (1000 samples 0.33 s).
 Where: SubtitleSchedule.swift:29, the inner loop runs over every earlier cue even when nothing can overlap (same root as in2-76 B01/B07). Not one of the three named files; it gates them for big VTT.
 Proposed, NOT applied, NOT run: keep `var maxEnd = -Double.infinity` next to maxStart, update it per cue, and put `if cues[i].startSeconds < maxEnd` before line 29's loop. Disjoint files become O(n). Overlap-heavy files stay O(n^2).
F2 MEDIUM (risk, outside the three files but in the delivery path), embedded cues share one identity. EXECUTED.
 Input: two successive embedded webvtt packets via EmbeddedCueDecoder (E04). Expected: distinct identities. Actual: both (trackContentID 42, cueIndex 1), because the decoder wraps each packet in a one-cue document (EmbeddedCuePacket.swift:55 and the VTT equivalent) and copies cue.index (line 43/46). Effect, E05: B replaces A, A's late disappear arrives, the consumer clears B (identity equal, so the stale fence does not apply). SRT packets get the same index 1 by construction (line 55); ASS not checked.
 Proposed, NOT applied: give the decoder a per-packet counter and use it as cueIndex in line 46 (the decoder is a struct, so the counter must live with the caller; goreda decides where).
F3 LOW, producer and consumer diverge after a rejected batch, with no resync signal. EXECUTED (D16, D17).
 Input: reset batch lost in transport, next batch (generation 1, not reset) delivered. Actual: consume returns false, consumer keeps cue #1 at generation 0, the producer considers cue #1 shown and emits nothing more until the next transition; the late reset batch then clears and the cue stays missing. SubtitleCueDelivery.swift:73 is intentional fencing. Recovery exists (producer.advance() re-delivers), but nothing says the caller must call it when consume returns false.
 Proposed, NOT applied: a doc line on consume at :69 ("false for a batch of a newer generation means call producer.advance()"); no code change.
F4 LOW, exhaustion paths lose events silently. NOT_RUN (needs 2^64 batches; sequence is private).
 SubtitleCueDelivery.swift:31 and :40/:44: output state is already advanced (sample, reset, close) when batch() returns nil at :48, so the clear or appear is dropped and never re-emitted. D28 (EXECUTED): a batch with sequence UInt64.max is accepted and then every later batch is refused (:73), so one forged or corrupt batch wedges the consumer for the session.
 Proposed, NOT applied: refuse batch.sequence == UInt64.max at :73, `batch.sequence > sequence, batch.sequence < UInt64.max`.
F5 LOW, Counters.resets counts every reset(), doc says only resets that emitted clears. EXECUTED (O13, O14: resets 1 then 2 with nothing active). SubtitleCueOutput.swift:30 comment vs :51. Proposed, NOT applied: move `counters.resets += 1` into `if !events.isEmpty`, or fix the comment.
F6 LOW (latent), duplicate cue indices in one track make adjacent cues indistinguishable. EXECUTED with a HAND-BUILT track (O17: crossing 5.0 emits nothing, so cue a stays shown while b is active). None of SRT, ASS, VTT parsers emits duplicates (running counters), so this only bites F2-style callers.
F7 POLICY, VTTParser is stricter than the WebVTT spec by design (documented in the file header). EXECUTED: unknown setting refuses the whole file (V10), a missing blank line between cues or after the header refuses (V15, V16), a text-only block or a block starting with an NOTE-like word such as NOTEİ refuses (V26), 1-digit hours refuse (V04). Real-world files with any of these load as an error, not as partial cues. Whether to relax is a goreda decision; default unchanged. Minor leniencies, not defects: leading space before the timing line is accepted (V52), 10-digit hours are accepted (V34, 3.6e13 s).

## Does SubtitleTrack.load route .vtt (in2-76 F9)? Yes, it should.
Evidence EXECUTED: load rejects a valid .vtt with unknownFormat (E03; SubtitleTrack.swift:44). VTTParser handled 55 VTT probes with no crash and no mode difference. EmbeddedCuePacket already uses it. A BOM file read the way load reads files keeps U+FEFF and VTTParser strips it (E08, Linux; Darwin NOT_RUN). Proposed, NOT applied: add "vtt" at :44 and a branch like the srt one at :48 with format "vtt", `try VTTParser.parseThrowing(text)`. Caveats: Track has no field for cue identifiers, settings or regions (VTTParser.Document.cueInfo/regions would be dropped), the thrown error is VTTError, not LoadError (same as SRT); F1 applies to large files; the Track.format doc comment says "srt" or "ass" and needs a word.

## Judgment calls
- F2 is outside the three named files; reported because it decides whether the Consumer's stale fence works for embedded streams.
- Hand-built tracks (O17, O25) are INVENTED inputs, labeled in the probe text.
- Proposed one-liners are untested.

## NOT_RUN
Darwin, MetalPresenter, real clock observer, 2^64 exhaustion, any ASS/SRT behaviour beyond what the decoder probes touch.
Files: probes81.swift (whole), out/*, src/, INPUT-SHA256S.txt, SHA256SUMS.
