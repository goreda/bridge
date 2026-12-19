#!/usr/bin/env python3
"""Desk checker for the export speed scenarios. Standard library only.

Reads the fixture lines, recomputes the four values, compares each with its scenario's max, and prints the four
verdicts. It reads values out of the lines rather than being told them, so a fixture that moves moves the verdict.
"""
import json, re, sys, os

HERE = os.path.dirname(os.path.abspath(__file__))

def number(pattern, text, name):
    m = re.search(pattern, text)
    if not m:
        print("REFUSED %s is not in the line" % name)
        sys.exit(1)
    return float(m.group(1))

def main():
    render = open(os.path.join(HERE, "fixtures", "render-cost.log")).read()
    encoder = open(os.path.join(HERE, "fixtures", "encoder-cost.log")).read()
    frame_step = number(r"frame-step=([0-9.]+)", render, "frame-step")
    encode = number(r"encode=([0-9.]+)", render, "encode")
    readback = number(r"readback=([0-9.]+)", render, "readback")
    sws = number(r"sws=([0-9.]+)", encoder, "sws")
    values = {
        "export.frame.wall_ms": round(frame_step + encode, 1),
        "export.encode.libavcodec": encode,
        "export.render.readback": readback,
        "export.convert.sws": sws,
    }
    scenarios = json.load(open(os.path.join(HERE, "scenarios", "export-speed.json")))["scenarios"]
    rows = ["scenario\tvalue\tmax\tverdict"]
    for s in scenarios:
        v = values.get(s["surface"])
        if v is None:
            rows.append("%s\tGAP\t%s\tGAP" % (s["id"], s["expect"]["max"]))
            continue
        verdict = "GREEN" if v <= s["expect"]["max"] else "RED"
        rows.append("%s\t%s\t%s\t%s" % (s["id"], v, s["expect"]["max"], verdict))
    print("\n".join(rows))
    return 0

if __name__ == "__main__":
    sys.exit(main())
