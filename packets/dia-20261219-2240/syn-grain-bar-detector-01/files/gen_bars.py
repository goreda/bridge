#!/usr/bin/env python3
"""Synthetic frames with letterbox bars outside the picture, described rather than shipped as media."""
import argparse, json

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--seed', type=int, default=5)
    ap.add_argument('--count', type=int, default=3)
    ap.add_argument('--width', type=int, default=720)
    ap.add_argument('--height', type=int, default=480)
    ap.add_argument('--bar', type=int, default=60)
    a = ap.parse_args()
    frames = []
    for i in range(a.count):
        frames.append({"frame": i, "width": a.width, "height": a.height,
                       "bars": [{"y0": 0, "y1": a.bar}, {"y0": a.height - a.bar, "y1": a.height}],
                       "picture": {"y0": a.bar, "y1": a.height - a.bar, "x0": 0, "x1": a.width},
                       "seed": a.seed + i})
    print(json.dumps({"frames": frames, "count": a.count}, indent=1))

main()
