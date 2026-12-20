#!/usr/bin/env python3
"""Linux test for the batched radar probe (photon.lua dispatch_radar).

The batched dispatch sends ONE ffmpeg process per contiguous grid run
instead of one "-ss t -vframes 1" probe per grid point. This test proves:

  1. DETERMINISM: two batched runs over the same window produce identical
     per-point signalstats (consumed keys only: YAVG/YHIGH/YLOW/SATAVG/
     HUEAVG/UAVG — the only fields calc_frame_profile reads).
  2. MAPPING: each grid point tk is served the FIRST frame with absolute
     pts >= tk, checked against an independent single-frame extraction
     (a "-ss tk" probe whose FIRST metadata block is the reference; the
     setpts=PTS+<t>/TB pin makes printed pts_time absolute on any build).

Mapping under test: grid point tk takes the FIRST frame with abs pts >= tk.
The OLD per-point probe ("-ss t -vframes 1", last-key-wins parse) printed a
prefetch tail and actually analyzed T+1 or T+2 depending on keyframe backlog
(racy T+0 at <=2fps) — so bit-identity with the old values is impossible;
the batched probe locks the documented "-ss t" frame (accepted one-frame
shift, invisible inside the 0.5s analysis grid).

Requirements: ffmpeg + python3. Exit 0 = PASS.
"""
import re, subprocess, sys, os, tempfile

FFMPEG = os.environ.get("FFMPEG", "ffmpeg")
INTERVAL = 0.5
MARGIN = 5.0
KEYS = ("YAVG", "YHIGH", "YLOW", "SATAVG", "HUEAVG", "UAVG")

SIG = re.compile(r"lavfi\.signalstats\.(\w+)=([\d.]+)")
BLOCK = re.compile(r"frame:\d+\s+pts:(-?\d+)\s+pts_time:([-\d.]+)")

def run_ffmpeg(args):
    p = subprocess.run([FFMPEG, "-filter_threads", "1", "-filter_complex_threads", "1"] + args,
                       capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr

def parse_blocks(out):
    blocks, cur = [], None
    for line in out.splitlines():
        if "lavfi.signalstats." in line:
            m = SIG.search(line)
            if m and cur is not None:
                cur[1][m.group(1)] = m.group(2)
        elif re.search(r"frame:\d+\s+pts:", line):
            m = BLOCK.search(line)
            cur = (float(m.group(2)) if m else None, {})
            blocks.append(cur)
    return blocks

def batch_map(path, run):
    rs = run[0]
    _, out = run_ffmpeg(["-v", "info", "-nostats", "-threads", "1", "-hwaccel", "auto",
                         "-ss", f"{rs:.3f}", "-i", path, "-to", f"{run[-1]+MARGIN:.3f}",
                         "-an", "-sn", "-dn",
                         "-vf", f"setpts=PTS+{rs:.3f}/TB,scale=128:-1,signalstats,metadata=print",
                         "-f", "null", "-"])
    blocks = parse_blocks(out)
    m, bi = {}, 0
    for tk in run:
        while bi < len(blocks) and (blocks[bi][0] is None or blocks[bi][0] < tk):
            bi += 1
        if bi >= len(blocks):
            break
        m[tk] = blocks[bi][1]
    return m

def production_stats(path, t):
    """Reference = the FIRST decoded frame with abs pts >= t (the documented
    "-ss t" intent). The OLD probe racy-prefetches and analyzes T+1/T+2
    instead; the batched probe deliberately locks T+0 (one-frame shift,
    accepted — see the photon.lua parse_radar_batch comment)."""
    _, out = run_ffmpeg(["-v", "info", "-nostats", "-threads", "1", "-hwaccel", "auto",
                         "-ss", f"{t:.3f}", "-i", path, "-to", f"{t+2.0:.3f}", "-an", "-sn", "-dn",
                         "-vf", f"setpts=PTS+{t:.3f}/TB,scale=128:-1,signalstats,metadata=print",
                         "-f", "null", "-"])
    blocks = parse_blocks(out)
    serve = blocks[0] if blocks else None
    return (serve[1] if serve else None), (serve[0] if serve else None)

def grid(a, b):
    out, t = [], a
    while t <= b + 1e-9:
        out.append(round(t, 1))
        t += INTERVAL
    return out

def consumed(vals):
    return {k: vals.get(k) for k in KEYS}

def main():
    here = os.path.dirname(os.path.abspath(__file__))
    tmp = tempfile.mkdtemp(prefix="radar-batch-test-")
    specs = [
        ("synth25.mp4",      ["-f", "lavfi", "-i", "testsrc2=size=320x240:rate=25,format=yuv420p",
                              "-t", "20", "-c:v", "libx264", "-preset", "veryfast", "-g", "50"]),
        ("synth23976.mp4",   ["-f", "lavfi", "-i", "testsrc2=size=320x240:rate=24000/1001,format=yuv420p",
                              "-t", "20", "-c:v", "libx264", "-preset", "veryfast", "-g", "60"]),
        ("synth2fps.mp4",    ["-f", "lavfi", "-i", "testsrc2=size=320x240:rate=2,format=yuv420p",
                              "-t", "20", "-c:v", "libx264", "-preset", "veryfast", "-g", "8"]),
        ("synth1fps.mp4",    ["-f", "lavfi", "-i", "testsrc2=size=320x240:rate=1,format=yuv420p",
                              "-t", "20", "-c:v", "libx264", "-preset", "veryfast", "-g", "4"]),
        ("synth25audio.mp4", ["-f", "lavfi", "-i", "testsrc2=size=320x240:rate=25,format=yuv420p",
                              "-f", "lavfi", "-i", "sine=frequency=440:sample_rate=44100",
                              "-t", "20", "-c:v", "libx264", "-preset", "veryfast", "-g", "50", "-c:a", "aac"]),
    ]
    vids = []
    for name, args in specs:
        p = os.path.join(here, name)
        if not os.path.exists(p):
            p = os.path.join(tmp, name)
            subprocess.run([FFMPEG, "-hide_banner", "-loglevel", "error"] + args + ["-y", p], check=True)
        vids.append(p)

    failures = 0
    for vid in vids:
        name = os.path.basename(vid)
        for (w0, w1) in ((5.0, 13.0), (17.5, 20.5)):
            run = grid(w0, w1)
            m1, m2 = batch_map(vid, run), batch_map(vid, run)
            if set(m1) != set(m2) or any(consumed(m1[t]) != consumed(m2[t]) for t in m1):
                failures += 1
                print(f"FAIL {name} [{w0}..{w1}]: batched run NOT deterministic")
                continue
            bad = []
            for t in (w0, (w0 + w1) / 2):
                ref, ref_pts = production_stats(vid, t)
                if ref is None:
                    if t in m1:
                        bad.append((t, "expected no frame past EOF, got one"))
                    continue
                got = m1.get(t)
                if got is None:
                    bad.append((t, f"unserved, reference frame at pts {ref_pts}"))
                elif consumed(got) != consumed(ref):
                    bad.append((t, f"stats differ: {consumed(got)} vs {consumed(ref)}"))
            if bad:
                failures += 1
                for t, why in bad:
                    print(f"FAIL {name} t={t}: {why}")
            else:
                print(f"PASS {name} [{w0}..{w1}]: deterministic; {len(m1)}/{len(run)} points served "
                      f"(EOF window drops tail points by design); mapping == frame AT t")
    if failures:
        print(f"RESULT: FAIL ({failures})")
        return 1
    print("RESULT: PASS — batched probe is deterministic and serves the same frame a '-ss t' probe intends")
    return 0

if __name__ == "__main__":
    sys.exit(main())
