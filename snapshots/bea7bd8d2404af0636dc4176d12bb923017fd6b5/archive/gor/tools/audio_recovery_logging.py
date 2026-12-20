#!/usr/bin/env python3
"""Static contract check: every Process Tap recovery event is logged (item C3-4).

Owner requirement (10-11 22:34-22:35): audio must never be lost in any
condition; the viewer must never notice; every recovery event is logged.
The recovery path itself (device-change rebuild, dead-tap rebuild arms,
armed playback-start retry, audio-reconfig fast path, PID re-resolve) lives
in Sources/gor/ScreenCapture/ScreenCaptureEngine.swift; this check pins the log
line for each recovery event class so a later edit cannot silently drop one.

Usage: python3 audio_recovery_logging.py [ScreenCaptureEngine.swift path]
Exit codes: 0 = every recovery event class has its log line, 1 = one is missing, 2 = usage error.
"""
import sys

RECOVERY_LOGS = [
    ("device-change rebuild", "[SCE] recovery: default output device changed"),
    ("dead-tap rebuild (zero-content arm)", "tap rebuild: zero_seconds="),
    ("dead-tap rebuild (low-level arm)", "tap rebuild: low_level_seconds="),
    ("setup failure", "Process Tap setup error:"),
    ("retry budget exhausted, armed for playback start", "armed for retry at playback start."),
    ("playback-start re-run of armed setup", "playback-restart received"),
    ("audio-reconfig fast path", "audio-reconfig received"),
    ("successful install", "Process Tap audio active"),
    ("PID re-resolve per attempt", "tap attempt "),
    ("quit teardown", "quit: synchronous tap teardown completed"),
]

def main() -> int:
    if len(sys.argv) > 2:
        print(__doc__)
        return 2
    path = sys.argv[1] if len(sys.argv) > 1 else "Sources/gor/ScreenCapture/ScreenCaptureEngine.swift"
    try:
        src = open(path, encoding="utf-8").read()
    except OSError as exc:
        print("FAIL: cannot read %s: %s" % (path, exc))
        return 2
    missing = [name for name, needle in RECOVERY_LOGS if needle not in src]
    if "restartAudioCaptureIfCurrent" not in src:
        missing.append("shared rebuild primitive restartAudioCaptureIfCurrent")
    if missing:
        for name in missing:
            print("FAIL: recovery event has no log line: %s" % name)
        return 1
    print("PASS: all %d recovery event classes log, rebuild primitive present" % len(RECOVERY_LOGS))
    return 0

if __name__ == "__main__":
    sys.exit(main())
