#!/usr/bin/env python3
"""in2-71 (b): first-pass vs second-pass PCM per codec, with the ffmpeg libraries only (PyAV, no product).
Variants, all decoding the same N seconds from the start of the same signal:
  reopen      : close, open the file again, decode (a new demuxer and a new decoder context)
  seek        : same open container and same decoder context, av_seek_frame to the stream origin (backward) + avcodec_flush_buffers
                (PyAV InputContainer.seek does exactly that pair), decode again
  seek2       : the same, a third pass (a repeat seek on the same context)
  seek+newctx : same open container (seek + flush), but the packets go to a freshly created decoder context
                (a context of an untouched second open of the file), the way the adapter replaces the codec
  seek@first  : like seek, but the target is the pts of the first packet of the file (priming packet included)
  seek@first x2 / seek@first+newctx : repeat seek on the same context / new decoder context
Usage: measure_seek0.py SIGDIR
"""
import sys, os, glob
import numpy as np
import av

def lsb(frame):
    a = frame.to_ndarray()
    fmt = frame.format.name
    ch = frame.layout.nb_channels
    if frame.format.is_planar:
        x = a.astype(np.float64)                      # (ch, n)
    else:
        x = a.reshape(-1, ch).T.astype(np.float64)    # (ch, n)
    if fmt.startswith("flt") or fmt.startswith("dbl"): x = x * 32768.0
    elif fmt.startswith("s32"): x = x / 65536.0
    return x

def decode_prefix(container, stream, ctx, nsec):
    need = int(nsec * stream.codec_context.sample_rate)
    chunks, counts, first_pts, got, pk = [], [], None, 0, []
    for pkt in container.demux(stream):
        if pkt.size == 0: break
        if len(pk) < 2:
            sd = ""
            try: sd = ",".join(f"{k}" for k in pkt.side_data.keys()) if hasattr(pkt, "side_data") and hasattr(pkt.side_data, "keys") else ""
            except Exception as e: sd = f"?{e}"
            pk.append(f"pts={pkt.pts} dts={pkt.dts} dur={pkt.duration} size={pkt.size} side=[{sd}]")
        for f in ctx.decode(pkt):
            if first_pts is None: first_pts = f.pts
            chunks.append(lsb(f)); counts.append(f.samples); got += f.samples
            if got >= need: break
        if got >= need: break
    x = np.concatenate(chunks, axis=1) if chunks else np.zeros((2, 0))
    return dict(pcm=x, counts=counts, first_pts=first_pts, pk=pk, fmt=str(stream.codec_context.format.name))

def origin(stream):
    return stream.start_time if stream.start_time is not None else 0

def find_shift(a, b, L=4000, W=16384, K=6000):
    """Steady-state alignment: k such that b[:, W:W+L] == a[:, W+k:W+k+L] exactly, |k| < K (None if no exact match). Looks past the start-up region, so it says whether the pass is the same signal at a different offset."""
    if b.shape[1] < W + L or a.shape[1] < W + L + K: return None
    ref = b[:, W:W+L]
    for k in sorted(range(-K + 1, K), key=abs):
        if W + k >= 0 and a.shape[1] >= W + k + L and np.array_equal(ref, a[:, W+k:W+k+L]): return k
    return None

def compare(a, b):
    na, nb = a.shape[1], b.shape[1]
    n = min(na, nb)
    d = np.abs(a[:, :n] - b[:, :n])
    bad = np.argwhere(d > 0)
    if len(bad) == 0:
        first = None; mx = 0.0
    else:
        first = int(bad[:, 1].min()); mx = float(d.max())
    ndiff = int((d > 0).any(axis=0).sum())
    sh = None if first is None else find_shift(a, b)
    return dict(n1=na, n2=nb, first=first, maxlsb=mx, ndiff=ndiff, shift=sh)

