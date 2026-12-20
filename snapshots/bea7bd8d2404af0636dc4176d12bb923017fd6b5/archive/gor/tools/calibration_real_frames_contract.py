#!/usr/bin/env python3
"""Static contract: calibration-on-real-frames stays real and fail-closed (export panel item).

Owner rule: no placeholder values. The "gor" quality CRF must come from a real
calibration run (8 x 4 s probe encodes at CRF 16/22 through the real encode
pipeline, byte-counted without disk writes), or the panel keeps the typed
"calibration on real frames" missing entry and Start stays refused. This check
pins the whole chain so a later edit cannot replace it with a default CRF.

Usage: python3 calibration_real_frames_contract.py [Sources/gor root]
Exit codes: 0 = contract holds, 1 = a required piece is missing, 2 = usage error.
"""
import os, sys

CHECKS = [
    # (repo-relative path under Sources/gor, needle, why)
    ("Export/Encoding.swift", "public static let sampleCount = 8", "8-sample probe plan"),
    ("Export/Encoding.swift", "public static let probeLow = 16", "probe CRF 16"),
    ("Export/Encoding.swift", "public static let probeHigh = 22", "probe CRF 22"),
    ("Export/Encoding.swift", "public static func run(duration: Double, budget: ExportBudget, sampler: ExportCalibrationSampler) -> ExportCalibrationOutcome", "the real run entry point"),
    ("Export/Encoding.swift", 'return .unavailable(reason: "a sample encode failed")', "any failed sample refuses the whole run (no partial fit)"),
    ("Export/Encoding.swift", "public final class ExportPipelineCalibrationSampler: ExportCalibrationSampler", "the real sampler over the encode pipeline"),
    ("Export/Encoding.swift", "pipeline.run(job: p.job, sink: ExportCountingSink())", "probe bytes counted through the real pipeline, no disk output"),
    ("Export/Encoding.swift", "r.videoPacketBytes > 0", "byte counts come from encoded packets, never estimated"),
    ("Export/UI.swift", 'missing.append("calibration on real frames" + (adapter.calibrationUnavailableReason', "panel lists the typed missing entry"),
    ("Export/UI.swift", "nil until the calibrator has run on real frames", "adapter contract: typed nil, never a default"),
    ("Export/Job.swift", "gor quality needs a calibrated CRF", "plan refuses gor quality without calibration"),
    ("Export/UI.swift", "func calibratedCRF() -> Int? { nil }", "fail-closed stub: no real producer wired yet, and no invented CRF"),
    ("Export/UI.swift", "#if canImport(gorencode)", "encoder exists only with the provider compiled in"),
    ("Export/UI.swift", "no encoder provider compiled in", "provider-absent build is a typed notConnected, not a silent fallback"),
    ("Export/Receipts.swift", "preparedProducerFeed", "real frames feed = the prepared producer (as-seen frames)"),
]

def main() -> int:
    if len(sys.argv) > 2:
        print(__doc__)
        return 2
    root = sys.argv[1] if len(sys.argv) > 1 else "Sources/gor"
    missing = []
    for rel, needle, why in CHECKS:
        path = os.path.join(root, rel)
        try:
            src = open(path, encoding="utf-8").read()
        except OSError as exc:
            missing.append("%s (%s: unreadable: %s)" % (why, rel, exc))
            continue
        if needle not in src:
            missing.append("%s (%s)" % (why, rel))
    if missing:
        for m in missing:
            print("FAIL: %s" % m)
        return 1
    print("PASS: calibration-on-real-frames chain real and fail-closed (%d checks)" % len(CHECKS))
    return 0

if __name__ == "__main__":
    sys.exit(main())
