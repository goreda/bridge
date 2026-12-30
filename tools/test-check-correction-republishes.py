#!/usr/bin/env python3
"""Three arms for check-correction-republishes.py. Rule 52: the legitimate work
this rule must not refuse is written into the test beside the work it refuses."""
import os, subprocess, sys, tempfile

CHECK = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                     "check-correction-republishes.py")

DECL = ("> **Product names are held by the desk.** The per-name list is held in\n"
        "> the private record with the rows, not here.\n")

ARMS = [
    # The arm the flip needs (main, 2026-12-28 11:53): a document that declares a
    # class privately and still carries a token, refused, WITH THE TOKEN NAMED.
    ("republication is red and the token is named",
     DECL + "\n| Row | state |\n| 1ns-1 | open, fixes Widget.swift |\n", 1,
     "Widget.swift"),
    ("correction with the tokens gone is green",
     DECL + "\n| Row | state |\n| 1ns-1 | open, 3 names in the private record |\n", 0),
    ("a file with no declaration is out of scope",
     "| Row | state |\n| 1ns-1 | open, fixes Widget.swift |\n", 0),
    # The detector must not read a plain denial of presence as a privacy claim (2026-12-28: it did, on a
    # sentence saying one answer "is not here" because its substance was never delivered).
    ("prose saying a thing is not here is not a declaration",
     "`G1188` is not here: its substance was never delivered.\n\n| 1ns-1 | open, fixes Widget.swift |\n", 0),
    ("a Sources/ path is a token too",
     DECL + "\nrow: Sources/GorAVCAtomics/Core.swift\n", 1),
]

def main():
    ok = 0
    for arm in ARMS:
        name, body, want = arm[0], arm[1], arm[2]
        want_token = arm[3] if len(arm) > 3 else None
        d = tempfile.mkdtemp()
        p = os.path.join(d, "NOTE.md")
        with open(p, "w", encoding="utf-8") as fh:
            fh.write(body)
        r = subprocess.run([sys.executable, CHECK, p], capture_output=True, text=True)
        got = r.returncode
        good = got == want and (want_token is None or want_token in r.stdout)
        ok += good
        print(("PASS " if good else "FAIL ") + f"{name} want={want} got={got}")
        if not good:
            if want_token and want_token not in r.stdout:
                print(f"  the refusal did not name the token {want_token}")
            print("  " + r.stdout.strip().replace("\n", "\n  "))
    print(f"CORRECTION_REPUBLISHES_TEST {ok}/{len(ARMS)}")
    print(f"CORRECTION_REPUBLISHES_TEST_RED {ok}/{len(ARMS)}" if ok != len(ARMS)
          else f"CORRECTION_REPUBLISHES_TEST_OK {ok}/{len(ARMS)}")
    return 0 if ok == len(ARMS) else 1

if __name__ == "__main__":
    sys.exit(main())
