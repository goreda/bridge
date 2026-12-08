# bracket_1ns91.py: n7.1 input -ss (accurate) landing on sine_adts.aac (3 s) for
# t in {0.01, 0.05, 0.1, 0.2, 0.3, 1.0666, 1.0667, 1.1, 2.0} via unique bit-exact
# window match of the last 1024 output samples against plain.
import subprocess, numpy as np
N71='/tmp/rt83/src/ffmpeg'
def dec(path, t):
    subprocess.run([N71,'-v','error','-ss',str(t),'-i',path,'-f','f32le','-acodec','pcm_f32le','-ac','1','-ar','48000','-y','/tmp/_x.f32'],capture_output=True)
    return np.fromfile('/tmp/_x.f32',dtype='<f4')
subprocess.run([N71,'-v','error','-i','/tmp/rt89/sine_adts.aac','-f','f32le','-acodec','pcm_f32le','-ac','1','-ar','48000','-y','/tmp/_pl.f32'],capture_output=True)
plain=np.fromfile('/tmp/_pl.f32',dtype='<f4')
for t in (0.01,0.05,0.1,0.2,0.3,1.0666,1.0667,1.1,2.0):
    o=dec('/tmp/rt89/sine_adts.aac', t); w=o[-1024:]
    base=None
    for k in range(0,len(plain)-len(w)+1):
        if np.array_equal(plain[k:k+len(w)],w): base=k-(len(o)-1024); break
    print(f"t={t}: landing {base} (true {int(t*48000)}) len {len(o)}")
