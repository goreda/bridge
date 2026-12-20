#!/usr/bin/env python3
"""Guard: the export run's total ceiling is the volume's headroom, not a multiple of the source.

A CRF plan has no output size cap (ExportBudget's own contract: the source multiples are
informational). The runner nevertheless refused every write past 4 x source bytes, which
stopped a real job at 165,731,071 B with 43.5 GB free - 36,853 B short of the cap - and left
a partial file.

Pinned here:
  A. the sink ceiling is NOT job.budget.capBytes;
  B. it is free space at the partial's own path minus diskFloorBytes, clamped by the 1 PiB
     overflow guard, with the overflow guard alone when free space cannot be read;
  C. it is computed after the partial exists and before the first write;
  D. the disk-floor stop and its cadence are unchanged, and capBytes stays informational
     (still defined, still used by peakDisk).

Plus the arithmetic the fix turns on, with the measured numbers from the failed run.

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
JOB = ROOT / "Sources" / "gor" / "Export" / "Job.swift"

failures = []
if not JOB.is_file():
    print("VIOLATION missing file: %s" % JOB)
    sys.exit(1)
src = JOB.read_text(encoding="utf-8")

# A. the old ceiling must be gone
if "let totalCap = job.budget.capBytes" in src:
    failures.append("ceiling: the sink still caps at job.budget.capBytes (4 x source bytes)")

# B. volume headroom, clamped, with an overflow-only fallback
if "let totalCap: Int64 = ExportBudget.freeBytes(near: partialPath)" not in src:
    failures.append("ceiling: free space is not read at the partial's own path")
if "min(ExportLimits.maxBytes, $0 - ExportBudget.diskFloorBytes)" not in src:
    failures.append("ceiling: the headroom is not clamped by the overflow guard / disk floor")
if "?? ExportLimits.maxBytes" not in src:
    failures.append("ceiling: no overflow-only fallback when free space cannot be read")

# C. ordering: the partial exists before the ceiling is measured
partial_at = src.find("let partialPath = file.path")
cap_at = src.find("let totalCap: Int64 = ExportBudget.freeBytes(near: partialPath)")
first_write = src.find("let sink = RunSink(")
if min(partial_at, cap_at, first_write) < 0:
    failures.append("ordering: partialPath, ceiling or sink site not found")
elif not (partial_at < cap_at < first_write):
    failures.append("ordering: the ceiling is not measured after the partial exists and before the sink")

# D. the disk floor and the informational budget stay
if 'overrun = ("disk free space", ExportBudget.diskFloorBytes)' not in src:
    failures.append("disk floor: the periodic disk-floor stop is gone")
if "diskCheckEveryBytes: Int64 = 64 * 1024 * 1024" not in src:
    failures.append("disk floor: the check cadence changed")
if "public let capBytes: Int64" not in src:
    failures.append("budget: capBytes was removed instead of staying informational")
if "finalMuxBytes: capBytes" not in src:
    failures.append("budget: peakDisk no longer uses capBytes as its disk estimate")

# The arithmetic of the failed run: 4 x 41,441,981 B cap, projected ~453 MB output, 43.5 GB free.
FLOOR = 2 * 1024 * 1024 * 1024
MAX = 1 << 50
source_bytes = 165_767_924 // 4
projected = 165_731_071 * 1168 // 427
free = int(43.5 * 1_000_000_000)
old_cap = 4 * source_bytes
new_cap = max(0, min(MAX, free - FLOOR))
if not (projected > old_cap):
    failures.append("arithmetic: the measured projection does not exceed the old cap; the case no longer reproduces")
if not (projected < new_cap):
    failures.append("arithmetic: the new ceiling would still refuse this job")
if max(0, min(MAX, (FLOOR // 2) - FLOOR)) != 0:
    failures.append("arithmetic: a free space below the floor must yield a zero ceiling (refuse)")

if failures:
    for f in failures:
        print("VIOLATION " + f)
    sys.exit(1)
print("TOTAL CAP GUARD ok: ceiling = volume headroom (clamped), disk floor and cadence unchanged, capBytes informational; measured job completes")
