# heads_1ns91.py: for rows with a correct landing, first index from which the tail
# is bit-exact vs plain at the landing offset, plus head peak/RMS in dBFS.
import subprocess, numpy as np
N71='/tmp/rt83/src/ffmpeg'; F813='/opt/instinct/media/bin/ffmpeg'
def run(cli, path, mode, t, plain):
    if mode=='out':
        cmd=[cli,'-v','error','-i',path,'-ss',str(t)]
    elif mode=='in-noacc':
        cmd=[cli,'-v','error','-noaccurate_seek','-ss',str(t),'-i',path]
    else:
        cmd=[cli,'-v','error','-ss',str(t),'-i',path]
    subprocess.run(cmd+['-f','f32le','-acodec','pcm_f32le','-ac','1','-ar','48000','-y','/tmp/_h.f32'],capture_output=True)
    o=np.fromfile('/tmp/_h.f32',dtype='<f4')
    base=int(round(t*48000))
    if mode=='in-noacc': base=(base//1024)*1024
    d=o-plain[base:base+len(o)]
    neq=np.flatnonzero(d!=0)
    if len(neq)==0: return base,0,None,True
    head=int(neq[-1])+1; hd=d[:head]
    return base,head,(20*np.log10(np.abs(hd).max()),20*np.log10(np.sqrt((hd.astype(np.float64)**2).mean()))),False
for sig,path in (('sine','/tmp/rt89/sine_adts.aac'),('sig2','/tmp/rt89/sig2_adts.aac')):
    for cli,cl in ((N71,'n7.1'),(F813,'8.1.3')):
        subprocess.run([cli,'-v','error','-i',path,'-f','f32le','-acodec','pcm_f32le','-ac','1','-ar','48000','-y','/tmp/_pl.f32'],capture_output=True)
        plain=np.fromfile('/tmp/_pl.f32',dtype='<f4')
        for t in (0,0.001,0.5,1.0):
            for m in ('in','in-noacc','out'):
                base,head,stats,exact=run(cli,path,m,t,plain)
                s='exact from 0' if exact else f'head {head} samples ({head/48:.1f} ms), peak {stats[0]:.1f} RMS {stats[1]:.1f} dBFS, then bit-exact'
                print(f'{sig} {cl} {m} t={t}: content offset {base}; {s}')
