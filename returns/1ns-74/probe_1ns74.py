#!/usr/bin/env python3
# 1ns-74: decode, seek(0), decode again; sha256 of decoded samples per pass.
# PyAV 17.1.0 (bundled libav*); uniform resample to packed s16 stereo 48000.
import sys, hashlib, json
import av

def decode_all(path):
    c = av.open(path)
    s = c.streams.audio[0]
    rs = av.AudioResampler(format='s16', layout='stereo', rate=48000)
    h = hashlib.sha256()
    data = []
    for frame in c.decode(s):
        for r in rs.resample(frame):
            data.append(bytes(r.planes[0]))
    for r in rs.resample(None):  # flush
        data.append(bytes(r.planes[0]))
    blob = b''.join(data)
    c.close()
    return blob

def decode_seek0(path):
    c = av.open(path)
    s = c.streams.audio[0]
    rs = av.AudioResampler(format='s16', layout='stereo', rate=48000)
    for frame in c.decode(s):   # initial decode, discarded: establishes decoder state
        for _ in rs.resample(frame):
            pass
    rs.resample(None)
    c.seek(0)                   # seek to position 0 within the same session
    rs2 = av.AudioResampler(format='s16', layout='stereo', rate=48000)
    data = []
    for frame in c.decode(s):
        for r in rs2.resample(frame):
            data.append(bytes(r.planes[0]))
    for r in rs2.resample(None):
        data.append(bytes(r.planes[0]))
    blob = b''.join(data)
    c.close()
    return blob

path = sys.argv[1]
b1 = decode_all(path)
b2 = decode_seek0(path)
d1 = hashlib.sha256(b1).hexdigest()
d2 = hashlib.sha256(b2).hexdigest()
equal = b1 == b2
first = -1
if not equal:
    n = min(len(b1), len(b2))
    for i in range(0, n, 2):
        if b1[i:i+2] != b2[i:i+2]:
            first = i // 2
            break
    if first < 0:
        first = n // 2  # one blob is a prefix of the other
print(json.dumps({
    'file': path, 'samples_initial': len(b1)//2, 'samples_seek0': len(b2)//2,
    'sha256_initial': d1, 'sha256_seek0': d2, 'equal': equal,
    'first_diff_sample': first}))
