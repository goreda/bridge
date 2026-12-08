import subprocess, numpy as np
N71='/tmp/rt83/src/ffmpeg'; F813='/opt/instinct/media/bin/ffmpeg'
FILES={'sine-3s':'/tmp/rt89/sine_adts.aac','sig2-3s':'/tmp/rt89/sig2_adts.aac',
       'sine-6s':'sine_adts_6s.aac','sig2-6s':'sig2_adts_6s.aac'}
def decode(cli, path, mode, t):
    out='/tmp/rt91/_o.f32'
    a=[cli,'-v','error']
    if mode=='in': a+=['-ss',str(t),'-i',path]
    elif mode=='in-acc': a+=['-accurate_seek','-ss',str(t),'-i',path]
    elif mode=='in-noacc': a+=['-noaccurate_seek','-ss',str(t),'-i',path]
    else: a+=['-i',path,'-ss',str(t)]
    a+=['-f','f32le','-acodec','pcm_f32le','-ac','1','-ar','48000','-y',out]
    r=subprocess.run(a,capture_output=True)
    if r.returncode!=0: return None
    return np.fromfile(out,dtype='<f4')
def find_k(plain, o):
    if o is None or len(o)==0: return None
    for off in (1024, 0):
        if len(o) < off+512: continue
        w=o[off:off+512]
        # exact search
        idx=np.flatnonzero(np.lib.stride_tricks.sliding_window_view(plain,len(w))==w).reshape(-1) if False else None
        # simple loop is fast enough at these sizes
        for k in range(0,len(plain)-len(w)+1):
            if plain[k]==w[0] and np.array_equal(plain[k:k+len(w)],w):
                return k-off
    return None
plains={}
for name,path in FILES.items():
    plains[name]=decode(N71,path,'in',0.0) if False else None
# true plain = decode with no -ss at all
def plain_of(cli,path):
    out='/tmp/rt91/_p.f32'
    subprocess.run([cli,'-v','error','-i',path,'-f','f32le','-acodec','pcm_f32le','-ac','1','-ar','48000','-y',out],capture_output=True)
    return np.fromfile(out,dtype='<f4')
import os
print('| file | cli | -ss | mode | pos(samples) | pos(ms) | len(samples) | note |')
print('|---|---|---|---|---|---|---|---|')
for name,path in FILES.items():
    pn71=plain_of(N71,path); p813=plain_of(F813,path)
    print(f'# {name}: plain n71 n={len(pn71)}, plain 8.1.3 n={len(p813)}')
    for t in (0, 0.001, 0.5, 1.0):
        for mode,cli,ref in (('in',N71,pn71),('in-acc',N71,pn71),('in-noacc',N71,pn71),('out',N71,pn71),
                             ('in',F813,p813),('in-noacc',F813,p813),('out',F813,p813)):
            o=decode(cli,path,mode,t)
            if o is None:
                print(f'| {name} | {"n7.1" if cli==N71 else "8.1.3"} | {t} | {mode} | - | - | - | decode failed |')
                continue
            k=find_k(ref,o)
            if k is None:
                print(f'| {name} | {"n7.1" if cli==N71 else "8.1.3"} | {t} | {mode} | no-exact | - | {len(o)} | no exact alignment |')
            else:
                true=int(round(t*48000))
                mark='' if k==true else f' (true {true})'
                print(f'| {name} | {"n7.1" if cli==N71 else "8.1.3"} | {t} | {mode} | {k} | {k/48:.1f} | {len(o)} |{mark}|')
