# measure_1ns93.py: plain vs input -ss 0 vs output -ss 0 for the four mp3 files on both CLIs.
import subprocess, numpy as np
N71='/tmp/rt83/src/ffmpeg'; F813='/opt/instinct/media/bin/ffmpeg'
def dec(cli, path, mode):
    if mode=='out':
        cmd=[cli,'-v','error','-i',path,'-ss','0']
    elif mode=='in0':
        cmd=[cli,'-v','error','-ss','0','-i',path]
    else:
        cmd=[cli,'-v','error','-i',path]
    subprocess.run(cmd+['-f','f32le','-acodec','pcm_f32le','-ac','1','-ar','48000','-y','/tmp/rt93/_o.f32'],capture_output=True)
    return np.fromfile('/tmp/rt93/_o.f32',dtype='<f4')
def diffstats(a,b):
    n=min(len(a),len(b)); d=a[:n]-b[:n]; neq=np.flatnonzero(d!=0); extra=abs(len(a)-len(b))
    if len(neq)==0 and extra==0: return None
    if len(neq)==0: return dict(count=0,extra=extra)
    pk=np.abs(d[neq]).max(); rms=np.sqrt((d[neq].astype(np.float64)**2).mean())
    return dict(count=len(neq),first=int(neq[0]),last=int(neq[-1]),peak=20*np.log10(pk),rms=20*np.log10(rms),extra=extra)
def bestshift(a,b):
    best=None
    for s in range(-2048,2049):
        if s>=0: x,y=a[s:],b[:len(a)-s]
        else: x,y=a[:len(b)+s],b[-s:]
        n=min(len(x),len(y))
        if n<=0: continue
        tot=np.count_nonzero(x[:n]!=y[:n])+len(a)+len(b)-2*n
        if best is None or tot<best[1]: best=(s,int(tot),int(n))
    return best
def offset_vs_master(out, m):
    best=None
    for s in range(-2048,4097):
        if s>=0:
            n=min(len(m),len(out)-s); x,y=m[:n],out[s:s+n]
        else:
            n=min(len(m)+s,len(out)); x,y=m[-s:-s+n],out[:n]
        if n<48000: continue
        r=float(np.sqrt(((x[:48000].astype(np.float64)-y[:48000].astype(np.float64))**2).mean()))
        if best is None or r<best[1]: best=(s,r)
    return best
master={'sine':np.fromfile('/tmp/rt93/sine.f32',dtype='<f4'),'sig2':np.fromfile('/tmp/rt93/sig2.f32',dtype='<f4')}
for sig in ('sine','sig2'):
    for shape in ('xing','noxing'):
        p=f'/tmp/rt93/{sig}_{shape}.mp3'
        for cli,cl in ((N71,'n7.1'),(F813,'8.1.3')):
            pl=dec(cli,p,'plain'); i0=dec(cli,p,'in0'); o0=dec(cli,p,'out0')
            print(f'{sig} {shape} {cl}: plain {len(pl)} in0 {len(i0)} out0 {len(o0)}')
            print(f'  plain-vs-in0: {diffstats(pl,i0) or "bit-identical"}; best shift {bestshift(pl,i0)}')
            print(f'  plain-vs-out0: {diffstats(pl,o0) or "bit-identical"}; offset vs master {offset_vs_master(pl,master[sig])}')
