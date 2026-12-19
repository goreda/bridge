#!/usr/bin/env python3
"""Run the delivered warning budget and answer one question: is the list it prints the list it counted?

The decision rule is the card's, written out so it can be argued with:
  real_unaccepted     = the number after unaccepted= on the verdict line, before the /
  printed_unaccepted  = WARNINGS_UNACCEPTED lines that carry a path prefix
  phantom_unaccepted  = WARNINGS_UNACCEPTED lines with no path prefix
  same_list           = 1 only when phantom is 0 and printed equals real
  verdict             = PASS only when same_list is 1

Standard library only. Imports os, re, shutil, subprocess, sys, tempfile.
"""
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join("tools", "gorav-warning-budget.sh")
ACCEPT = os.path.join("tools", "gorav-warning-accept.tsv")
BASELINE = os.path.join("tools", "gorav-warning-baseline.txt")
LOG = "log-mix.txt"
DERIVATION = (
    "    printf '%s\\n' \"$classes\" | grep -vxF -f <(printf '%s\\n' \"$ACCEPTED\")"
    " | sed 's/^/WARNINGS_UNACCEPTED /' || true\n"
)


def sha256(path):
    with open(path, "rb") as handle:
        return hashlib.sha256(handle.read()).hexdigest()


def decide(text):
    """The card's rule, applied to one run's output."""
    real = None
    status = None
    printed = 0
    phantom = 0
    for line in text.splitlines():
        if line.startswith("WARNINGS_UNACCEPTED "):
            rest = line[len("WARNINGS_UNACCEPTED "):]
            head = rest.split(" ", 1)[0]
            if ":" in head:
                printed += 1
            else:
                phantom += 1
        elif line.startswith("WARNINGS count="):
            match = re.search(r"unaccepted=(\d+)/(\d+)", line)
            if match:
                real = int(match.group(1))
        elif line.startswith("WARNINGS baseline_classes="):
            match = re.search(r"status=(\w+)", line)
            if match:
                status = match.group(1)
    if real is None:
        return {"verdict": "NOT_RUN", "reason": "no-verdict-line"}
    same = 1 if (phantom == 0 and printed == real) else 0
    return {"verdict": "PASS" if same else "FAIL", "real": real, "printed": printed,
            "phantom": phantom, "same_list": same, "status": status}


def line_for(got, run, budget_sha, accept_sha, code):
    if got["verdict"] == "NOT_RUN":
        return "BUDGET_REPORT verdict=NOT_RUN reason=%s run=%s exit=%d" % (
            got["reason"], run, code)
    return ("BUDGET_REPORT verdict=%s real_unaccepted=%d printed_unaccepted=%d"
            " phantom_unaccepted=%d same_list=%d budget_sha=%s accept_sha=%s"
            " status=%s run=%s exit=%d"
            % (got["verdict"], got["real"], got["printed"], got["phantom"],
               got["same_list"], budget_sha, accept_sha, got["status"], run, code))


def run(root, script, log):
    done = subprocess.run(["bash", script, "/nonexistent", log], cwd=root,
                          capture_output=True, text=True)
    return done.returncode, done.stdout + done.stderr


def main(argv):
    if len(argv) == 2 and argv[1] == "--self-check":
        cases = [
            ("one path line and one phantom", "WARNINGS count=2 distinct=2 classes=2 accepted=1"
             " counted_classes=1 unaccepted=1/2 path_scoped=1 compared=counted\n"
             "WARNINGS baseline_classes=1 status=exceeds\n"
             "WARNINGS_UNACCEPTED archive/gor/Sources/gor/A.swift: some class\n"
             "WARNINGS_UNACCEPTED other class\n",
             {"same_list": 0, "printed": 1, "phantom": 1, "real": 1, "verdict": "FAIL"}),
            ("one path line only", "WARNINGS count=2 accepted=1 counted_classes=1"
             " unaccepted=1/2 path_scoped=1\nWARNINGS baseline_classes=1 status=exceeds\n"
             "WARNINGS_UNACCEPTED archive/gor/Sources/gor/A.swift: some class\n",
             {"same_list": 1, "printed": 1, "phantom": 0, "real": 1, "verdict": "PASS"}),
            ("two path lines for one counted row", "WARNINGS count=2 accepted=1"
             " counted_classes=1 unaccepted=1/2 path_scoped=1\n"
             "WARNINGS_UNACCEPTED a/b.swift: one\nWARNINGS_UNACCEPTED c/d.swift: two\n",
             {"same_list": 0, "printed": 2, "phantom": 0, "real": 1, "verdict": "FAIL"}),
            ("no verdict line", "WARNINGS_UNACCEPTED a/b.swift: one\n",
             {"verdict": "NOT_RUN"}),
            ("nothing unaccepted", "WARNINGS count=2 accepted=2 counted_classes=0"
             " unaccepted=0/2 path_scoped=1\nWARNINGS baseline_classes=2 status=ok\n",
             {"same_list": 1, "printed": 0, "phantom": 0, "real": 0, "verdict": "PASS"}),
        ]
        failed = []
        checked = 0
        for name, text, want in cases:
            got = decide(text)
            for key, value in want.items():
                checked += 1
                if got.get(key) != value:
                    failed.append("%s: %s got=%r want=%r" % (name, key, got.get(key), value))
        if failed:
            print("SELFTEST_FAILED %s" % "; ".join(failed))
            return 1
        # Two numbers, because they are two things: how many comparisons ran, and how many
        # fixtures they ran over. A single count that is neither would claim more than it did.
        print("SELFTEST_OK checks=%d cases=%d" % (checked, len(cases)))
        return 0

    budget_sha = sha256(os.path.join(HERE, SCRIPT))
    accept_sha = sha256(os.path.join(HERE, ACCEPT))
    for name in (SCRIPT, ACCEPT, BASELINE, LOG):
        print("SHA256 %s %s" % (sha256(os.path.join(HERE, name)), name))

    code, out = run(HERE, os.path.join(HERE, SCRIPT), os.path.join(HERE, LOG))
    got = decide(out)
    print(line_for(got, "delivered", budget_sha, accept_sha, code))

    tmp = tempfile.mkdtemp(prefix="redarm-")
    try:
        shutil.copytree(os.path.join(HERE, "tools"), os.path.join(tmp, "tools"))
        shutil.copy(os.path.join(HERE, LOG), os.path.join(tmp, LOG))
        edited = os.path.join(tmp, "tools", "gorav-warning-budget.sh")
        with open(edited, "r", encoding="utf-8") as handle:
            source = handle.read()
        if DERIVATION not in source:
            print("BUDGET_REPORT verdict=NOT_RUN reason=red-arm-line-not-found run=edited exit=1")
            return 1
        with open(edited, "w", encoding="utf-8") as handle:
            handle.write(source.replace(DERIVATION, "", 1))
        code2, out2 = run(tmp, os.path.join(tmp, "tools", "gorav-warning-budget.sh"),
                          os.path.join(tmp, LOG))
        got2 = decide(out2)
        print(line_for(got2, "edited", budget_sha, accept_sha, code2))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    if got.get("same_list") == 0 and got2.get("same_list") == 1 and code2 == 1:
        return 0
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
