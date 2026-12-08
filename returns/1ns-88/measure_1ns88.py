import numpy as np
def load(p): return np.fromfile(p, dtype='<f4')

def scan(plain, other, lo=-2048, hi=2048):
    best = None
    for s in range(lo, hi+1):
        a = plain[max(0,-s):]; b = other[max(0,s):]
        k = min(len(a), len(b))
        if k <= 0: continue
        r = float(np.sqrt(((b[:k]-a[:k])**2).mean()))
        if best is None or r < best[1]: best = (s, r)
    return best[0]

def metrics(plain, other, s, thr=1e-7):
    a = plain[max(0,-s):]; b = other[max(0,s):]
    k = min(len(a), len(b)); a, b = a[:k], b[:k]
    d = b - a
    nz = np.flatnonzero(np.abs(d) > thr)
    if len(nz) == 0: return (0, 0.0, None, [])
    first, last = int(nz[0]), int(nz[-1])
    peak = 20*np.log10(np.abs(d).max())
    rows = []
    for name, sl in (("first100ms", slice(first, min(first+4800, k))), ("wholespan", slice(first, last+1))):
        dd = d[sl]; sig = a[sl]
        rms = 20*np.log10(np.sqrt((dd**2).mean()) + 1e-300)
        rel = rms - 20*np.log10(np.sqrt((sig**2).mean()) + 1e-300)
        rows.append((name, rms, rel))
    return (len(nz), (last-first+1)/48.0, peak, rows)

print('| signal | pair (shift) | window | frames | ms | peak dBFS | RMS dBFS | relative dB |')
print('|---|---|---|---|---|---|---|---|')
for sig in ('sine', 'sig2'):
    plain = load(f'aac_{sig}_plain_n71.f32')
    for tag, path in (('-ss 0', f'aac_{sig}_ss0_n71.f32'),
                      ('-ss 0.0213333', f'aac_{sig}_ss1024_n71.f32'),
                      ('-ss 0.0426667', f'aac_{sig}_ss2048_n71.f32')):
        other = load(path)
        # (a) lengths and first/last differing at shift 0
        k = min(len(plain), len(other))
        nz = np.flatnonzero(np.abs(other[:k]-plain[:k]) > 1e-7)
        print(f"# (a) {sig} {tag}: plain n={len(plain)}, other n={len(other)}, delta={len(other)-len(plain)}, first={int(nz[0])}, last={int(nz[-1])}")
        sbest = scan(plain, other)
        # bit-identity check at best shift
        a = plain[max(0,-sbest):]; b = other[max(0,sbest):]
        kk = min(len(a), len(b))
        ident = bool(np.array_equal(a[:kk], b[:kk])) and len(plain)==len(other)
        print(f"# (d) {sig} {tag}: best shift s={sbest:+d} (plain[k] vs other[k+s]); bit-identical at best shift: {ident}")
        for s, lab in ((0, 'shift 0'), (sbest, f'best shift {sbest:+d}')):
            frames, ms, peak, rows = metrics(plain, other, s)
            for name, rms, rel in rows:
                print(f"| {sig} | {tag} ({lab}) | {name} | {frames} | {ms:.1f} | {peak:.1f} | {rms:.1f} | {rel:+.1f} |")
        # >0.5 LSB range at shift 0
        nz2 = np.flatnonzero(np.abs(other[:k]-plain[:k]) > 1.5e-5)
        print(f"# (d) {sig} {tag} shift0: >0.5 LSB diffs: {len(nz2)}, range [{int(nz2[0])},{int(nz2[-1])}] = {(nz2[-1]-nz2[0]+1)/48:.1f} ms" if len(nz2) else f"# (d) {sig} {tag} shift0: no >0.5 LSB diffs")
