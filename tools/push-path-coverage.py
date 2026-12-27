#!/usr/bin/env python3
"""How many of the pushes to main went through the push script, which is the only path that runs the gates.

The server requires no check on main, so the gate binds only what goes through tools/bridge-push.sh. This measures that
coverage rather than asserting it: M is every push to main in the window, read from the repository's own history of
pushes; Y is the ones this desk recorded as going through the script. A coverage below all of them is printed as
partial, with the reason, because "the gate exists" and "the gate ran" are different sentences.
"""
import datetime
import os
import pathlib
import subprocess
import sys

RECORD = pathlib.Path(os.environ.get("BRIDGE_PUSH_RECORD", str(pathlib.Path.home() / ".bridge-push-record.tsv")))


def recorded():
    if not RECORD.exists():
        return set()
    return {l.split("\t")[0].strip() for l in RECORD.read_text(encoding="utf-8").split("\n") if l.strip()}


def pushed_since(hours=24):
    out = subprocess.run(["git", "log", "--format=%H %cI", "--since=%d.hours.ago" % hours, "origin/main"],
                         capture_output=True, text=True).stdout
    return [l.split()[0] for l in out.split("\n") if l.strip()]


def main():
    m = pushed_since()
    y = [s for s in m if s in recorded()]
    print("push_path_coverage=%d/%d reason=%s" % (len(y), len(m),
          "push_path_partial" if len(y) < len(m) else "push_path_complete"))
    if not RECORD.exists() or not RECORD.read_text(encoding="utf-8").strip():
        print("  no push has been recorded yet, so the %d in the window are unmeasurable rather than ungated: "
              "coverage starts at the first push that goes through the script" % len(m))
    if len(y) < len(m):
        print("  the %d without a record were pushed by something other than tools/bridge-push.sh, or by a clone that "
              "keeps no record; the gates ran only on the %d that went through it" % (len(m) - len(y), len(y)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
