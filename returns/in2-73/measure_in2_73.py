#!/usr/bin/env python3
"""in2-73: reconcile in2-71 (prefix, seek, bit-exact for mp3/ac3/eac3) with 1ns-102 (full decode to the end, seek(0), extra head frames).
PyAV + its bundled ffmpeg libs only. No product code. One variable changes at a time from the two base methods:
  base71  = depth prefix,       target stream origin, raw decoder output, same open context, seek+flush
  base102 = depth full+drain,   target 0,             resampled to s16 stereo 48k per pass (a fresh AudioResampler per pass), same context
Variables: depth {prefix, full_nodrain, full_drain}; seek target {zero, start_time, firstpkt}; seek flags {backward, forward};
           resampler {raw, s16 per pass}; container (file list); file length and signal (file list); reopen = noise floor.
Usage: measure_in2_73.py SIGDIR   (prints one line per file x variant, then the tables)
"""
import sys, os, glob, collections
import numpy as np
import av
from av.audio.resampler import AudioResampler

def to_lsb(frame):
    a = frame.to_ndarray(); ch = frame.layout.nb_channels
    x = a.astype(np.float64) if frame.format.is_planar else a.reshape(-1, ch).T.astype(np.float64)
    n = frame.format.name
    if n.startswith("flt") or n.startswith("dbl"): x = x * 32768.0
    elif n.startswith("s32"): x = x / 65536.0
    return x

def decode(c, s, depth, resample, need):
    """One pass from the current demux position. depth: prefix | full_nodrain | full_drain."""
    rs = AudioResampler(format="s16", layout="stereo", rate=48000) if resample else None
    out, got = [], 0
    for pkt in c.demux(s):
        if pkt.size == 0 and depth != "full_drain": break   # the NULL/flush packet is never sent unless depth is full_drain
        for f in pkt.decode():
            if rs is not None:
                for r in rs.resample(f):
                    a = r.to_ndarray().reshape(-1, 2).T.astype(np.float64); out.append(a); got += a.shape[1]
            else:
                a = to_lsb(f); out.append(a); got += a.shape[1]
        if depth == "prefix" and got >= need: break
    return np.concatenate(out, axis=1) if out else np.zeros((2, 0))

def find_shift(a, b, L=4000, W=16384, K=6000):
    if b.shape[1] < W + L or a.shape[1] < W + L + K: return None
    ref = b[:, W:W+L]
    for k in sorted(range(-K + 1, K), key=abs):
        if W + k >= 0 and a.shape[1] >= W + k + L and np.array_equal(ref, a[:, W+k:W+k+L]): return k
    return None

def classify(a, b):
    n = min(a.shape[1], b.shape[1])
    if np.array_equal(a[:, :n], b[:, :n]):
        return "ID" if a.shape[1] == b.shape[1] else f"ID+len({b.shape[1]-a.shape[1]:+d})"
    d = np.abs(a[:, :n] - b[:, :n]); first = int(np.argwhere(d > 0)[:, 1].min()); mx = float(d.max())
    k = find_shift(a, b)
    ln = b.shape[1] - a.shape[1]
    if k is not None:
        # b[W] == a[W+k]: b has -k extra head samples when k < 0
        return f"HEAD{-k:+d}" + (f" len{ln:+d}" if ln else "") + f" (first {first}, max {mx:.1f})"
    return f"DIFF first {first} max {mx:.1f} len{ln:+d}"

def seek_target(c, s, kind):
    if kind == "zero": return 0
    if kind == "start_time": return s.start_time if s.start_time is not None else 0
    pk = next(p for p in av.open(c.name).demux(av.open(c.name).streams.audio[0]) if p.size > 0) if False else None
    c2 = av.open(c.name); s2 = c2.streams.audio[0]
    p = next(p for p in c2.demux(s2) if p.size > 0); v = p.pts; c2.close(); return v

def one(path, depth, target, backward, resample, mode, need):
    c = av.open(path); s = c.streams.audio[0]
    p1 = decode(c, s, depth, resample, need)
    if mode == "reopen":
        c.close(); c = av.open(path); s = c.streams.audio[0]
    else:
        t = seek_target(c, s, target)
        c.seek(t, stream=s, backward=backward, any_frame=False)
    p2 = decode(c, s, depth, resample, need)
    c.close()
    return classify(p1, p2), p1.shape[1], p2.shape[1]

if __name__ == "__main__":
    print(f"PyAV {av.__version__}; libs {av.library_versions}")
    sig = sys.argv[1]
    files = sorted(glob.glob(os.path.join(sig, "*")))
    V = []  # (label, depth, target, backward, resample, mode)
    for depth in ("prefix", "full_nodrain", "full_drain"):
        for target in ("zero", "start_time", "firstpkt"):
            V.append((f"{depth}/{target}/raw", depth, target, True, False, "seek"))
    for depth in ("prefix", "full_drain"):
        V.append((f"{depth}/zero/fwd/raw", depth, "zero", False, False, "seek"))
        V.append((f"{depth}/zero/s16", depth, "zero", True, True, "seek"))
        V.append((f"{depth}/reopen/raw", depth, "zero", True, False, "reopen"))
    V.append(("full_drain/reopen/s16", "full_drain", "zero", True, True, "reopen"))
    res = collections.OrderedDict()
    for path in files:
        name = os.path.basename(path)
        c = av.open(path); s = c.streams.audio[0]
        dur = float(c.duration / 1e6) if c.duration else 0.0
        info = f"start_time={s.start_time} time_base={s.time_base} dur={dur:.2f}s codec={s.codec_context.name} fmt={s.codec_context.format.name}"
        c.close()
        need = int(48000 * (3.0 if dur > 4 else 1.5))   # prefix = about half the file: 3 s of 6 s, 1.5 s of 3 s
        print(f"\n# {name}  {info}  prefix need {need} samples")
        for (lab, depth, target, bw, rsm, mode) in V:
            r, n1, n2 = one(path, depth, target, bw, rsm, mode, need)
            res[(name, lab)] = r
            print(f"  {lab:26s} pass1 {n1:7d} pass2 {n2:7d}  {r}")
    print("\n=================== TABLE (pass 2 vs pass 1; ID = bit-identical; HEAD+n = pass 2 has n extra head samples then equals pass 1; DIFF = other) ===================")
    cols = [v[0] for v in V]
    for lab in cols:
        print(f"\n--- variant {lab}")
        for path in files:
            name = os.path.basename(path)
            print(f"  {name:22s} {res[(name, lab)]}")
