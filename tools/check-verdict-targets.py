#!/usr/bin/env python3
"""Rule 195: a target a verdict names is in the workflow and printed its own ci-log line.

Ops' measurement, not a made-up format:
  verdict      a run log carrying machine-readable `COMPILE_GATE ... target=<name> ...` lines
  targets      the `run_target` blocks inside .github/workflows/gor-full-tests.yml (there is no separate tsv)
  output       the gorav work area's ci-logs/: exec-<target>-<sha12>.log per target

For each target the verdict names: the workflow carries a run_target line for it, and ci-logs/exec-<target>-<sha12>.log
exists and carries its own line. Either gap is NOT_RUN, never pass. When the three inputs are absent (the run has not
finished) the gate says NO_INPUT and does not block - not blocking, but not silent either.

Usage: check-verdict-targets.py [--verdict LOG] [--workflow YML] [--ci-logs DIR] [--sha SHA12]
The three paths default to RIG_RUN_LOG, RIG_WORKFLOW and RIG_CI_LOGS. Its real home is the run's verdict step, where
the targets are defined, the logs are on the runner and the verdict line is written; precut calls it too, and there it
says NO_INPUT until a run has happened.
"""
import argparse
import os
import pathlib
import re
import sys


def workflow_targets(path):
    text = pathlib.Path(path).read_text(encoding="utf-8", errors="replace")
    out = set()
    lines = text.split("\n")
    for n, line in enumerate(lines):
        if "run_target" not in line:
            continue
        rest = line.split("run_target", 1)[1].strip(": \t")
        if rest and not rest.startswith("-"):
            out.update(re.findall(r"[A-Za-z0-9][A-Za-z0-9_-]{2,}", rest))
            continue
        indent = len(line) - len(line.lstrip())
        for nxt in lines[n + 1:]:
            if not nxt.strip():
                continue
            if len(nxt) - len(nxt.lstrip()) <= indent and not nxt.strip().startswith("-"):
                break
            m = re.match(r"\s*-\s*([A-Za-z0-9][A-Za-z0-9_-]*)", nxt)
            if m:
                out.add(m.group(1))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--verdict", default=os.environ.get("RIG_RUN_LOG", "ci-logs/run.log"))
    ap.add_argument("--workflow", default=os.environ.get("RIG_WORKFLOW", ".github/workflows/gor-full-tests.yml"))
    ap.add_argument("--ci-logs", default=os.environ.get("RIG_CI_LOGS", "ci-logs"))
    ap.add_argument("--sha", default="")
    a = ap.parse_args()
    if not (pathlib.Path(a.verdict).is_file() and pathlib.Path(a.workflow).is_file() and pathlib.Path(a.ci_logs).is_dir()):
        print("VERDICT_TARGETS_NO_INPUT one of the three inputs is not there yet (verdict log, workflow, ci-logs)")
        print("VERDICT_TARGETS_NO_INPUT")
        # 2026-12-24 (main): a run that could not read its input never exits zero. This returned 0, so precut's
        # `|| fail=1` could never fire and the gate's only verdict on every run was NO_INPUT.
        return 3
    named = set()
    for line in pathlib.Path(a.verdict).read_text(encoding="utf-8", errors="replace").split("\n"):
        if line.startswith("COMPILE_GATE"):
            named.update(re.findall(r"target=([A-Za-z0-9_-]+)", line))
    listed = workflow_targets(a.workflow)
    logs = pathlib.Path(a.ci_logs)
    bad = 0
    for t in sorted(named):
        if t not in listed:
            print(f"VERDICT_TARGET_NOT_IN_WORKFLOW {t}: no run_target line in the workflow, so the gap is NOT_RUN")
            bad += 1
            continue
        cand = sorted(logs.glob(f"exec-{t}-*.log")) if not a.sha else sorted(logs.glob(f"exec-{t}-{a.sha}.log"))
        if not cand or not any(re.search(rf"^{re.escape(t)}\b|\bTARGET {re.escape(t)}\b", p.read_text(encoding="utf-8", errors="replace"), re.M) for p in cand):
            print(f"VERDICT_TARGET_NO_LOG {t}: listed but ci-logs carries no exec-{t}-<sha12>.log line of its own, so the gap is NOT_RUN")
            bad += 1
    print(f"verdict_targets named={len(named)} violations={bad}")
    print("VERDICT_TARGETS_RED" if bad else "VERDICT_TARGETS_OK")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
