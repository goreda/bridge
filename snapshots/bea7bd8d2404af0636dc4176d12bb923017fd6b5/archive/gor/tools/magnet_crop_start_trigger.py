#!/usr/bin/env python3
"""Static contract check for the magnet playback-start crop trigger (item C3-1).

Owner requirement (10-12 00:28): in the magnet scenario the automatic crop
search must trigger as playback starts, not before. A WT stream is admitted
with cache-pause-initial=yes, so the first decoder restart can land while the
initial cache hold still pauses real playback. The trigger therefore keys off
the poll-delivered paused-for-cache true -> false transition.

Usage: python3 magnet_crop_start_trigger.py [PPController.swift path]
Exit codes: 0 = contract holds, 1 = a required piece is missing, 2 = usage error.
"""
import sys

def main() -> int:
    path = sys.argv[1] if len(sys.argv) > 1 else "Sources/gor/Player/PPController.swift"
    if len(sys.argv) > 2:
        print(__doc__)
        return 2
    try:
        src = open(path, encoding="utf-8").read()
    except OSError as exc:
        print("FAIL: cannot read %s: %s" % (path, exc))
        return 2
    checks = [
        # helper exists
        ("helper defined", "private func noteWTCachePauseState(_ pausedForCache: Bool?)"),
        # helper keys off the WT path identity
        ("helper gates on WT playback", "CropDetector.isWTPlayback(currentFilePath) else { return }"),
        # a user pause during the hold defers consumption (as-playback-starts, not before)
        ("user-pause defers trigger", "guard wtInitialCacheHoldSeen, isPlaying else { return }"),
        # no double scan while one is in flight
        ("no scan overlap", "guard !cropDetector.isPending else { return }"),
        # an accepted crop is never re-scanned by this trigger
        ("accepted crop respected", "if let accepted = commandAcceptedCropRect, accepted != Self.fullSourceCrop { return }"),
        # the poll drives it (call site in handlePollResults)
        ("poll call site", "noteWTCachePauseState((results[\"seeking\"] as? Bool == true) ? nil : results[\"paused-for-cache\"] as? Bool)"),
        # lifecycle resets: file-loaded and end-file
        ("reset on file-loaded", "self.cropDetector.resetMainPlayback(active: true)\n                self.wtInitialCacheHoldSeen = false"),
        ("reset on end-file", "self.cropDetector.resetMainPlayback(active: false)\n                self.wtInitialCacheHoldSeen = false"),
        # pinned: the retry ladder (2/5/10/30 s) is unchanged
        ("pinned retry ladder", "static func wtCropRetryDelay(attempt n: Int) -> Double { n <= 1 ? 2 : n == 2 ? 5 : n == 3 ? 10 : 30 }"),
    ]
    missing = [name for name, needle in checks if needle not in src]
    if missing:
        for name in missing:
            print("FAIL: %s" % name)
        return 1
    print("PASS: magnet playback-start crop trigger contract holds (%d checks)" % len(checks))
    return 0

if __name__ == "__main__":
    sys.exit(main())
