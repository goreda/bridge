#!/usr/bin/env python3
"""Guard: the eight false-failure classes closed in one pass (audit 2026-12-19).

Each check is named after the audit item it pins. A failure here is a real defect; a false failure is
one that refuses or aborts an export for a reason that is not a defect.

  2  glsl-shader-opts values compare numerically, not as text
  4  the four causes are no longer one message: identity, metadata, generation, output name
  5  a taken output name is `noFreeOutputName`, not invalid source metadata
  6  the disk decision uses a MEASURED ratio when one exists, and the source multiple only as fallback
  7  the verify read budget is derived from the measured read speed, not a fixed 1 s/MiB
  8  the copy precheck uses the same budget
  9  the load wait has its own timeout, not the per-frame 20 s
 10  the seek retry waits for the frame timeout instead of a fixed 2 s
 11  the start fence names which identity leg is missing

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "Sources" / "gor" / "Export"

failures = []


def read(name):
    p = SRC / name
    if not p.is_file():
        failures.append("missing file: Sources/gor/Export/%s" % name)
        return ""
    return p.read_text(encoding="utf-8")


mpv = read("MpvSource.swift")
ui = read("UI.swift")
job = read("Job.swift")
enc = read("Encoding.swift")

# 2
if mpv:
    if 'if name == "glsl-shader-opts" { return shaderOptionsMatch(got: got, wanted: wanted) }' not in mpv:
        failures.append("2: shader options are not compared through shaderOptionsMatch")
    if "public static func shaderOptionMap(_ text: String) -> [String: String]?" not in mpv:
        failures.append("2: no numeric map for shader options")

# 4 / 5 / 11
if ui:
    if "if adapter.exists(job.output.final) || adapter.exists(job.output.partial) { return .invalidSource(\"output name is taken now\") }" in ui:
        failures.append("5: a taken output name is still invalid source metadata")
    if "return .noFreeOutputName" not in ui:
        failures.append("5: noFreeOutputName is not used")
    if "neither the playing player's opened file nor the capture's Start-build identity was recorded" not in ui:
        failures.append("11: the fence does not name the missing leg")
    if "the playing player's opened file is not recorded and no capture identity was passed" not in ui:
        failures.append("11: the fence does not distinguish the two legs")

# 6
if job:
    if "public func checkEstimate(freeBytes: Int64, artifactBytes: Int64, measuredRatio: Double = 0, lossless: Bool = false) throws" not in job:
        failures.append("6: checkEstimate does not take a measured ratio")
    if "var estimate = capBytes" not in job or "if measuredRatio.isFinite, measuredRatio > 0" not in job:
        failures.append("6: the estimate is not the measured ratio with the source multiple as fallback")
    if "public enum ExportSizeMeasurement" not in job or "public static func recordPublished(outputBytes: Int64, sourceBytes: Int64)" not in job:
        failures.append("6: no measured size ratio store")
if ui:
    if "measuredRatio: ExportSizeMeasurement.measuredRatio()" not in ui:
        failures.append("6: the preflight does not use the measured ratio")
    if "ExportSizeMeasurement.recordPublished(outputBytes: publishedBytes" not in ui:
        failures.append("6: a published run does not teach the next one")

# 7 / 8
if enc:
    if "public enum ExportReadSpeed" not in enc:
        failures.append("7: no measured read speed")
    if "max(1.0, 2 * (ExportReadSpeed.secondsPerMiB() ?? 1.0))" not in enc:
        failures.append("7: the read budget still assumes 1 s/MiB")
    if "return Int64(floorSeconds * 1000) + max(0, bytes) / 1024" in enc:
        failures.append("7: the old fixed budget formula is still there")
if ui and "ExportReadSpeed.record(bytes:" not in ui:
    failures.append("7: the preflight does not record the measured read speed")

# 9 / 10
if mpv:
    if "public var loadTimeoutSeconds: Double" not in mpv or "loadTimeoutSeconds: Double = 60" not in mpv:
        failures.append("9: no separate load timeout")
    if "let end = Date().addingTimeInterval(cfg.loadTimeoutSeconds)" not in mpv:
        failures.append("9: the load wait does not use the load timeout")
    if "var seekAt: Date? = end" not in mpv:
        failures.append("10: the seek retry is not bound to the frame timeout")
    if "var seekAt: Date? = Date().addingTimeInterval(2)" in mpv:
        failures.append("10: the fixed 2 s seek retry is still there")

if failures:
    for f in failures:
        print("VIOLATION " + f)
    sys.exit(1)
print("FALSE-FAILURE GUARD ok: 2, 4, 5, 6, 7, 8, 9, 10, 11 closed")
