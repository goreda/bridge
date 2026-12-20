#!/usr/bin/env python3
"""60 s P30 fixture (derived from carrier66 ci/fixture-native.py a466cbaf: only the 180 s duration changed in recipe -t, both lavfi durations and the shape check). Own spec and pins; never relabel the 180 s fixture."""
import argparse,subprocess,hashlib,pathlib,json
from fractions import Fraction

def recipe():
 return ['-nostdin','-v','error','-f','lavfi','-i','testsrc2=size=1280x720:rate=30:duration=60','-f','lavfi','-i','sine=frequency=997:sample_rate=48000:duration=60','-map','0:v:0','-map','1:a:0','-c:v','mpeg4','-q:v','4','-pix_fmt','yuv420p','-c:a','pcm_s16le','-ac','2','-ar','48000','-t','60','-map_metadata','-1','-fflags','+bitexact','-flags:v','+bitexact','-flags:a','+bitexact']
def sha(p):
 h=hashlib.sha256()
 with open(p,'rb') as f:
  for b in iter(lambda:f.read(1048576),b''):h.update(b)
 return h.hexdigest()
def validate_shape(probe):
 streams=probe['streams']
 assert [(s['codec_type'],s['codec_name']) for s in streams]==[('video','mpeg4'),('audio','pcm_s16le')], 'stream codec/order'
 v,a=streams
 assert (v['width'],v['height'],v['pix_fmt'])==(1280,720,'yuv420p'), 'video shape'
 assert Fraction(v['avg_frame_rate'])==30 and Fraction(v['r_frame_rate'])==30, 'frame rate'
 assert int(a['sample_rate'])==48000 and a['channels']==2 and a.get('channel_layout') in (None,'stereo'), 'audio shape'
 assert probe['format']['format_name']=='matroska,webm' and abs(float(probe['format']['duration'])-60)<.01, 'container/duration'
def tool_identity(ffmpeg,ffprobe):
 return {'ffmpeg':{'path':str(pathlib.Path(ffmpeg).resolve(strict=True)),'sha256':sha(ffmpeg)},
         'ffprobe':{'path':str(pathlib.Path(ffprobe).resolve(strict=True)),'sha256':sha(ffprobe)}}
if __name__=='__main__':
 p=argparse.ArgumentParser()
 for k in ['ffmpeg','ffprobe','ffmpeg-sha256','ffprobe-sha256','out']:p.add_argument('--'+k,required=True)
 a=p.parse_args();out=pathlib.Path(a.out)
 if out.exists():raise SystemExit('refuse existing fixture')
 tools=tool_identity(a.ffmpeg,a.ffprobe)
 assert tools['ffmpeg']['sha256']==a.ffmpeg_sha256 and tools['ffprobe']['sha256']==a.ffprobe_sha256,'tool pin mismatch'
 argv=[a.ffmpeg,*recipe(),str(out)]
 canonical=json.dumps(argv,separators=(',',':'),ensure_ascii=False).encode()
 canonical_recipe=json.dumps(recipe(),separators=(',',':')).encode()
 subprocess.run([a.ffmpeg,*recipe(),str(out)],check=True,timeout=120)
 probe=json.loads(subprocess.check_output([a.ffprobe,'-v','error','-show_format','-show_streams','-of','json',str(out)],timeout=15))
 # Preserve raw pinned probe evidence before validation can refuse the shape.
 out.with_suffix('.probe.json').write_text(json.dumps(probe,indent=2)+'\n')
 preflight={'tools':tools,'probe':probe,'generation_argv':argv,'generation_argv_canonical_sha256':hashlib.sha256(canonical).hexdigest(),'recipe_argv_canonical_sha256':hashlib.sha256(canonical_recipe).hexdigest(),'fixtureSHA256':sha(out),'bytes':out.stat().st_size,'status':'PROBED_PENDING_SHAPE_VALIDATION'}
 out.with_suffix('.receipt.json').write_text(json.dumps(preflight,indent=2)+'\n')
 try:validate_shape(probe)
 except (AssertionError,KeyError,ValueError,TypeError) as error:
  preflight.update(status='SHAPE_REFUSED',error=str(error))
  out.with_suffix('.receipt.json').write_text(json.dumps(preflight,indent=2)+'\n')
  raise
 subprocess.run([a.ffmpeg,'-nostdin','-v','error','-i',str(out),'-f','null','-'],check=True,timeout=120)
 assert tool_identity(a.ffmpeg,a.ffprobe)==tools,'tool identity changed during generation'
 out.with_suffix('.receipt.json').write_text(json.dumps({'tools':tools,'tool_pins_verified_before_and_after':True,'generation_argv':argv,'generation_argv_canonical_sha256':hashlib.sha256(canonical).hexdigest(),'recipe_argv_canonical_sha256':hashlib.sha256(canonical_recipe).hexdigest(),'fixtureSHA256':sha(out),'bytes':out.stat().st_size,'argv':recipe(),'probe':probe,'status':'GENERATED_DECODED_NOT_PLAYBACK','replaces':'new native experiment only, not run57FFV1 byte equality'},indent=2)+'\n')
