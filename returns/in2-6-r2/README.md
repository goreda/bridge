# in2-6-r2: Linux seek landing verification

Disposition: PARTIAL. EXECUTED for the issued driver, 15 passed, 0 failed, exit 0. NOT_RUN for the different sequence described in the later TASK.md. The issued driver built without edits and ran against the supplied seek package. There are no changed source files to return.

- Bridge packet: commit `6ffd67387be479d2950bea0f5cac19d6ff82ea02`, `packets/dia-20261215-1940/in2-6-r2/`. Readback at `ce1a1121e94dcb2244fc32d22e610c2954eaeb08` found no packet changes. The delivered file list matches the 160 paths it covers, excluding the list itself.
- The packet attributes its GorAV source to `935c5c1a`. This run verifies the published packet bytes, not an independent checkout of the private GorAV ref. `PACKET-SHA256SUMS` binds every packet file, including the list, to this run without reproducing the source.
- Swift 6.0.3 on x86_64 Linux; clean build/run with `swift run --jobs 4 seek-run5-driver`, then the exact README command `swift run seek-run5-driver` with the resulting local build cache. Both exited 0 with `RUN5 SUMMARY checks=15 fails=0`. See both unedited logs.
- RUN5 re-armed the landing, reset the ring once, did not request typed mute, and reached landed after present and audio events. RUN4 kept the typed timeout and no mute. A teardown without presentable frames gave its separate failure, and a stale generation was dropped.
- NOT_RUN: native macOS, FFmpeg/provider or physical media playback, live gor host wiring, real A/V output, owner testing and any integration. The driver uses value inputs and checks state and emitted effects, not pixels, audio or an owner machine.

No repo write or publication. This evidence is for the seek packet, not the original in2-6 blink card or the sibling's 1ns-322 partial return.

## Formal card readback, 2026-12-15 17:00 UTC

The desk added TASK.md in `53229ef17ead651f84571609cce4da46142153bd`; current readback `c00a38f827c12c25cb5211d1661b4543294b3bbb`. The only change inside the packet directory since the run's pin is the addition of TASK.md (SHA-256 `3e41c111808ac13551e61ac2a9dc7af999b8c24b242a124c7cd6b66b9139dc21`). The manifest, driver and source closure are unchanged.

The card prose says the teardown poll has `shown > 0` and is followed by a separate deadline tick. The unchanged issued driver uses `shown=0`, `submitted=2`, and elapsed time of 13.04 seconds on the poll itself, with no separate tick before the first accepted present. The driver passed. The prose sequence was not run. The card forbids replacing the runner, so this return does not claim closure for the different sequence. The desk can confirm the issued driver is canonical or recut it to match the prose.
