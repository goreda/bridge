#!/usr/bin/env python3
"""Guard: an export that cannot fit is refused before the first frame, and the reserve is never crossed.

Owner rule 2026-12-19 02:27, from the size-cap incident: "if the disk cannot hold the export, say so at the
start and write nothing" and "it must not fill the disk to the end either - keep a reserve and never cross
it". His run wrote 165,731,071 B and then refused over a 36,853 B overshoot, which is the shape this pins
against: a refusal at the END of hours of encoding.

Pinned here:
  A. the budget has an estimate check, the estimate is the source-derived multiple the budget carries, and a
     MEASURED ratio is preferred when one exists (audit 2026-12-19 item 6) - the fixed multiple both refused
     exports that fit and passed exports that did not;
  B. the preflight requires free space for the reserve PLUS the artifacts PLUS the estimate;
  C. the refusal is its own typed case and its line names the estimate, the free space, the reserve and the
     shortfall, so a refusal explains itself without another run;
  D. the plan calls the estimate check right after the existing floor check, so every caller gets it;
  E. the reserve is the named constant `diskFloorBytes` - not a number written into the sink - and the
     running job still stops at it;
  F. `checkDisk`'s own contract is untouched, so the behaviour every existing case pins stays as it was;
  G. the log carries estimate, free space, reserve and decision.

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
JOB = ROOT / "Sources" / "gor" / "Export" / "Job.swift"
UI = ROOT / "Sources" / "gor" / "Export" / "UI.swift"

failures = []


def read(path):
    if not path.is_file():
        failures.append("missing file: %s" % path.relative_to(ROOT))
        return ""
    return path.read_text(encoding="utf-8")


job = read(JOB)
ui = read(UI)


def check(name, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + detail))
    if not ok:
        failures.append(name)


# A. the estimate check exists, uses the budget's own size signal, and prefers a measured ratio.
# The static source size is named through its type here: unqualified, it is a compile error inside an
# instance method, which is exactly how 6a12c50c7 failed to build.
check("budget: an estimate check exists",
      "public func checkEstimate(freeBytes: Int64, artifactBytes: Int64, measuredRatio: Double = 0, lossless: Bool = false) throws" in job)
check("budget: the estimate falls back to the source-derived multiple", "var estimate = capBytes" in job)
check("budget: a measured ratio is preferred when one exists",
      "let m = ExportLimits.int64(measuredRatio * Double(ExportBudget.sourceBytesForEstimate)) { estimate = max(m, copiedBytes) }" in job)

# B. reserve + artifacts + estimate
check("preflight: reserve, artifacts and estimate are all required",
      "try ExportLimits.add(try ExportLimits.add(ExportBudget.diskFloorBytes, artifactBytes), estimate)" in job)

# C. typed refusal with a line that explains itself
check("refusal: its own typed case",
      "case insufficientDiskForEstimate(freeBytes: Int64, estimatedBytes: Int64, reserveBytes: Int64, shortfallBytes: Int64, lossless: Bool = false)" in job)
lines = job.splitlines()
case_at = next((i for i, l in enumerate(lines) if "case .insufficientDiskForEstimate(" in l), -1)
# The case body is read as a block: a refusal that spans lines still has to name the same four numbers.
line = " ".join(lines[case_at:case_at + 4]) if case_at >= 0 else ""
check("refusal: the line names estimate, free space, reserve and shortfall",
      all(word in line for word in ("estimated", "free", "reserve", "short by")), line)

# D. the plan calls it, right after the floor check
floor = job.find("try budget.checkDisk(freeBytes: freeBytes, artifactBytes: artifactBytes)")
estimate_match = re.search(r"try budget\.checkEstimate\(freeBytes: freeBytes, artifactBytes: artifactBytes", job)
estimate = estimate_match.start() if estimate_match else -1
check("plan: the estimate check runs in the preflight", estimate > 0)
after = job.find("let crf: Int", floor)   # the plan's own next statement, searched after the floor check
check("plan: it runs after the floor check and before the job is built",
      floor > 0 and estimate > floor and after > estimate,
      "floor=%d estimate=%d crf=%d" % (floor, estimate, after))

# E. the reserve is a named constant and the running stop is still there
check("reserve: it is the named constant diskFloorBytes", "public static let diskFloorBytes: Int64 = 2 * 1024 * 1024 * 1024" in job)
check("reserve: the running job still stops at it",
      'overrun = ("disk free space", ExportBudget.diskFloorBytes)' in job)

# F. the old contract is untouched
old_contract = "let need = try ExportLimits.add(ExportBudget.diskFloorBytes, artifactBytes)   // the output size is not knowable at a CRF; the runner also stops at the floor"
check("checkDisk: its own contract is unchanged", old_contract in job)

# G. the log line
check("log: estimate, free space, reserve and decision are recorded",
      "preflight estimate=" in ui and "decision=start" in ui, "")

# Arithmetic on the failed run: 165,767,924 B estimate (4 x source), 2 GiB reserve.
reserve = 2 * 1024 * 1024 * 1024
estimate_bytes = 165_767_924
need = reserve + estimate_bytes
free_ok = 43_500_000_000
free_short = reserve + 36_853_000
check("arithmetic: 43.5 GB free starts", free_ok >= need, "need=%d free=%d" % (need, free_ok))
check("arithmetic: just above the reserve refuses with a shortfall",
      free_short < need and need - free_short == estimate_bytes - 36_853_000,
      "need=%d free=%d" % (need, free_short))

if failures:
    for f in failures:
        print("VIOLATION " + f)
    sys.exit(1)
print("DISK PREFLIGHT GUARD ok: estimate + reserve + artifacts are required before the first frame, the refusal names the shortfall, the reserve is the named floor and the running stop stays")
