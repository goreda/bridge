#!/usr/bin/env python3
"""Prints the ffprobe json of an exported file and the adjacent-frame difference (mean absolute luma difference of frame i and i+1, from ffmpeg-decoded 8-bit gray frames).
Usage: export_headless_driver_report.py <file> <expected frames> <width> <height>. Exit 0 = probes, expected frame count; 5 = not."""
import json, subprocess, sys

def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, **kw)

def main():
    path, want, w, h = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
    p = run(["ffprobe", "-v", "error", "-count_frames", "-show_format", "-show_streams", "-of", "json", path])
    if p.returncode:
        print("ffprobe failed:", p.stderr.decode()[-300:]); return 5
    info = json.loads(p.stdout)
    print(json.dumps(info, indent=1))
    v = [s for s in info["streams"] if s.get("codec_type") == "video"]
    got = int(v[0].get("nb_read_frames", -1)) if v else -1
    print(f"frames: probed {got}, expected {want}; stream size {v[0].get('width')}x{v[0].get('height')}" if v else "no video stream")
    d = run(["ffmpeg", "-v", "error", "-i", path, "-f", "rawvideo", "-pix_fmt", "gray", "-"])
    raw = d.stdout; n = w * h; frames = [raw[i * n:(i + 1) * n] for i in range(len(raw) // n)]
    diffs = []
    for a, b in zip(frames, frames[1:]):
        diffs.append(sum(abs(x - y) for x, y in zip(a[::97], b[::97])) / len(a[::97]))   # every 97th sample: a fixed subsample, same for every pair
    if diffs:
        same = sum(1 for x in diffs if x < 0.05)   # below 0.05 = the same picture (codec noise only)
        print(f"adjacent-frame mean abs luma difference over {len(diffs)} pairs (subsample 1/97): min {min(diffs):.3f} max {max(diffs):.3f} mean {sum(diffs)/len(diffs):.3f}; identical pairs (diff < 0.05) {same}")
        print("diffs:", " ".join(f"{x:.2f}" for x in diffs))
    else:
        print("no decodable frames")
    ok = bool(v) and got == want and len(frames) == want and bool(diffs) and all(x >= 0.05 for x in diffs)
    print("REPORT", "ok" if ok else "NOT ok (frame count wrong or identical adjacent frames)")
    return 0 if ok else 5

sys.exit(main())
