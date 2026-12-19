#!/usr/bin/env python3
"""A region table is checked for the bar it must find and the picture it must keep."""
import sys

HEADER = ["frame", "kind", "y0", "y1", "x0", "x1"]

def main():
    path = sys.argv[1]
    rows = [l.rstrip("\n").split("\t") for l in open(path, encoding="utf-8") if l.strip()]
    if rows[0] != HEADER:
        print("REFUSED BAD_HEADER %r" % (rows[0],)); return 2
    body, fails = rows[1:], 0
    by_frame = {}
    for r in body:
        if len(r) != len(HEADER):
            print("REFUSED BAD_FIELD_COUNT %d" % len(r)); fails += 1; continue
        f, kind, y0, y1, x0, x1 = r
        if kind not in ("bar", "picture"):
            print("REFUSED BAD_KIND %r" % kind); fails += 1; continue
        try:
            vals = (int(y0), int(y1), int(x0), int(x1))
        except ValueError:
            print("REFUSED BAD_NUMBER frame=%s" % f); fails += 1; continue
        if vals[1] <= vals[0] or vals[3] <= vals[2]:
            print("REFUSED EMPTY_REGION frame=%s kind=%s" % (f, kind)); fails += 1; continue
        by_frame.setdefault(f, {"bar": [], "picture": []})[kind].append(vals)
    for f, d in sorted(by_frame.items()):
        if not d["bar"]:
            print("REFUSED NO_BAR_FOUND frame=%s" % f); fails += 1
        if not d["picture"]:
            print("REFUSED NO_PICTURE_REGION frame=%s" % f); fails += 1
            continue
        p = d["picture"][0]
        for b in d["bar"]:
            overlap = min(b[1], p[1]) - max(b[0], p[0])
            if overlap > 0:
                print("REFUSED BAR_OVERLAPS_PICTURE frame=%s bar=%s picture=%s" % (f, b, p)); fails += 1
        area_p = (p[1] - p[0]) * (p[3] - p[2])
        if area_p < 0.5 * 720 * 480:
            print("REFUSED PICTURE_TOO_SMALL frame=%s area=%d" % (f, area_p)); fails += 1
    print("REGIONS_OK frames=%d" % len(by_frame))
    return 1 if fails else 0

sys.exit(main())
