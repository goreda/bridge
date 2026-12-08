# cause_1ns93.py: xing plain vs noxing plain shifted +1105 (same frames, only trim differs),
# plus the sine phase-ambiguity residuals at offsets 0, -1200, 1105.
import subprocess, numpy as np
def dec(cli,p):
    subprocess.run([cli,'-v','error','-i',p,'-f','f32le','-acodec','pcm_f32le','-ac','1','-ar','48000','-y','/tmp/rt93/_o.f32'],capture_output=True)
    return np.fromfile('/tmp/rt93/_o.f32',dtype='<f4')
for cli in ('/tmp/rt83/src/ffmpeg','/opt/instinct/media/bin/ffmpeg'):
    for sig in ('sine','sig2'):
        x=dec(cli,f'/tmp/rt93/{sig}_xing.mp3'); n=dec(cli,f'/tmp/rt93/{sig}_noxing.mp3')
        print(sig, cli.split('/')[-3], 'mismatches over 144000 at +1105:', np.count_nonzero(x!=n[1105:1105+len(x)]), '; tail beyond:', len(n)-1105-len(x))
m=np.fromfile('/tmp/rt93/sine.f32',dtype='<f4'); x=dec('/opt/instinct/media/bin/ffmpeg','/tmp/rt93/sine_xing.mp3')
for s in (0,-1200,1105):
    a,b=(m[:len(x)-s],x[s:]) if s>=0 else (m[-s:],x[:len(x)+s])
    n2=min(len(a),len(b))
    print('sine offset',s,'rms',float(np.sqrt(((a[:n2].astype(np.float64)-b[:n2].astype(np.float64))**2).mean())))
