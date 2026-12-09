# in2-140 return: SeekTarget.resolve (in2-54) wired into the gorav seek path

Bridge last read: 2026-12-09 21:48 UTC (tip 03aae2ac). Lab in2. Patches only, no product file edited in place.

## Base tip (flag)
Card names gorav main 81400b46, not on the bridge. Used snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (commit d323efd5, newest full public tree). Line numbers are against it; re-base if 81400b46 moved these files.

## Call site (finding)
The public tree has NO place that computes current + delta. Every seek entry takes an absolute target: GorAVEmbeddedSession.seek(toSeconds:) (Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift:990), FFmpegSoftwareDecoder.seek(toSeconds:) (:2474), L3AVCoordinator.seekBoth(toSeconds:) (:90). A grep for relative seek / skip / step / "position + delta" in Sources finds none (ChapterNavigation is chapter-index based, not delta). So the relative rule had no caller because no relative entry exists in the public tree; the app-level skip button code is not public.
Wiring done: a new session entry point `seek(bySeconds:)` placed at GorAVEmbeddedSession.swift:990 (just before seek(toSeconds:)), which reads the playhead (`tracker.read(clockNow:durationSeconds:)`, same call as :653) and the known duration (`durationSeconds`, :298), calls SeekTarget.resolve, then calls the unchanged absolute seek. An app that does skip +/-N should call this instead of adding to the position itself.
macOS-only site (AppKit, Metal): patch file for team 2 (goreda-gorav), Mac build NOT_RUN.

## Patch
- patches/GorAVEmbeddedSession.diff: new `seek(bySeconds:)`. Uses the module-qualified `GorAVCore.SeekTarget.resolve`.
- patches/Package.diff: adds SeekTarget.swift to the GorAVCore target's explicit `sources:` list (the target lists files by name) and a Linux test target seek-target-tests.
- new-files/: Sources/GorAVCore/SeekTarget.swift (byte-identical to returns/in2-54, checked with cmp), Sources/seek-target-tests/main.swift (the in2-54 host, 32 checks).
Kept the four in2-54 judgment calls unchanged (overflowing sum returns current; negative duration gives 0; current past duration with delta 0 returns duration; non-finite current returns current).

## Judgment calls added here (flag)
1. Name collision: GorAVNativeProbeKit already has `public struct SeekTarget` (GorAVSeekContract.swift:279, used by CoreSeekDriver.swift:72). in2-54 names its enum SeekTarget too. EXECUTED: a probe importing GorAVCore and GorAVNativeProbeKit compiles and `SeekTarget.resolve(current:5,delta:10,duration:8)` prints 8.0, and CoreSeekDriver (imports both) still builds, so Swift 6.0.3 resolves it. It is still a trap for readers; the patch qualifies the call as GorAVCore.SeekTarget. Renaming the enum (for example RelativeSeek) is goreda's choice, default unchanged.
2. seek(bySeconds:) refuses typed before calling resolve when delta is non-finite ("invalidTarget") and when the playhead is unknown ("positionUnknown"), instead of resolve's "return current" (which would re-seek the same spot). Default for a caller that wants resolve's own behaviour: delete the first guard.
3. With nil duration (no honest duration source) the upper bound is open, as in2-54 says; the session then relies on seek(toSeconds:) and the decoder for a past-the-end target. Not tested.

## EXECUTED (Linux, Swift 6.0.3, d323efd5 tree + patch files except the session)
- `swift build --target GorAVCore` with SeekTarget.swift in the sources list: complete.
- `swift run seek-target-tests`: TOTAL checks=32 passed=32 failed=0, ALL PASS (SEEKTARGET-LOG.txt).
- `swift build --target GorAVPlaybackCore` and `--target GorAVNativeProbeKit`: complete with the new file (no ambiguity error).
- GorAVCore's other test target open-intent-dispatch-tests: 18/18 PASS.
- Patches dry-run apply cleanly to a fresh copy of the d323efd5 files.

## NOT_RUN
- admission-tests (depends on GorAVFFmpegAdapter, CFFmpeg): FAILS to build on Linux: `could not build C module 'CFFmpeg'`. Prerequisite: FFmpeg headers or a Mac.
- GorAVEmbeddedShell build and the seek(bySeconds:) patch (AppKit/Metal). Prerequisite: Mac with Xcode + FFmpeg.
- Any on-device skip test.
