#!/usr/bin/env python3
# 1ns-74 variant B: seek(0) WITH explicit codec flush after the seek
# (player-faithful: av_seek_frame + avcodec_flush_buffers, fresh converter).
import sys, hashlib, json
import av

def blob_from(c, s):
    rs = av.AudioResampler(format='s16', layout='stereo', rate=48000)
    data = []
    for frame in c.decode(s):
        for r in rs.resample(frame):
            data.append(bytes(r.planes[0]))
    for r in rs.resample(None):
        data.append(bytes(r.planes[0]))
    return b''.join(data)

path = sys.argv[1]
c = av.open(path)
s = c.streams.audio[0]
b1 = blob_from(c, s)          # initial decode
c.seek(0)
s.codec_context.flush_buffers()  # reset decoder state after the seek
b2 = blob_from(c, s)          # re-decode after seek(0)+flush
c.close()
d1 = hashlib.sha256(b1).hexdigest(); d2 = hashlib.sha256(b2).hexdigest()
equal = b1 == b2
first = -1
if not equal:
    n = min(len(b1), len(b2))
    for i in range(0, n, 2):
        if b1[i:i+2] != b2[i:i+2]:
            first = i // 2; break
    if first < 0: first = n // 2
print(json.dumps({'file': path, 'samples_initial': len(b1)//2, 'samples_seek0flush': len(b2)//2,
                  'sha256_initial': d1, 'sha256_seek0flush': d2, 'equal': equal,
                  'first_diff_sample': first}))
