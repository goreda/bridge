#!/usr/bin/env python3
"""Guard: the receipt and the plan line name the encoder that actually runs, and a missing encoder is refused at
plan time instead of failing at frame one.

Owner run 2026-12-19: the hardware row asks for hevc_videotoolbox, but the plan row and the receipt printed
codec=x265 (the internal mapping), and when the provider did not carry the encoder the plan still said ok, the job
started, failed at the first frame and left a 0 B partial on disk.

Pinned here:
  A. ExportProfile.encoderName names hevc_videotoolbox on the hardware row and the software codec otherwise;
  B. both label sites use it and neither still prints the raw mapped codec;
  C. the plan-stage check calls the provider by name (gor_export_available) and names the module when it is absent;
  D. the preflight runs that check after the job is planned and before it is returned as ok;
  E. the refusal is typed (ExportRefusal.encoderUnavailable) and has a description line.

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
Run with --self-test to prove each mutation turns this guard red.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "Sources" / "gor" / "Export"
COLOUR = SRC / "Colour.swift"
JOB = SRC / "Job.swift"
ENC = SRC / "Encoding.swift"
UI = SRC / "UI.swift"

failures = []


def fail(name, detail=""):
    failures.append(name if not detail else "%s: %s" % (name, detail))


def check(col, job, enc, ui):
    out = []

    def need(name, cond, detail=""):
        if not cond:
            out.append(name if not detail else "%s: %s" % (name, detail))

    # A. the name function
    need("encoderName", 'public var encoderName: String { speed.isHardware ? "hevc_videotoolbox" : "lib" + codec.rawValue }' in col)

    # B. both label sites
    need("plan line label", 'p.append("plan ok: codec=\\(j.profile.encoderName) quality=' in ui)
    need("encoder row label", 'codec=\\(job.profile.encoderName) output=' in ui)
    need("plan line old label gone", 'plan ok: codec=\\(j.profile.codec.rawValue)' not in ui)
    need("encoder row old label gone", 'backend created codec=\\(job.profile.codec.rawValue)' not in ui)

    # C. the plan-stage check
    need("plan check type", "public enum ExportEncoderPlanCheck" in enc)
    need("plan check calls provider", "gor_export_available(name, container, &err, 256)" in enc)
    need("plan check names module", "the provider module is not compiled into this build" in enc)
    need("plan check uses the name", "let name = profile.encoderName" in enc)

    # D. the preflight runs it before returning the job
    need("preflight gate", "if let why = ExportEncoderPlanCheck.missingEncoder(profile: job.profile, container: providerContainer) {" in ui)
    need("preflight refuses typed", "return fail(.encoderUnavailable(why))" in ui)
    i_gate = ui.find("ExportEncoderPlanCheck.missingEncoder(profile: job.profile")
    i_ok = ui.find("return ExportPreflightResult(job: job, refusal: nil")
    need("gate before ok", i_gate != -1 and i_ok != -1 and i_gate < i_ok, "gate %d, ok %d" % (i_gate, i_ok))
    need("container mapping", 'let providerContainer = job.mux.ext == "mkv" ? "matroska" : (job.mux.ext == "mov" ? "mov" : "mp4")' in ui)

    # E. the refusal is typed and described
    need("refusal case", "case encoderUnavailable(String)" in job)
    need("refusal description", 'case .encoderUnavailable(let s): return "encoder not available: \\(s)"' in job)
    return out


def main():
    col = COLOUR.read_text(encoding="utf-8")
    job = JOB.read_text(encoding="utf-8")
    enc = ENC.read_text(encoding="utf-8")
    ui = UI.read_text(encoding="utf-8")

    for name in check(col, job, enc, ui):
        fail(name)

    if "--self-test" in sys.argv:
        mutations = [
            ("encoderName", col.replace('speed.isHardware ? "hevc_videotoolbox" : "lib" + codec.rawValue', 'codec.rawValue'), job, enc, ui),
            ("plan line label", col, job, enc, ui.replace("plan ok: codec=\\(j.profile.encoderName)", "plan ok: codec=\\(j.profile.codec.rawValue)", 1)),
            ("plan check calls provider", col, job, enc.replace("gor_export_available(name, container, &err, 256)", "0", 1), ui),
            ("preflight refuses typed", col, job, enc, ui.replace("return fail(.encoderUnavailable(why))", "return fail(.invalidSource(why))", 1)),
            ("refusal case", col, job.replace("    case encoderUnavailable(String)", "    case unusedCase(String)", 1), enc, ui),
            ("container mapping", col, job, enc, ui.replace('job.mux.ext == "mkv" ? "matroska" : (job.mux.ext == "mov" ? "mov" : "mp4")', '"matroska"', 1)),
        ]
        base = (col, job, enc, ui)
        for expected, c2, j2, e2, u2 in mutations:
            if (c2, j2, e2, u2) == base:
                fail("self-test mutation applied", expected)
                continue
            got = check(c2, j2, e2, u2)
            if not any(g == expected or g.startswith(expected + ":") for g in got):
                fail("self-test mutation caught", "%s -> %s" % (expected, got))

    if failures:
        for f in failures:
            print("VIOLATION " + f)
        return 1
    print("ENCODER LABEL AND PLAN GATE ok: the receipt names hevc_videotoolbox on the hardware row, and a missing "
          "encoder is refused at plan time with its name")
    return 0


if __name__ == "__main__":
    sys.exit(main())
