#!/usr/bin/env python3
"""A deterministic 2160-class frame source: no media bytes, only a seed and a size."""
import argparse, hashlib

def frame_bytes(seed, index, width, height):
    n = width * height
    x = (seed * 2654435761 + index * 40503) & 0xFFFFFFFF
    out = bytearray()
    for _ in range(n):
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        out.append((x >> 16) & 0xFF)
    return bytes(out)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--seed', type=int, default=7)
    ap.add_argument('--count', type=int, default=5)
    ap.add_argument('--width', type=int, default=3840)
    ap.add_argument('--height', type=int, default=2160)
    a = ap.parse_args()
    total = 0
    for i in range(a.count):
        b = frame_bytes(a.seed, i, a.width, a.height)
        total += len(b)
        print("frame=%d w=%d h=%d px=%d digest=%s" % (i, a.width, a.height, a.width * a.height, hashlib.sha256(b).hexdigest()[:16]))
    print("frames=%d total_bytes=%d" % (a.count, total))

main()
