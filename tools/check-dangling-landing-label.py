#!/usr/bin/env python3
"""A landing-target label with nothing after it is a field that reads as filled and is not.

The desk writes the label by hand - no generator emits it - so a check is the only enforcement there is. A row whose status
cell ends with `landing target:` and no value is refused: the cell says a target was declared and declares none, which is the
same fault as a baseline that hides a count.
"""
import argparse
import pathlib
import re
import sys
import gate_line

DANGLING = re.compile(r"landing\s+target:\s*$", re.I)


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--dispatch", default="docs/DISPATCH.tsv")
    a = ap.parse_args()
    text = pathlib.Path(a.dispatch).read_text(encoding="utf-8")
    lines = [l for l in text.split("\n") if l.strip()]
    head = lines[0].split("\t")
    i = head.index("status")
    bad = 0
    checked = 0
    for l in lines[1:]:
        cells = l.split("\t")
        if len(cells) <= i:
            continue
        checked += 1
        if DANGLING.search(cells[i].rstrip()):
            print("DANGLING_LANDING_LABEL %s" % cells[0])
            bad += 1
    print("DANGLING_LANDING_LABEL rows=%d dangling=%d" % (checked, bad))
    if bad:
        print("DANGLING_LANDING_LABEL_RED")
        return 1
    # 2026-12-25 (main): bare pass token; the count was printed on the line above and not on the verdict line.
    print(gate_line.ok("DANGLING_LANDING_LABEL", checked, dangling=0) if checked else gate_line.nothing("DANGLING_LANDING_LABEL", "no dispatch rows in scope"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
