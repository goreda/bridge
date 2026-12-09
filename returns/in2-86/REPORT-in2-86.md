# in2-86 report: in2-84 packet counter applied to EmbeddedCuePacket.swift
Bridge last read: 01:58 UTC Dec 9 (tip 3b3b41bb, round 66). Toolchain: Swift 6.0.3, built with -swift-version 6 and 5.
Base: returns/in2-67/EmbeddedCuePacket.swift (sha256 17edb286...), cmp-equal to the in2-77 s3 stage file. One stage: s3 plus this file.

## (a) Patch (FIXES.diff, 44 lines, before/ and after/ are whole files)
- `cues(payload:pts:duration:index: Int = 1)` is non-mutating. Without `index` it behaves as before (index 1).
- New `identityCounter` (private(set), default 0) lives on the EmbeddedCueDecoder INSTANCE.
- New `mutating decode(payload:pts:duration:)` calls cues with counter+1 and bumps the counter (&+) only if the packet yielded an event. Failed packets use no index.
- Resets: a new decoder (new track or session, trackContentID is a let) starts at 0. `resetIdentityCounter()` exists but nothing calls it.
- JUDGMENT CALL: my recommendation is NOT to reset on seek. Without reset, ids stay unique across a seek (row 12 stays protected). Default is no reset; whoever owns the decoder lifecycle decides. Both behaviours are tested.
- Forward and reverse patch checked with cmp: FWD_OK, REV_OK.

## (b) Rows rerun (out/probes-{before,after}-s{6,5}.txt; Swift 6 and 5 outputs identical per side)
EXECUTED. Consumer = SubtitleCueConsumer fed in-order batches. Before = old API, after = decode().
| row | srt/ass/vtt before | after |
| 06 A, B replaces A, late expiry for A | final nothing (wrong) | final 'bravo' (right) |
| 09 same text at 1 and 5, expiry of first | final nothing (wrong) | final 'alpha' (right) |
| 10 same start, same slot | final 'line-two' | final 'line-two', UNCHANGED |
| 12a seek, re-decode, stale expiry of pre-seek copy | final nothing (wrong) | final 'alpha' (right) |
| 12b counter reset on seek (new probe) | n/a | final nothing: ids repeat, row 12 hole is back |
| 1000 packets, distinct cueIndex | 1 of 1000 | 1000 of 1000 |
Rows whose output changes: 06, 09, 12a, 1000, for all three codecs (3 rows x 3 codecs = 9 outputs, plus the 1000-packet count x 3). Row 10 does not change: it is a slot rule (two cues, one slot, same start), not identity. in2-84 said so; confirmed here.

## (c) Tests (tests86.swift, patched module only)
Swift 6: 54 PASS 0 FAIL. Swift 5: 54 PASS 0 FAIL (18 checks x 3 codecs): second packet after an end, same text twice, disappear for the first while the second shows, seek without reset, reset then index 1 again, empty and NaN packets use no index, two decoders independent, old API unchanged, explicit index, cue content unchanged, 1000 packets, secondary slot.
Issuer tests in2-67 (158 checks): before 158 PASS, after 158 PASS, Swift 6 and 5. Not edited.

## (d) What a consumer keyed on CueIdentity sees
Events per row, before -> after (+ appear, - disappear, id = (track,index)):
- 06: +(42,1)alpha +(42,1)bravo -(42,1) -> +(42,1)alpha +(42,2)bravo -(42,1). Before the late - hid bravo. After, it is ignored.
- 09: +(42,1) +(42,1) -(42,1) -> +(42,1) +(42,2) -(42,1). After: second alpha stays.
- 10: +(42,1) +(42,1) -> +(42,1) +(42,2). Shown cue same as before (line-two).
- 12a: +(42,1) -(42,1) +(42,1) -(42,1) -> +(42,1) -(42,1) +(42,2) -(42,1). Stale - no longer hides the re-decoded cue.
- 12b (reset): identical to before, ids repeat.

## (e) Scope
- Only the caller that decodes with decode() gets the fix. Anything still calling cues(...) without index keeps identity (track,1). The call site needs to move to decode(); I could not check call sites.
- Session code is NOT public and NOT covered. Nothing here shows how the session decodes packets, resets on seek, or feeds batches. The consumer was my own SubtitleCueConsumer use, with batch order and generation numbers I chose (INVENTED sequences).
- Linux build only. Darwin/Mac builds and tests: NOT_RUN.
- Counter wraps with &+ at Int.max (not tested, 2^63 packets).
