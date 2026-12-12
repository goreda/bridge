#!/usr/bin/env python3
"""The enum-switch print is a product part: this is its test, and it is checked by numbers.

The print was wrong twice in two nights - once it read only the first name on a combined
case line, once it read no name at all on a multi-case line and invented an enum from a
nested type's case lines. Reading the print again would not have caught either. So each
fixture under tools/tests/enum-switches/ carries the verdict and the counts it must
produce, and this runner compares the print's output with that line.

Usage:
    python3 tools/test-enum-switches.py [--checker PATH]

    ENUM_SWITCH_TESTS_OK n=<fixtures>
    MISMATCH <fixture>: expected <...> got <...>

Exit 0 only when every fixture matches.
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FIXTURES = os.path.join(HERE, "tests", "enum-switches")
EXPECT = re.compile(r"^//\s*EXPECT:\s*(.+?)\s*$", re.M)


def main(argv):
    checker = os.path.join(HERE, "check-enum-switches.py")
    if "--checker" in argv:
        checker = argv[argv.index("--checker") + 1]
    fixtures = sorted(f for f in os.listdir(FIXTURES) if f.endswith(".swift"))
    if not fixtures:
        print("MISMATCH no fixtures under %s" % FIXTURES)
        return 1
    bad = 0
    for name in fixtures:
        path = os.path.join(FIXTURES, name)
        expected = EXPECT.search(open(path, encoding="utf-8").read())
        if not expected:
            print("MISMATCH %s: no EXPECT line" % name)
            bad += 1
            continue
        want = expected.group(1)
        run = subprocess.run([sys.executable, checker, path],
                             capture_output=True, text=True)
        got = (run.stdout or "").strip()
        # the print puts the file path after the verdict; the fixture states the verdict
        # and the counts, which is what the print has to get right
        got = got.replace(path + " ", "").replace(path, "")
        if want.startswith("ENUM_SWITCH_OK"):
            # the counts are the point, so the whole line has to match
            ok = got.startswith(want)
        else:
            ok = want in got
        if not ok:
            print("MISMATCH %s: expected %r got %r" % (name, want, got))
            bad += 1
    if bad:
        return 1
    print("ENUM_SWITCH_TESTS_OK n=%d" % len(fixtures))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
