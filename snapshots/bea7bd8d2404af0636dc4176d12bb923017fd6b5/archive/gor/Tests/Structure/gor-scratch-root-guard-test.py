#!/usr/bin/env python3
"""Guard: the build's scratch root is per user, and a root this account cannot write in is skipped.

The owner's update died before doing anything: /tmp/gorci had been created by the gorci account with tight
permissions, so `mktemp -d /tmp/gorci/gor-XXXXXX` failed with Permission denied and build.sh exited. This
test runs the real selection block out of build.sh as an account that cannot write in the shared root (the
candidate is mode 0555, which is the same situation from this account's side) and checks:

  1  a candidate this account cannot write in is skipped, never fatal
  2  the per-user root comes before the shared one
  3  the run root is created inside the chosen root and is writable
  4  when no candidate can be used the build names what it tried and does not report a mkdtemp failure
  5  the hard-coded `mkdir -p /tmp/gorci || exit 1` that caused the abort is gone

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BUILD = ROOT / "build.sh"

failures = []


def run(script, env):
    return subprocess.run(["bash", "-c", script], capture_output=True, text=True, env=env)


def block():
    text = BUILD.read_text(encoding="utf-8")
    m = re.search(r"# >>> scratch-root selection\n(.*?)\n# <<< scratch-root selection\n", text, re.S)
    return m.group(1) if m else None


body = block() if BUILD.is_file() else None
if body is None:
    failures.append("5: build.sh carries no scratch-root selection block")
else:
    user = subprocess.run(["id", "-un"], capture_output=True, text=True).stdout.strip()
    work = Path(tempfile.mkdtemp(prefix="gor-scratch-guard-"))
    try:
        shared = work / "shared"   # stands in for /tmp/gorci created by the other account
        mine = work / "mine"
        shared.mkdir()
        mine.mkdir()
        shared.chmod(0o555)        # this account cannot write in it, which is the whole point

        env = dict(os.environ)
        for key in ("GOR_TMP_ROOT", "GOR_SCRATCH_ROOT", "GOR_SCRATCH_ROOTS"):
            env.pop(key, None)
        env["TMPDIR"] = str(work)

        # 1 / 3: the unwritable candidate first, a writable one second.
        env_case = dict(env)
        env_case["GOR_SCRATCH_ROOTS"] = "%s:%s" % (shared, mine)
        r = run("set -e\n" + body + '\nprintf "PICKED=%s\\n" "$GOR_TMP_ROOT"\n', env_case)
        picked = ""
        for line in r.stdout.splitlines():
            if line.startswith("PICKED="):
                picked = line.split("=", 1)[1].strip()
        if r.returncode != 0:
            failures.append(
                "1: the selection exited %d when one candidate was unusable: %s"
                % (r.returncode, (r.stderr or r.stdout).strip()[:300])
            )
        elif not picked.startswith(str(mine)):
            failures.append("1: an unwritable root was not skipped (picked %r)" % picked)
        elif not os.path.isdir(picked) or not os.access(picked, os.W_OK):
            failures.append("3: the run root %r is not a writable directory" % picked)
        else:
            try:
                (Path(picked) / "probe").mkdir()
                if not (Path(picked) / "probe").is_dir():
                    failures.append("3: a directory inside the run root %r did not appear" % picked)
            except OSError as exc:
                failures.append("3: a directory cannot be made inside the run root %r: %s" % (picked, exc))

        # 2: the default list puts this account's own root ahead of the shared one.
        env_case = dict(env)
        env_case["GOR_TMP_ROOT"] = str(work / "preset")  # keeps the block from making a real run root
        r = run("set -e\n" + body + "\ngor_scratch_candidate_list\n", env_case)
        lines = [line.strip() for line in r.stdout.splitlines() if line.strip()]
        own = "/tmp/gorci-%s" % user
        if r.returncode != 0:
            failures.append("2: the candidate list did not print: %s" % (r.stderr.strip()[:300]))
        elif own not in lines:
            failures.append("2: the default list carries no per-user root %r: %s" % (own, lines))
        elif "/tmp/gorci" not in lines:
            failures.append("2: the default list dropped the shared root entirely: %s" % lines)
        elif lines.index(own) > lines.index("/tmp/gorci"):
            failures.append("2: the shared root is tried before the per-user one: %s" % lines)

        # 4: nothing usable is reported as what was tried, not as a mkdtemp failure.
        env_case = dict(env)
        env_case["GOR_SCRATCH_ROOTS"] = str(shared)
        r = run("set -e\n" + body + '\nprintf "PICKED=%s\\n" "${GOR_TMP_ROOT:-}"\n', env_case)
        said = (r.stderr + r.stdout)
        if r.returncode == 0:
            failures.append("4: a run root was created although no candidate was writable")
        elif "cannot create a scratch root this account can write in" not in said:
            failures.append("4: the refusal does not say what it tried: %s" % said.strip()[:300])
        elif "mkdtemp" in said:
            failures.append("4: the refusal is still a mkdtemp failure: %s" % said.strip()[:300])
    finally:
        shared.chmod(0o755)
        shutil.rmtree(work, ignore_errors=True)

# 5: the line that aborted the owner's update.
text = BUILD.read_text(encoding="utf-8") if BUILD.is_file() else ""
if "mkdir -p /tmp/gorci || { echo 'cannot create the scratch root /tmp/gorci'" in text:
    failures.append("5: build.sh still aborts when /tmp/gorci is not writable")

if failures:
    print("SCRATCH ROOT GUARD FAIL")
    for f in failures:
        print("  " + f)
    sys.exit(1)
print("SCRATCH ROOT GUARD ok: 1, 2, 3, 4, 5 hold")
