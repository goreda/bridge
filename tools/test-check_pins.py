#!/usr/bin/env python3
"""Prove check_pins.py reads the line it names, and never prints a green line it did not earn.

Three cases in a throwaway tree:

  1. a tree that holds the file with the anchor on the named line: PINS_OK with anchors_checked=2;
  2. a tree that holds the file but not the anchor on that line: REFUSED ANCHOR_NOT_ON_LINE;
  3. a tree that holds no such file: REFUSED FILE_NOT_IN_TREE and NO_ANCHOR_CHECKED, and no PINS_OK line - the gap
     a lab named in H-1036 and H-1037, where "zero product anchors checked" still exited 0.
  4. a bare file name - no directory - is a file: the resolver finds it under archive/gor/Resources/vendor, and a
     name with no extension is still refused.
"""
import os
import subprocess
import sys
import tempfile

TOOL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "check_pins.py")
TSV = ("pin\tfile\tline\tanchor\trole\tnote\n"
       "z1\ta/f.lua\t2\tfunction SDR_STATE.write_gamma(now)\ttarget\tthe writer\n"
       "z2\ta/f.lua\t1\tlocal x = 1\tcaller\tthe call site\n")
TASK = "# z1 a/f.lua:2 function SDR_STATE.write_gamma(now)\n# z2 a/f.lua:1 local x = 1\n"


def run(tree):
    with tempfile.TemporaryDirectory() as d:
        tsv = os.path.join(d, "pins.tsv"); task = os.path.join(d, "TASK.md")
        open(tsv, "w").write(TSV); open(task, "w").write(TASK)
        env = dict(os.environ, PRODUCT_TREE=tree)
        r = subprocess.run([sys.executable, TOOL, tsv, task], capture_output=True, text=True, env=env)
        return r.returncode, r.stdout


def main():
    fails = 0
    with tempfile.TemporaryDirectory() as tree:
        os.makedirs(os.path.join(tree, "a"))
        open(os.path.join(tree, "a", "f.lua"), "w").write("local x = 1\nfunction SDR_STATE.write_gamma(now)\n")
        rc, out = run(tree)
        if rc == 0 and "PINS_OK" in out and "anchors_checked=2" in out:
            print("OK case 1: the anchors are read from the lines they name")
        else:
            print("FAIL case 1"); print(out); fails += 1

    with tempfile.TemporaryDirectory() as tree:
        os.makedirs(os.path.join(tree, "a"))
        open(os.path.join(tree, "a", "f.lua"), "w").write("local x = 1\nfunction SDR_STATE.other(now)\n")
        rc, out = run(tree)
        if rc != 0 and "REFUSED ANCHOR_NOT_ON_LINE" in out and "PINS_OK" not in out:
            print("OK case 2: an anchor that is not on its line is refused by name")
        else:
            print("FAIL case 2"); print(out); fails += 1

    with tempfile.TemporaryDirectory() as tree:
        rc, out = run(tree)
        if rc != 0 and "REFUSED FILE_NOT_IN_TREE" in out and "PINS_OK" not in out and "NO_ANCHOR_CHECKED" in out:
            print("OK case 3: a tree without the file refuses, and no green line is printed")
        else:
            print("FAIL case 3"); print(out); fails += 1

    with tempfile.TemporaryDirectory() as tree:
        vendor = os.path.join(tree, "archive", "gor", "Resources", "vendor")
        os.makedirs(vendor)
        open(os.path.join(vendor, "vr180-look.lua"), "w").write("local x = 1\nmp.set_property(\"fov\", 1)\n")
        tsv = ("pin\tfile\tline\tanchor\trole\tnote\n"
               "z1\tvr180-look.lua\t2\tmp.set_property(\"fov\", 1)\ttarget\tthe publication\n"
               "z2\tvr180-look.lua\t1\tlocal x = 1\tcaller\tthe call site\n")
        task = "# z1 vr180-look.lua:2 mp.set_property z2 vr180-look.lua:1 local x = 1\n"
        with tempfile.TemporaryDirectory() as d:
            p1 = os.path.join(d, "pins.tsv"); p2 = os.path.join(d, "TASK.md")
            open(p1, "w").write(tsv); open(p2, "w").write(task)
            env = dict(os.environ, PRODUCT_TREE=tree)
            r = subprocess.run([sys.executable, TOOL, p1, p2], capture_output=True, text=True, env=env)
            if r.returncode == 0 and "anchors_checked=2" in r.stdout:
                print("OK case 4: a bare file name is resolved in the tree and read")
            else:
                print("FAIL case 4"); print(r.stdout); fails += 1
            open(p1, "w").write("pin\tfile\tline\tanchor\trole\tnote\nz1\tvr180-look\t2\tx\ttarget\tn\n")
            r = subprocess.run([sys.executable, TOOL, p1, p2], capture_output=True, text=True, env=env)
            if r.returncode != 0 and "REFUSED BAD_FILE" in r.stdout:
                print("OK case 5: a name with no extension is still refused")
            else:
                print("FAIL case 5"); print(r.stdout); fails += 1

    print("checks=5 fails=%d" % fails)
    print("SELFTEST_OK" if fails == 0 else "SELFTEST_FAIL")
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
