# measure_1ns95.py: plain vs input -ss 0 vs output -ss 0 for wav/flac/ogg/m4a on both CLIs.
import subprocess, numpy as np
N71='/tmp/rt83/src/ffmpeg'; F813='/opt/instinct/media/bin/ffmpeg'
def dec(cli, path, mode):
    if mode=='out': cmd=[cli,'-v','error','-i',path,'-ss','0']
    elif mode=='in0': cmd=[cli,'-v','error','-ss','0','-i',path]
    else: cmd=[cli,'-v','error','-i',path]
    subprocess.run(cmd+['-f','f32le','-acodec','pcm_f32le','-ac','1','-ar','48000','-y','/tmp/rt95/_o.f32'],capture_output=True)
    return np.fromfile('/tmp/rt95/_o.f32',dtype='<f4')
def diffstats(a,b):
    n=min(len(a),len(b)); d=a[:n]-b[:n]; neq=np.flatnonzero(d!=0); extra=abs(len(a)-len(b))
    if len(neq)==0 and extra==0: return None
    if len(neq)==0: return f'0 differing in overlap, length diff {extra}'
    pk=np.abs(d[neq]).max(); rms=np.sqrt((d[neq].astype(np.float64)**2).mean())
    return f'{len(neq)} differing ({int(neq[0])}..{int(neq[-1])}), peak {20*np.log10(pk):.1f} RMS {20*np.log10(rms):.1f} dBFS, length diff {extra}'
def bestshift(a,b):
    best=None
    for s in range(-2048,2049):
        if s>=0: x,y=a[s:],b[:len(a)-s]
        else: x,y=a[:len(b)+s],b[-s:]
        n=min(len(x),len(y))
        if n<=0: continue
        tot=int(np.count_nonzero(x[:n]!=y[:n]))+len(a)+len(b)-2*n
        if best is None or tot<best[1]: best=(s,tot,n)
    s,tot,n=best
    if s>=0: x,y=a[s:],b[:len(a)-s]
    else: x,y=a[:len(b)+s],b[-s:]
    n2=min(len(x),len(y))
    exact = np.array_equal(x[:n2],y[:n2]) and len(a)==len(b)
    return f'shift {s}, mismatches {tot}, bit-identical after shift: {exact}'
for sig in ('sine','sig2'):
    for codec,ext in (('wav','wav'),('flac','flac'),('vorbis','ogg'),('alac','m4a')):
        p=f'/tmp/rt95/{sig}.{ext}'
        for cli,cl in ((N71,'n7.1'),(F813,'8.1.3')):
            pl=dec(cli,p,'plain'); i0=dec(cli,p,'in0'); o0=dec(cli,p,'out0')
            print(f'{sig} {codec} {cl}: plain {len(pl)} in0 {len(i0)} out0 {len(o0)}')
            print(f'  plain-vs-in0: {diffstats(pl,i0) or "bit-identical"}; {bestshift(pl,i0)}')
            print(f'  plain-vs-out0: {diffstats(pl,o0) or "bit-identical"}')
