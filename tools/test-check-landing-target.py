#!/usr/bin/env python3
"""The intake gate's own two directions: a row in scope with no target is red, and the baseline lowers the named count
without ever turning a verdict.

The count is the point. Option (c) took the gate out of the business of failing old rows, and the price of that is that the
old rows must stay visible: the run prints how many live rows have no landing target whether or not the number moved. This
test fails if the line disappears, and it fails if the baseline stops doing anything measurable.
"""
import os
import pathlib
import re
import subprocess
import sys
import tempfile

CHECK = "tools/check-landing-target.py"
COUNT = re.compile(r"landing_target_named_without_a_target=(\d+)")


def run(args, env=None):
    e = dict(os.environ)
    e.pop("LANDING_IN_SCOPE_LINES", None)
    e.update(env or {})
    return subprocess.run([sys.executable, CHECK, *args], capture_output=True, text=True, env=e)


def count_of(red):
    m = COUNT.search(red.stdout)
    return int(m.group(1)) if m else None


def main():
    ok = True

    # Direction 1: a row written under the format, with no target, is red and named.
    with tempfile.TemporaryDirectory() as d:
        p = pathlib.Path(d) / "DISPATCH.tsv"
        p.write_text("card\tstatus\ttarget_tree\n"
                     "a-card-that-names-nothing\tdispatched 09:00, no target\t\n"
                     "a-card-that-names-a-target\tdispatched 09:01, Landing target: gorav "
                     "`Sources/GorAVNativeProbeKit/PacketFeedMachine.swift`, `feed`.\tgorav\n")
        red = run(["--dispatch", str(p), "--baseline", "/dev/null"], {"LANDING_IN_SCOPE_LINES": "2"})
        green = run(["--dispatch", str(p), "--baseline", "/dev/null"], {"LANDING_IN_SCOPE_LINES": "3"})
        named = "a-card-that-names-nothing" in red.stdout and "NO_LANDING_TARGET" in red.stdout
        step_ok = (red.returncode == 1 and "LANDING_TARGET_RED" in red.stdout and named
                   and green.returncode == 0 and "LANDING_TARGET_OK" in green.stdout)
        # the count prints in both, and it does not change when the scope does: the scope decides the verdict, not the number
        step_ok = step_ok and count_of(red) == 1 and count_of(green) == 1
        print(("PASS" if step_ok else "FAIL") + f" in-scope-row-without-a-target-is-red={red.returncode} "
              f"({count_of(red)}) in-scope-row-with-a-target-is-green={green.returncode} ({count_of(green)})")
        ok = ok and step_ok

    # Direction 2: on the real tree the baseline lowers the named count and the verdict is green either way.
    no_base = run(["--baseline", "/dev/null"])
    with_base = run([])
    a, b = count_of(no_base), count_of(with_base)
    step_ok = (no_base.returncode == 0 and with_base.returncode == 0 and a is not None and b is not None
               and b < a and "LANDING_TARGET_OK" in with_base.stdout and "LANDING_TARGET_OK" in no_base.stdout)
    print(("PASS" if step_ok else "FAIL") + f" baseline-lowers-the-count-without-a-verdict "
          f"no-baseline={a} with-baseline={b}")
    ok = ok and step_ok

    print("TEST_CHECK_LANDING_TARGET_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
