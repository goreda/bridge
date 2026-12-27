#!/usr/bin/env python3
"""Proof that the push script and the coverage counter read one record file, and that the write is reachable.

Two failures this catches, both seen on 2026-12-27: the writer's default and the reader's default were different
paths, so a count of "no push recorded" was read as "no push went through the script"; and the write sat after the
success branch's `exit 0`, so it could never run. A counter that reports zero because its writer is unreachable is
measuring the writer, not the pushes.
"""
import importlib.util
import os
import pathlib
import re
import sys

SCRIPT = pathlib.Path("tools/bridge-push.sh")
COUNTER = pathlib.Path("tools/push-path-coverage.py")


def shell_default():
    text = SCRIPT.read_text(encoding="utf-8")
    m = re.search(r'^BRIDGE_PUSH_RECORD="\$\{BRIDGE_PUSH_RECORD:-(.+?)\}"\s*$', text, re.M)
    if not m:
        raise SystemExit("PUSH_RECORD_PATH_RED the push script has no single-line default for the record file")
    return m.group(1).replace("$HOME", os.path.expanduser("~"))


def counter_default():
    spec = importlib.util.spec_from_file_location("coverage", COUNTER)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return str(mod.RECORD)


def write_is_reachable():
    text = SCRIPT.read_text(encoding="utf-8")
    if "record_push()" not in text:
        return False, "no record_push function"
    call = text.find("record_push\n")
    exit0 = text.find("exit 0")
    if call == -1:
        return False, "record_push is defined but never called"
    if exit0 != -1 and exit0 < call:
        return False, "the success branch exits before the record is written"
    return True, "called before the success branch exits"


def main():
    a, b = shell_default(), counter_default()
    if a != b:
        print("PUSH_RECORD_PATH_RED writer=%s reader=%s" % (a, b))
        return 1
    ok, why = write_is_reachable()
    if not ok:
        print("PUSH_RECORD_PATH_RED path=%s write=%s" % (a, why))
        return 1
    print("PUSH_RECORD_PATH_OK path=%s writer=bridge-push.sh reader=push-path-coverage.py write=%s" % (a, why))
    return 0


if __name__ == "__main__":
    sys.exit(main())
