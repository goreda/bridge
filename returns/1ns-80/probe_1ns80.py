import av, hashlib, numpy as np, sys
from av.audio.resampler import AudioResampler

FILES = {'aac': '/tmp/rt74/gen_aac.m4a', 'mp3': '/tmp/rt74/gen_mp3.mp3', 'opus': '/tmp/rt74/gen_opus.ogg'}
HEAD = 400  # per-channel samples; stereo s16 -> 1600 bytes

def pack(frames):
    return b''.join(bytes(f.planes[0]) for f in frames) if False else frames

def decode_p1(path):
    # as 1ns-74: default threads, AudioResampler s16/stereo/48000
    c = av.open(path)
    res = AudioResampler(format='s16', layout='stereo', rate=48000)
    out = []
    for fr in c.decode(audio=0):
        for r in res.resample(fr):
            out.append(r.to_ndarray().tobytes())
    c.close()
    return b''.join(out)

def decode_p2(path):
    # thread_count=1, no resampler: native format, convert outside (numpy)
    c = av.open(path)
    st = c.streams.audio[0]
    st.codec_context.thread_count = 1
    out = []
    for fr in c.decode(audio=0):
        a = fr.to_ndarray()  # (ch, n) for planar, (1, n*ch) packed
        if a.ndim == 2 and a.shape[0] == 1 and fr.format.is_planar is False:
            a = a.reshape(-1, fr.layout.nb_channels).T
        if a.shape[0] == 1:
            a = np.repeat(a, 2, axis=0)  # mono -> stereo
        if fr.format.name in ('fltp', 'flt'):
            a = np.clip(a * 32768.0, -32768, 32767).astype('<i2')
        elif fr.format.name in ('s16p', 's16'):
            a = a.astype('<i2')
        else:
            a = a.astype('<i2')
        out.append(np.ascontiguousarray(a.T).tobytes())  # interleaved stereo s16
    c.close()
    return b''.join(out)

def report(codec, variant, blobs):
    digs = [hashlib.sha256(b).hexdigest() for b in blobs]
    heads = [hashlib.sha256(b[:1600]).hexdigest() for b in blobs]
    distinct = len(set(digs)); dh = len(set(heads))
    first = '-'
    if distinct > 1:
        base = blobs[0]
        for i, b in enumerate(blobs[1:], 2):
            if b != base:
                n = min(len(base), len(b))
                k = next((j for j in range(n) if base[j] != b[j]), n)
                first = f'byte {k} (run {i} vs 1); sample {k//4} stereo'
                break
    print(f'| {codec} | {variant} | 8 | {distinct} (head: {dh}) | {first} |')
    print(f'   digests: {digs[0][:16]} uniq={sorted(set(d[:8] for d in digs))}')

print('| codec | variant | runs | distinct digests | first differing sample |')
print('|---|---|---|---|---|')
for codec, path in FILES.items():
    report(codec, 'P1 PyAV default+resampler', [decode_p1(path) for _ in range(8)])
    report(codec, 'P2 PyAV t1 native+numpy', [decode_p2(path) for _ in range(8)])
