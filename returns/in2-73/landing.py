#!/usr/bin/env python3
"""in2-73: where does seek lands? First packet pts/size on open vs after seek(0), seek(start_time), seek(first packet pts) (PyAV, backward). Usage: landing.py FILE..."""
import sys, av
def firsts(c, s, n=2):
    out = []
    for p in c.demux(s):
        if p.size == 0: break
        out.append(p.pts)
        if len(out) >= n: break
    return out
for path in sys.argv[1:]:
    c = av.open(path); s = c.streams.audio[0]
    opened = firsts(c, s, 3)
    res = {}
    for name, t in (("seek0", 0), ("seek_start_time", s.start_time or 0), ("seek_firstpkt", opened[0])):
        c.seek(t, stream=s, backward=True, any_frame=False)
        res[name] = firsts(c, s, 2)
    c.close()
    print(f"{path.split('/')[-1]:20s} start_time={s.start_time} open={opened} " + " ".join(f"{k}->{v}" for k, v in res.items()))
