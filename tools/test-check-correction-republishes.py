#!/usr/bin/env python3
"""Three arms for check-correction-republishes.py. Rule 52: the legitimate work
this rule must not refuse is written into the test beside the work it refuses."""
import os, subprocess, sys, tempfile

CHECK = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                     "check-correction-republishes.py")

DECL = ("> **Product names are held by the desk.** The per-name list is held in\n"
        "> the private record with the rows, not here.\n")

ARMS = [
    ("republication is red",
     DECL + "\n| Row | state |\n| 1ns-1 | open, fixes Widget.swift |\n", 1),
    ("correction with the tokens gone is green",
     DECL + "\n| Row | state |\n| 1ns-1 | open, 3 names in the private record |\n", 0),
    ("a file with no declaration is out of scope",
     "| Row | state |\n| 1ns-1 | open, fixes Widget.swift |\n", 0),
    ("a Sources/ path is a token too",
     DECL + "\nrow: Sources/GorAVCAtomics/Core.swift\n", 1),
]

def main():
    ok = 0
    for name, body, want in ARMS:
        d = tempfile.mkdtemp()
        p = os.path.join(d, "NOTE.md")
        with open(p, "w", encoding="utf-8") as fh:
            fh.write(body)
        r = subprocess.run([sys.executable, CHECK, p], capture_output=True, text=True)
        got = r.returncode
        good = got == want
        ok += good
        print(("PASS " if good else "FAIL ") + f"{name} want={want} got={got}")
        if not good:
            print("  " + r.stdout.strip().replace("\n", "\n  "))
    print(f"CORRECTION_REPUBLISHES_TEST {ok}/{len(ARMS)}")
    return 0 if ok == len(ARMS) else 1

if __name__ == "__main__":
    sys.exit(main())
