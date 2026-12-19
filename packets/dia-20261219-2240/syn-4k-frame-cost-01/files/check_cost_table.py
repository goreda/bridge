#!/usr/bin/env python3
"""A returned cost table is checked against the class it claims, not merely counted."""
import sys

HEADER = ["frame", "width", "height", "per_frame_ms"]
W, H = 3840, 2160

def main():
    path = sys.argv[1]
    rows = [l.rstrip("\n").split("\t") for l in open(path, encoding="utf-8") if l.strip()]
    if rows[0] != HEADER:
        print("REFUSED BAD_HEADER %r" % (rows[0],)); return 2
    body, seen, fails = rows[1:], set(), 0
    if len(body) < 3:
        print("REFUSED TOO_FEW_ROWS %d" % len(body)); fails += 1
    for r in body:
        if len(r) != len(HEADER):
            print("REFUSED BAD_FIELD_COUNT %d" % len(r)); fails += 1; continue
        f, w, h, ms = r
        if f in seen:
            print("REFUSED DUPLICATE_FRAME %s" % f); fails += 1; continue
        seen.add(f)
        if (w, h) != (str(W), str(H)):
            print("REFUSED WRONG_CLASS frame=%s %sx%s" % (f, w, h)); fails += 1; continue
        try:
            v = float(ms)
        except ValueError:
            print("REFUSED BAD_NUMBER frame=%s %r" % (f, ms)); fails += 1; continue
        if v <= 0:
            print("REFUSED NON_POSITIVE frame=%s" % f); fails += 1
    print("COST_TABLE_OK rows=%d class=%dx%d" % (len(body), W, H))
    return 1 if fails else 0

sys.exit(main())
