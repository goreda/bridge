# openseek_1ns102.py: decode fully, then seek(0) on the SAME open context and decode again; compare.
import av, numpy as np
from av.audio.resampler import AudioResampler
print('PyAV', av.__version__, 'libavcodec', av.library_versions.get('libavcodec'), 'libavformat', av.library_versions.get('libavformat'))
def decode_all(c, stream):
    rs = AudioResampler(format='s16', layout='stereo', rate=48000)
    out = []
    for packet in c.demux(stream):
        for frame in packet.decode():
            for r in rs.resample(frame):
                out.append(r.to_ndarray().reshape(-1))
    return np.concatenate(out) if out else np.array([], dtype='<i2')
def diffstats(a, b):
    n = min(len(a), len(b)); d = a[:n].astype(np.int32) - b[:n].astype(np.int32)
    neq = np.flatnonzero(d != 0); extra = abs(len(a) - len(b))
    if len(neq) == 0 and extra == 0: return 'bit-identical'
    r = f'{len(neq)} differing'
    if len(neq): r += f', first at sample {int(neq[0])} (frame {int(neq[0])//2}), max abs {int(np.abs(d[neq]).max())} LSB'
    return r + f', length diff {extra} samples'
def bestshift(a, b):
    best = None
    for s in range(-4096, 4097, 2):
        if s >= 0: x, y = a[s:], b[:len(a)-s]
        else: x, y = a[:len(b)+s], b[-s:]
        n = min(len(x), len(y))
        if n <= 0: continue
        tot = int(np.count_nonzero(x[:n] != y[:n])) + len(a) + len(b) - 2*n
        if best is None or tot < best[1]: best = (s, tot)
    s, tot = best
    if s >= 0: x, y = a[s:], b[:len(a)-s]
    else: x, y = a[:len(b)+s], b[-s:]
    n2 = min(len(x), len(y))
    exact = np.array_equal(x[:n2], y[:n2]) and len(a) == len(b)
    return f'best shift {s} samples ({s//2} frames), mismatches {tot}, bit-identical after shift: {exact}'
for codec in ('aac', 'mp3', 'opus', 'ac3', 'eac3'):
    c = av.open(f'/tmp/rt102/{codec}.mkv')
    st = next(s for s in c.streams if s.type == 'audio')
    p1 = decode_all(c, st)          # first pass
    c.seek(0, stream=st)            # seek(0) on the open context: backward seek, flush inside
    p2 = decode_all(c, st)          # second pass
    print(f'{codec}.mkv: pass1 {len(p1)} samples ({len(p1)//2} frames), pass2-after-seek(0) {len(p2)}')
    print(f'  pass1 vs pass2: {diffstats(p1, p2)}; {bestshift(p1, p2)}')
    c.close()
