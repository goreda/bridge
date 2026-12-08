#!/usr/bin/env python3
"""in2-75 (b): dump Matroska Cues and the block timeline with a minimal EBML reader (no mkvinfo on this box).
For each file: TimecodeScale, CodecDelay, SeekPreRoll, number of Clusters, first block times, every CuePoint (CueTime, track, cluster position -> which cluster, and that cluster's first block time).
Block time = cluster Timecode + int16 relative timecode (ms at scale 1000000). Usage: mkv_cues.py FILE.mkv..."""
import sys, struct
MASTER = {0x18538067, 0x1C53BB6B, 0xBB, 0xB7, 0x1F43B675, 0xA0, 0x1654AE6B, 0xAE, 0x1549A966}
def vint(b, i, keep):
    f = b[i]; n = 1
    while n <= 8 and not (f & (0x80 >> (n - 1))): n += 1
    v = f if keep else f & ((0x80 >> (n - 1)) - 1)
    for k in range(1, n): v = (v << 8) | b[i + k]
    unknown = (not keep) and v == (1 << (7 * n)) - 1
    return v, n, unknown
def parse(b, i, end, depth, ev, base):
    while i < end:
        eid, n1, _ = vint(b, i, True); sz, n2, unk = vint(b, i + n1, False); s = i + n1 + n2
        e = end if unk else s + sz
        ev.append((eid, s, e, depth))
        if eid in MASTER: parse(b, s, e, depth + 1, ev, base)
        i = e
def uint(b, s, e): return int.from_bytes(b[s:e], "big")
for path in sys.argv[1:]:
    b = open(path, "rb").read(); ev = []; parse(b, 0, len(b), 0, ev, 0)
    seg = next(x for x in ev if x[0] == 0x18538067)[1]
    scale = next((uint(b, s, e) for (i, s, e, d) in ev if i == 0x2AD7B1), 1000000)
    cd = [uint(b, s, e) for (i, s, e, d) in ev if i == 0x56AA]; sp = [uint(b, s, e) for (i, s, e, d) in ev if i == 0x56BB]
    clusters = []; cur = None
    for (i, s, e, d) in ev:
        if i == 0x1F43B675: cur = {"pos": s - 12 - seg if False else None, "start": s, "tc": 0, "blocks": []}; clusters.append(cur)
        elif i == 0xE7 and cur is not None and not cur["blocks"] and cur["tc"] == 0: cur["tc"] = uint(b, s, e)
        elif i in (0xA3, 0xA1) and cur is not None:
            _, n, _ = vint(b, s, False); rel = struct.unpack(">h", b[s + n:s + n + 2])[0]; cur["blocks"].append(cur["tc"] + rel)
    # cluster element start (the ID position) relative to segment data start
    starts = []
    for (i, s, e, d) in ev:
        if i == 0x1F43B675:
            # find the element start: scan back over size vint and id (4 bytes)
            for back in range(5, 13):
                if b[s - back:s - back + 4] == b"\x1f\x43\xb6\x75": starts.append(s - back - seg); break
    for c, st in zip(clusters, starts): c["pos"] = st
    cues = []
    cp = None
    for (i, s, e, d) in ev:
        if i == 0xBB: cp = {"time": None, "trk": None, "pos": None}; cues.append(cp)
        elif i == 0xB3 and cp is not None: cp["time"] = uint(b, s, e)
        elif i == 0xF7 and cp is not None: cp["trk"] = uint(b, s, e)
        elif i == 0xF1 and cp is not None: cp["pos"] = uint(b, s, e)
    print(f"\n# {path.split('/')[-1]}  TimecodeScale={scale} CodecDelay(ns)={cd} SeekPreRoll(ns)={sp} clusters={len(clusters)} cues={len(cues)}")
    for k, c in enumerate(clusters): print(f"  cluster {k}: segpos {c['pos']} timecode {c['tc']} blocks {len(c['blocks'])} first block times {sorted(c['blocks'])[:3]}")
    bypos = {c["pos"]: (k, c) for k, c in enumerate(clusters)}
    for cp in cues[:6]:
        kc = bypos.get(cp["pos"]); 
        print(f"  cue time {cp['time']} track {cp['trk']} -> cluster {kc[0] if kc else '?'} (first block time {min(kc[1]['blocks']) if kc and kc[1]['blocks'] else '?'})")
    print(f"  cue times (all): {[c['time'] for c in cues][:12]}{' ...' if len(cues) > 12 else ''}")
