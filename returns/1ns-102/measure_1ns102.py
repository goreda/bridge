# measure_1ns102.py: plain vs input -ss 0 vs output -ss 0 for aac/mp3/opus/ac3/eac3 in mkv, 8.1.3-instinct.
# Decode to s16le stereo 48 kHz so differences are in LSB. Reports interleaved sample counts
# (frames = samples/2), first differing sample, max abs LSB, best shift.
import subprocess, numpy as np
FF='/opt/instinct/media/bin/ffmpeg'
def dec(path, mode):
    if mode=='out': cmd=[FF,'-v','error','-i',path,'-ss','0']
    elif mode=='in0': cmd=[FF,'-v','error','-ss','0','-i',path]
    else: cmd=[FF,'-v','error','-i',path]
    subprocess.run(cmd+['-f','s16le','-acodec','pcm_s16le','-ac','2','-ar','48000','-y','/tmp/rt102/_o.s16'],capture_output=True)
    return np.fromfile('/tmp/rt102/_o.s16',dtype='<i2')
def diffstats(a,b):
    n=min(len(a),len(b)); d=a[:n].astype(np.int32)-b[:n].astype(np.int32)
    neq=np.flatnonzero(d!=0); extra=abs(len(a)-len(b))
    if len(neq)==0 and extra==0: return 'bit-identical'
    r=f'{len(neq)} differing'
    if len(neq): r+=f', first at sample {int(neq[0])} (frame {int(neq[0])//2}), max abs {int(np.abs(d[neq]).max())} LSB'
    r+=f', length diff {extra} samples'
    return r
def bestshift(a,b):
    best=None
    for s in range(-4096,4097,2):  # stereo: shift in whole frames
        if s>=0: x,y=a[s:],b[:len(a)-s]
        else: x,y=a[:len(b)+s],b[-s:]
        n=min(len(x),len(y))
        if n<=0: continue
        tot=int(np.count_nonzero(x[:n]!=y[:n]))+len(a)+len(b)-2*n
        if best is None or tot<best[1]: best=(s,tot)
    s,tot=best
    if s>=0: x,y=a[s:],b[:len(a)-s]
    else: x,y=a[:len(b)+s],b[-s:]
    n2=min(len(x),len(y))
    exact = np.array_equal(x[:n2],y[:n2]) and len(a)==len(b)
    return f'best shift {s} samples ({s//2} frames), mismatches there {tot}, bit-identical after shift: {exact}'
for codec in ('aac','mp3','opus','ac3','eac3'):
    p=f'/tmp/rt102/{codec}.mkv'
    pl=dec(p,'plain'); i0=dec(p,'in0'); o0=dec(p,'out0')
    print(f'{codec}.mkv: plain {len(pl)} samples ({len(pl)//2} frames), in -ss 0: {len(i0)}, out -ss 0: {len(o0)}')
    print(f'  plain vs in -ss 0:  {diffstats(pl,i0)}; {bestshift(pl,i0)}')
    print(f'  plain vs out -ss 0: {diffstats(pl,o0)}; {bestshift(pl,o0)}')