def run_file(path, nsec):
    c, s = av.open(path), None
    s = c.streams.audio[0]
    p1 = decode_prefix(c, s, s.codec_context, nsec)
    res = {}
    # reopen
    c2 = av.open(path); s2 = c2.streams.audio[0]
    r = decode_prefix(c2, s2, s2.codec_context, nsec); res["reopen"] = (compare(p1["pcm"], r["pcm"]), r); c2.close()
    # seek + flush, same context
    c.seek(origin(s), stream=s, backward=True, any_frame=False)
    r = decode_prefix(c, s, s.codec_context, nsec); res["seek"] = (compare(p1["pcm"], r["pcm"]), r)
    pseek = r
    c.seek(origin(s), stream=s, backward=True, any_frame=False)
    r = decode_prefix(c, s, s.codec_context, nsec); res["seek2"] = (compare(p1["pcm"], r["pcm"]), r)
    res["seek2_vs_seek"] = compare(pseek["pcm"], r["pcm"])
    c.close()
    # seek to the first packet's own pts (what a fresh open delivers first, priming packet included)
    c = av.open(path); s = c.streams.audio[0]
    firstpts = next(p for p in c.demux(s) if p.size > 0).pts
    c.close()
    c = av.open(path); s = c.streams.audio[0]
    pb = decode_prefix(c, s, s.codec_context, nsec)
    c.seek(firstpts, stream=s, backward=True, any_frame=False)
    r = decode_prefix(c, s, s.codec_context, nsec); res["seek@first"] = (compare(pb["pcm"], r["pcm"]), r)
    c.seek(firstpts, stream=s, backward=True, any_frame=False)
    r = decode_prefix(c, s, s.codec_context, nsec); res["seek@first x2"] = (compare(pb["pcm"], r["pcm"]), r)
    c.close()
    c = av.open(path); s = c.streams.audio[0]
    pc = decode_prefix(c, s, s.codec_context, nsec)
    fresh = av.open(path); fs = fresh.streams.audio[0]
    c.seek(firstpts, stream=s, backward=True, any_frame=False)
    r = decode_prefix(c, s, fs.codec_context, nsec); res["seek@first+newctx"] = (compare(pc["pcm"], r["pcm"]), r)
    c.close(); fresh.close()
    # seek + flush, new decoder context
    c = av.open(path); s = c.streams.audio[0]
    pa = decode_prefix(c, s, s.codec_context, nsec)
    fresh = av.open(path); fs = fresh.streams.audio[0]
    c.seek(origin(s), stream=s, backward=True, any_frame=False)
    r = decode_prefix(c, s, fs.codec_context, nsec); res["seek+newctx"] = (compare(pa["pcm"], r["pcm"]), r)
    c.close(); fresh.close()
    return p1, res

if __name__ == "__main__":
    print(f"PyAV {av.__version__}; libs {av.library_versions}")
    sig = sys.argv[1]
    for nsec in (3.0, 0.5):
        print(f"\n===== decode 0..{nsec} s, then seek to the stream origin =====")
        for path in sorted(glob.glob(os.path.join(sig, "*"))):
            p1, res = run_file(path, nsec)
            name = os.path.basename(path)
            print(f"\n# {name}  decoder format {p1['fmt']}  pass1 samples {p1['pcm'].shape[1]} first frame pts {p1['first_pts']} frame sizes {p1['counts'][:3]}..")
            print(f"  first packets pass1: {p1['pk']}")
            for k in ("reopen", "seek", "seek2", "seek+newctx", "seek@first", "seek@first x2", "seek@first+newctx"):
                cmp_, r = res[k]
                print(f"  {k:12s} samples {cmp_['n1']} vs {cmp_['n2']} | first differing sample {cmp_['first']} | max abs LSB {cmp_['maxlsb']:.4f} | differing samples {cmp_['ndiff']} | steady-state shift {cmp_['shift']} | first frame pts {r['first_pts']} | packets {r['pk']}")
            c = res["seek2_vs_seek"]
            print(f"  seek2 vs seek (pass3 vs pass2): first differing {c['first']} max LSB {c['maxlsb']:.4f} differing {c['ndiff']}")
