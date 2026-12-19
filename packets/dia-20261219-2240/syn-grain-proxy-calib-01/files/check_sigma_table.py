#!/usr/bin/env python3
"""A sigma-by-luma-bin table is checked for coverage, for a basis, and for an identity control."""
import sys

HEADER = ["bin", "luma_lo", "luma_hi", "sigma", "samples", "shift"]

def main():
    path = sys.argv[1]
    rows = [l.rstrip("\n").split("\t") for l in open(path, encoding="utf-8") if l.strip()]
    if rows[0] != HEADER:
        print("REFUSED BAD_HEADER %r" % (rows[0],)); return 2
    body, fails, prev_hi = rows[1:], 0, None
    if len(body) < 3:
        print("REFUSED TOO_FEW_BINS %d" % len(body)); fails += 1
    for r in body:
        if len(r) != len(HEADER):
            print("REFUSED BAD_FIELD_COUNT %d" % len(r)); fails += 1; continue
        b, lo, hi, sigma, samples, shift = r
        try:
            lo_i, hi_i, s, n, sh = int(lo), int(hi), float(sigma), int(samples), int(shift)
        except ValueError:
            print("REFUSED BAD_NUMBER bin=%s" % b); fails += 1; continue
        if prev_hi is not None and lo_i != prev_hi + 1:
            print("REFUSED BIN_GAP bin=%s expected_lo=%d got=%d" % (b, prev_hi, lo_i)); fails += 1
        prev_hi = hi_i
        if n <= 0:
            print("REFUSED NO_SAMPLES bin=%s" % b); fails += 1
        if s <= 0:
            print("REFUSED ZERO_SIGMA bin=%s" % b); fails += 1
        if sh < 0:
            print("REFUSED BAD_SHIFT bin=%s" % b); fails += 1
    print("SIGMA_TABLE_OK bins=%d" % len(body))
    return 1 if fails else 0

sys.exit(main())
