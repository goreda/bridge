# in2-151 return: FramePump live submitted/refusal counters + gateCounters mapping

Bridge read: 2026-12-09 23:26 UTC, tip 3eb65bcb (round 96). Card: packets/dia-20261207-1415/in2-151/TASK.md (round-96 test-first line re-read).
Base tree: the in2-149 series tree (d323efd5 + the 8-patch series), the lab reference base. All diffs verified against it.

## What changed
1. PlaybackCore151.diff - Sources/GorAVPlaybackCore/PlaybackCore.swift, actor FramePump (:604):
   - new counters `liveSubmittedCount` / `liveShowRefusalCount`, declared after the liveSeekLandingFenced trio (~:630);
   - `liveSubmittedCount += 1` at both accepted-show lines (:1243 commit path, :1292 plain path), same commit points as stats.shown and livePresentedCount;
   - `liveShowRefusalCount += 1` at all three refusal sites: :1254 ticketed sink-false, :1271 tryAdmit-nil stale/saturated, :1302 plain sink-false;
   - both reset to 0 in the resetPresentation success path (~:899), beside the seekLandingTarget reset.
2. GateCounters151.diff - Sources/GorAVEmbeddedSession.swift gateCounters (~:999): submitted = liveSubmittedCount, refusalCount = liveShowRefusalCount, replacing the presented+fenced approximation; shown/nilSubmitIDs/stalePulls = 0 kept with comment (stalePulls still unmapped - flagged in in2-150 return).
3. Package151.diff - Package.swift: executableTarget pump-counter-tests (deps GorAVPlaybackCore), mirroring the race-witness-tests entry.
4. new-files/Sources/pump-counter-tests/main.swift - new Linux test host, 14 checks: accepted frames increment submitted once each and never refusal; refused frames (plain path AND ticketed commit path) increment refusal once each and never submitted; terminal stats unchanged (fencedShows/shown/admissions); counters reset on a successful resetPresentation; zero on open; reads are plain actor property reads (non-blocking by construction).

## EXECUTED (Linux, Swift 6.0.3)
- pump-counter-tests: TOTAL 14 fails 0 - ALL PASS.
- gate-driver-tests regression: ALL PASS (mapping lives in the shell; core Counters unchanged).
- swift build --target GorAVPlaybackCore: rc=0.
- Patches apply cleanly in order on a fresh copy of the in2-149 series tree (patch -p1, no fuzz).

## NOT_RUN
- 1ns-180 test-first host: returns/1ns-180 is NOT on the bridge as of 23:26 UTC. Prerequisite: 1ns publishes it. Owed follow-up: run it against this change and report its TOTAL line when it lands. Same watch covers returns/1ns-181 (owed by in2-150).
- GorAVEmbeddedShell / GorAVMetalPresenter builds: macOS-only, no Mac here. The gateCounters mapping patch is compile-unverified; it touches only property substitutions at :999.
- GorAVFFmpegAdapter / GorAVSeekComposition: Linux-blocked, prerequisite FFmpeg headers (CFFmpeg shim.h:16 libavformat/avformat.h not found).
- race-witness-tests full suite: not re-run this round (single-CPU box, suite is slow); the pump behaviour paths it witnesses were not altered semantically - counters are additive at existing commit points.

## Judgment calls (flagged for the desk)
- "Refused" = admission refusal (tryAdmit nil: stale revision or saturated) + sink returning false, both paths; a refused frame NEVER increments submitted. This matches the 1ns-180 card wording as read.
- Counters reset ONLY on a successful resetPresentation (seek ACK); a failed seek keeps them. Open = fresh actor = zero.
- Test host uses straight top-level await, no semaphore/Task wrappers: on the 1-CPU lab box a semaphore-blocked main thread starves the cooperative pool and the pump run never returns (observed; RW25-style semaphore arms still pass in their own suites where they were already stable).
- livePresentedCount left untouched; submitted == presented only while nothing is refused.

No credentials, no push, no deletion. Archive carries this REPORT + the three patches + the new host + SHA256SUMS.
