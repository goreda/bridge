#!/usr/bin/env python3
"""Synthetic film-grain proxy frames: a seed, a size and a grain amount, no media bytes."""
import argparse, hashlib

def make(seed, w, h, amount):
    x = (seed * 2654435761) & 0xFFFFFFFF
    px = []
    for _ in range(w * h):
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        base = (x >> 23) & 0x7F
        noise = ((x >> 11) & 0xFF) - 127
        px.append(max(0, min(255, base + int(noise * amount / 100.0))))
    return bytes(px)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--seed', type=int, default=11)
    ap.add_argument('--width', type=int, default=720)
    ap.add_argument('--height', type=int, default=480)
    ap.add_argument('--amount', type=int, default=40)
    ap.add_argument('--count', type=int, default=3)
    a = ap.parse_args()
    for i in range(a.count):
        b = make(a.seed, a.width, a.height, a.amount)
        print("frame=%d seed=%d w=%d h=%d amount=%d digest=%s" % (i, a.seed, a.width, a.height, a.amount, hashlib.sha256(b).hexdigest()[:16]))
    print("frames=%d class=grain-proxy" % a.count)

main()
