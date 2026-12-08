#!/usr/bin/env python3
"""in2-75 (a)+(c): first three packet pts per file, where each seek lands, and whether seek + new decoder context is exact (PCM compare as in in2-73).
Seek targets (PyAV InputContainer.seek on the audio stream, offset in stream time_base units, backward=True unless noted):
  seek0, seek_start_time, seek_firstpkt (pts of the first packet, negative included), seek_neg (-(2**40)), seek0_anyframe (any_frame=True), seek0_fwd (backward=False)
Compare: pass 1 = decode whole file from open (no drain); pass 2 = after the seek, packets go to a NEW decoder context (the codec context of a second, untouched open).
Usage: measure_in2_75.py SIGDIR"""
import sys, os, glob
import numpy as np, av

def lsb(f):
    a = f.to_ndarray(); ch = f.layout.nb_channels
    x = a.astype(np.float64) if f.format.is_planar else a.reshape(-1, ch).T.astype(np.float64)
    n = f.format.name
    if n.startswith(("flt", "dbl")): x = x * 32768.0
    elif n.startswith("s32"): x = x / 65536.0
    return x

def decode(c, s, ctx):
    out = []
    for p in c.demux(s):
        if p.size == 0: break
        for f in ctx.decode(p): out.append(lsb(f))
    return np.concatenate(out, axis=1) if out else np.zeros((2, 0))

def firsts(path, n=3):
    c = av.open(path); s = c.streams.audio[0]; r = []
    for p in c.demux(s):
        if p.size == 0: break
        r.append(p.pts)
        if len(r) >= n: break
    c.close(); return r

def land(c, s, t, backward=True, any_frame=False):
    c.seek(t, stream=s, backward=backward, any_frame=any_frame)
    for p in c.demux(s):
        if p.size == 0: return None
        return p.pts

def status(a, b):
    n = min(a.shape[1], b.shape[1])
    if a.shape[1] == b.shape[1] and np.array_equal(a, b): return "ID"
    if np.array_equal(a[:, :n], b[:, :n]): return f"ID+len{b.shape[1]-a.shape[1]:+d}"
    d = np.abs(a[:, :n] - b[:, :n]); first = int(np.argwhere(d > 0)[:, 1].min())
    return f"DIFF first {first} max {d.max():.0f} len{b.shape[1]-a.shape[1]:+d}"

if __name__ == "__main__":
    print(f"PyAV {av.__version__}; libs {av.library_versions}")
    for path in sorted(glob.glob(os.path.join(sys.argv[1], "*"))):
        name = os.path.basename(path)
        c = av.open(path); s = c.streams.audio[0]
        fp = firsts(path); st = s.start_time if s.start_time is not None else 0
        targets = [("seek0", 0, True, False), ("seek_start_time", st, True, False), ("seek_firstpkt", fp[0], True, False),
                   ("seek_neg", -(2**40), True, False), ("seek0_anyframe", 0, True, True), ("seek0_fwd", 0, False, False)]
        print(f"\n# {name} codec={s.codec_context.name} time_base={s.time_base} start_time={s.start_time} first3 pts={fp}")
        c.close()
        for lab, t, bw, af in targets:
            c = av.open(path); s = c.streams.audio[0]
            try:
                p1 = decode(c, s, s.codec_context)
                ln = land(c, s, t, bw, af)       # where the seek lands
                c.seek(t, stream=s, backward=bw, any_frame=af)
                fresh = av.open(path); fs = fresh.streams.audio[0]
                p2 = decode(c, s, fs.codec_context)
                fresh.close()
                res = status(p1, p2)
            except Exception as e:
                ln, res = None, f"ERR {type(e).__name__}: {e}"
            c.close()
            print(f"  {lab:16s} target {t:>16} lands pts {str(ln):>6} first? {'YES' if ln == fp[0] else 'no ':3s} | seek+newctx: {res}")
