import sys, hashlib, json, av
def blob(path, threads):
    c = av.open(path); s = c.streams.audio[0]
    if threads: s.codec_context.thread_count = threads
    rs = av.AudioResampler(format='s16', layout='stereo', rate=48000)
    d = []
    for f in c.decode(s):
        for r in rs.resample(f): d.append(bytes(r.planes[0]))
    for r in rs.resample(None): d.append(bytes(r.planes[0]))
    c.close(); return b''.join(d)
p = sys.argv[1]; t = int(sys.argv[2])
b = blob(p, t)
print(json.dumps({'file': p, 'threads': t, 'n': len(b)//2, 'sha256': hashlib.sha256(b).hexdigest()}))
