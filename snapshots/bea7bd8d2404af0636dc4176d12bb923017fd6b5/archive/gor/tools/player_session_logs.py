#!/usr/bin/env python3
"""199bh preparation: owned per-player disk sessions, original paths, shared publisher lock.
Native producers/EOF barriers must call this API before it is a complete integration.
"""
from contextlib import contextmanager
from pathlib import Path
import fcntl,json,os,re,stat,time
import bounded_log_archives
from session_log_paths import NAMES
TOKEN=re.compile(r'^[0-9a-f]{32}$')
LAG=re.compile(r'^gor-wt-lag-[0-9]+-[1-4]\.txt$')
LAGPREV=re.compile(r'^gor-wt-lag-[0-9]+-[1-4]\.txt\.prev$')
STATES=('open','closing','publishing','final','incomplete')
MIN_CAP=256 # session marker plus the reserved refusal receipt
CAPS={'gor_diag.log':20*1024*1024,'gor_direct.log':10*1024*1024}
class SessionError(RuntimeError):pass
def private_dir(path):
 # Real directory (not a link), ours, closed to group and others.
 try:s=os.lstat(path)
 except OSError:return False
 return stat.S_ISDIR(s.st_mode) and s.st_uid==os.getuid() and not s.st_mode&0o077
class Sessions:
 def __init__(self,parent='/tmp',archive_parent=None):
  self.parent=Path(parent).resolve();self.root=bounded_log_archives.owned_root(self.parent)
  self.archive_parent=Path(archive_parent).resolve() if archive_parent is not None else None
 @contextmanager
 def locked(self):
  fd=os.open(self.root/'.lock',os.O_RDWR|os.O_CREAT|os.O_NOFOLLOW,0o600)
  try:fcntl.flock(fd,fcntl.LOCK_EX);yield
  finally:fcntl.flock(fd,fcntl.LOCK_UN);os.close(fd)
 def load(self):
  p=self.root/'player-session.json'
  if p.is_symlink():raise SessionError('unsafe session receipt')
  if not p.exists():return None
  try:r=json.loads(p.read_text())
  except (OSError,ValueError):raise SessionError('corrupt session receipt')
  if not isinstance(r,dict) or not isinstance(r.get('token'),str) or r.get('state') not in STATES or not isinstance(r.get('producers'),dict) or not isinstance(r.get('files'),dict) or not isinstance(r.get('caps'),list) or not isinstance(r.get('errors'),list):raise SessionError('corrupt session receipt')
  return r
 @staticmethod
 def sync_directory(path):
  fd=os.open(path,os.O_RDONLY|getattr(os,'O_DIRECTORY',0)|os.O_NOFOLLOW)
  try:os.fsync(fd)
  finally:os.close(fd)
 def save(self,r):
  # Metadata only, no raw spool. Shared lock serializes this private receipt.
  p=self.root/'player-session.json';q=self.root/'.player-session.pending'
  fd=os.open(q,os.O_WRONLY|os.O_CREAT|os.O_TRUNC|os.O_NOFOLLOW,0o600)
  with os.fdopen(fd,'w') as f:json.dump(r,f);f.flush();os.fsync(f.fileno())
  os.replace(q,p)
  self.sync_directory(self.root)
 @staticmethod
 def regular(p):
  try:s=p.lstat()
  except FileNotFoundError:return None
  if not stat.S_ISREG(s.st_mode) or s.st_nlink!=1:raise SessionError('unowned/unsafe log file: '+p.name)
  return s
 @staticmethod
 def integer(v):return isinstance(v,int) and not isinstance(v,bool)
 def owned_fd(self,p,m,flags):
  # Open without following links, then prove the descriptor is the admitted file.
  try:fd=os.open(p,flags|os.O_NOFOLLOW)
  except OSError:raise SessionError('file replaced')
  try:
   s=os.fstat(fd)
   if not stat.S_ISREG(s.st_mode) or s.st_nlink!=1 or (s.st_dev,s.st_ino)!=(m['dev'],m['ino']):raise SessionError('file replaced')
  except BaseException:os.close(fd);raise
  return fd,s
 def checked(self,token):
  r=self.load()
  if not r or r['token']!=token:raise SessionError('session identity mismatch')
  return r
 def begin(self,token,pid,producers):
  if not isinstance(token,str) or not TOKEN.fullmatch(token) or not self.integer(pid) or pid<=0:raise SessionError('invalid identity')
  if not isinstance(producers,(list,tuple)) or not producers or not all(isinstance(p,str) and p for p in producers) or len(set(producers))!=len(producers):raise SessionError('producer identities required')
  with self.locked():
   old=self.load()
   if self.archive_parent is not None and old:raise SessionError('immutable capture identity')
   if old and old['state'] not in ('final','incomplete'):raise SessionError('previous player not drained')
   paths=[self.parent/n for n in NAMES]+[p for p in self.parent.iterdir() if LAG.fullmatch(p.name)]
   # Validate all before the first rename. Unknown files and symlinks are never adopted.
   for p in paths:
    self.regular(p);self.regular(p.with_name(p.name+'.prev'))
   stale=[q for q in self.parent.iterdir() if LAGPREV.fullmatch(q.name)]
   for q in stale:self.regular(q)
   # Lag names carry a new pid every session; keep only the previous session's rollover like fixed names.
   for q in stale:q.unlink()
   for p in paths:
    if p.exists():os.replace(p,p.with_name(p.name+'.prev'))
   self.sync_directory(self.parent)
   r=dict(token=token,pid=pid,started=time.time(),state='open',producers={p:False for p in producers},files={},caps=[],errors=[])
   if self.archive_parent is not None:r['archive_parent']=str(self.archive_parent)
   self.save(r)
   return r
 def admit_file(self,token,name,producer,cap=None):
  if name not in NAMES and name not in ('app.log','mpv.log','av-session.jsonl','input-session.jsonl') and not LAG.fullmatch(name):raise SessionError('unlisted log')
  cap=CAPS.get(name,10*1024*1024) if cap is None else cap
  if not self.integer(cap) or cap<MIN_CAP:raise SessionError('invalid cap')
  with self.locked():
   r=self.checked(token)
   if r['state']!='open' or producer not in r['producers']:raise SessionError('not admitting work')
   if name in r['files']:
    if r['files'][name]['producer']!=producer:raise SessionError('file owned by another producer')
    return
   p=self.parent/name
   if os.path.lexists(p):raise SessionError('file already exists without session ownership')
   fd=os.open(p,os.O_WRONLY|os.O_CREAT|os.O_EXCL|os.O_NOFOLLOW,0o600)
   marker=('[GOR-SESSION] token='+token+' pid='+str(r['pid'])+'\n').encode()
   with os.fdopen(fd,'wb') as f:f.write(marker);f.flush();os.fsync(f.fileno())
   s=p.stat();r['files'][name]=dict(dev=s.st_dev,ino=s.st_ino,producer=producer,cap=cap);self.save(r)
 def append(self,token,name,data):
  if not isinstance(data,bytes):raise SessionError('bytes required')
  with self.locked():
   r=self.checked(token)
   if r['state'] not in ('open','closing') or name not in r['files']:raise SessionError('not an owned writer')
   m=r['files'][name]
   if r['producers'][m['producer']]:raise SessionError('producer already drained')
   p=self.parent/name
   # Reserve one refusal receipt inside the same cap, never grow beyond it.
   reserve=160
   fd,size=self.owned_fd(p,m,os.O_RDWR)
   with os.fdopen(fd,'r+b') as f:
    if name not in r['caps'] and size.st_size+len(data)<=m['cap']:
     f.seek(0,2);f.write(data);f.flush();return True
    body=m['cap']-reserve;head=body//2;tailcap=body-head
    f.seek(max(head,size.st_size-tailcap));previous=f.read(tailcap)
    tail=(previous+data)[-tailcap:]
    if name not in r['caps'] and size.st_size<head:
     f.seek(0,2);f.write(data[:head-size.st_size])
    dropped=m.get('dropped',0)+max(0,(body if name in r['caps'] else size.st_size)+len(data)-body)
    note=('\nTRUNCATED %d bytes\n'%dropped).encode().ljust(reserve,b' ')
    f.seek(head);f.write(note);f.write(tail);f.truncate();f.flush()
   m['dropped']=dropped
   if name not in r['caps']:r['caps'].append(name)
   self.save(r);return False

 def native_admission(self,token,name,producer):
  self.admit_file(token,name,producer)
  with self.locked():
   r=self.checked(token);m=r['files'][name]
   if r['state']!='open' or m['producer']!=producer or r['producers'][producer]:raise SessionError('not an owned native producer')
   fd,_=self.owned_fd(self.parent/name,m,os.O_RDONLY);os.close(fd)
   return dict(token=token,name=name,producer=producer,dev=m['dev'],ino=m['ino'],cap=m['cap'],stateRoot=str(self.root))
 def native_cap_reached(self,token,name,producer):
  with self.locked():
   r=self.checked(token)
   if r['state'] not in ('open','closing') or name not in r['files']:raise SessionError('not an owned native writer')
   m=r['files'][name]
   if m['producer']!=producer or r['producers'][producer]:raise SessionError('not an owned native producer')
   fd,s=self.owned_fd(self.parent/name,m,os.O_RDONLY)
   with os.fdopen(fd,'rb') as f:
    f.seek(max(0,s.st_size-160));tail=f.read(160)
   #199bi native sink retains bounded head+tail with an exact dropped-byte note.
   fd,s=self.owned_fd(self.parent/name,m,os.O_RDONLY)
   with os.fdopen(fd,'rb') as f:
    f.seek(max(0,(m['cap']-160)//2));note=f.read(160)
   if s.st_size>m['cap'] or not re.search(rb'TRUNCATED [0-9]+ bytes',note):raise SessionError('native truncation note missing')
   if name not in r['caps']:r['caps'].append(name);self.save(r)

 def register(self,token,producer):
  # Children born while the session is open (fallback, restart) join the barrier set.
  # Identity is immutable: a name is never re-registered, even after it drained.
  if not isinstance(producer,str) or not producer:raise SessionError('producer identity required')
  with self.locked():
   r=self.checked(token)
   if r['state']!='open':raise SessionError('not admitting producers')
   if producer in r['producers']:raise SessionError('producer identity already registered')
   r['producers'][producer]=False;self.save(r)
 def closing(self,token):
  with self.locked():
   r=self.checked(token)
   if r['state']!='open':raise SessionError('not open')
   r['state']='closing';self.save(r)
 def drained(self,token,producer):
  with self.locked():
   r=self.checked(token)
   if r['state']!='closing' or producer not in r['producers']:raise SessionError('invalid drain')
   r['producers'][producer]=True;self.save(r)
 def finish(self,token,crash=False):
  try:return self._finish(token,crash=crash)
  except BaseException as error:
   try:
    with self.locked():
     record=self.checked(token)
     if record['state']=='publishing':
      record['state']='incomplete';record['archive_error']=type(error).__name__;record['archive_errno']=getattr(error,'errno',None);self.save(record)
   except BaseException:record={}
   fallback=delivery_record_from_root(self.parent)
   if fallback:record=fallback
   report_delivery_failure(record,getattr(error,'gor_zip_step','crash-finish' if crash else 'normal-finish'),error)
   raise
 def _finish(self,token,crash=False):
  with self.locked():
   r=self.checked(token)
   if not crash and r['state'] not in ('open','closing') and not (r['state']=='incomplete' and r.get('archive_error')):raise SessionError('already finalized')
   if not crash and (r['state'] not in ('closing','incomplete') or not all(r['producers'].values())):raise SessionError('exit/EOF/diag barriers pending')
   entries={};r['errors']=[] # recomputed per attempt, a retry never duplicates
   r.pop('archive_error',None) # prior publication failure is cleared only by a fresh attempt
   for name,m in r['files'].items():
    p=self.parent/name
    try:fd,s=self.owned_fd(p,m,os.O_RDONLY)
    except SessionError:r['errors'].append('file changed '+name);continue
    with os.fdopen(fd,'rb') as f:data=f.read(m['cap']+1) # bounded even if a writer outside the API grew it
    if len(data)>m['cap']:r['errors'].append('file cap exceeded '+name);continue
    # Ownership is explicit. No timestamp cutting, mtime heuristic or legacy scan.
    entries[name]=data
   # Set jsonl-crop-fence (owner 2026-12-05 17:36): the Dia chat takes .json but not .jsonl, so av-session.jsonl and
   # input-session.jsonl could not be sent. Each .jsonl member also goes into the ZIP as a .json copy (one JSON array, one
   # element per line; a line that is not JSON, such as the session marker or a truncation note, is kept as {"text": line}).
   # Set pip-3d (owner 2026-12-05 18:35: "artık jsonl lere gerek yok. onu kaldıralım"): the .json copy replaces the .jsonl
   # member in the ZIP; the raw .jsonl files of the session folder are not touched.
   for jname in [n for n in entries if n.endswith('.jsonl')]:
    entries[jname[:-1]]=jsonl_as_json(entries.pop(jname))
   # Verdict ledger (dia-20261206-1830 item 2, B4): VERDICTS.txt carries this session's verifier counts next to the newest
   # earlier session's. It reads only; a failure here never blocks publication.
   try:entries['VERDICTS.txt']=note_text(entries,r.get('player_id'),r.get('archive_parent'))
   except Exception as error:entries['VERDICTS.txt']=('VERDICTS unavailable: '+type(error).__name__+'\n').encode()
   complete=not crash and not r['caps'] and not r['errors']
   # Status is published inside the ZIP: no device/inode identity, and the state it will end in.
   status=dict(r,complete=complete,state='final' if complete else 'incomplete',files={n:{k:v for k,v in m.items() if k not in ('dev','ino')} for n,m in r['files'].items()})
   entries['player-session-status.json']=json.dumps(status,sort_keys=True).encode()
   # Publisher takes this same flock itself. Release it only after status is frozen;
   # no new begin may replace files until state is published below.
   r['state']='publishing';self.save(r)
  try:
   if 'player_id' in r:output=bounded_log_archives.publish_199bi(entries,parent=Path(r['archive_parent']),identity=r['player_id'],token=token,complete=complete,delivery_parent=DELIVERY_PARENT)
   elif 'archive_parent' in r:output=bounded_log_archives.publish_player(entries,parent=Path(r['archive_parent']),session=token,started=r['started'])
   else:output=bounded_log_archives.publish(entries,parent=self.parent,session=token,started=r['started'])
  except BaseException as error:
   with self.locked():
    current=self.checked(token)
    # Raw ownership and the error stay durable. Do not trap every subsequent
    # player behind an already-drained publication that cannot fit the cap.
    # The same token may retry until the next begin rolls these files to .prev.
    current['state']='incomplete'
    current['archive_error']=type(error).__name__
    current.pop('zip',None)
    self.save(current)
   raise
  if 'player_id' in r:
   import zipfile
   with zipfile.ZipFile(output) as z:complete=complete and json.loads(z.read('STATUS.json'))['status']=='COMPLETE'
  delivery=str(DELIVERY_PARENT/(delivery_stem(r)+'.zip')) if 'player_id' in r else output
  with self.locked():
   current=self.checked(token);current['state']='final' if complete else 'incomplete';current['zip']=output;current['delivery_zip']=delivery;self.save(current)
  if 'player_id' in r:
   retire_delivery_failure(r)
   # Only this allocator-owned directory, after successful checked publication.
   import shutil
   if not crash and (self.parent/'.capture-owner').read_text()=='gor-player-capture-v1':shutil.rmtree(self.parent)
  return output


# Verdict ledger. One family = one verifier line shape in the owner's logs. PASS/FAIL/DIFF are counted per session.
_BUILD=re.compile(r'\[GOR-SESSION\][^\n]*? build=([0-9a-f]{64}|unknown) tree=([0-9a-f]{40}|unknown)')
_FAMILIES=('3D-VERIFIED verification=route_state','3D-SHADER verification=installed_shader','CROP-VERIFY','TRANSITION','camera pip fps','wire 1s')
_PIP_MIN_FPS=14.0
# Any family that writes ` verdict=X` is a verdict, not only the 3D ones: a session carried
# `[cropdetect] CROP-VERIFY ... verdict=PASS verification=crop_bounds` and the 3D-only prefix left
# the family at 0 0 0, which the report then called "no verdict".
# The tag may be written either as `CROP-VERIFY ...` or as `[CROP-VERIFY] ...`: the bracket form was
# matched on the left of the tag only, so a verdict line written `[CROP-VERIFY] crop3d settled: ...
# verdict=FAIL verification=crop_settle` counted as nothing at all (2026-12-19).
# The verdict value may be a call, not only a bare token: the colour stage writes
# `verdict=kind(gor.TransferKind.sdr) decodedSignal=Optional(...)`, and the bare-token pattern left that whole line
# uncounted while the table printed numbers next to a warning (owner bundle 20261219-171508-81eb).
_VERDICT_LINE=re.compile(r'(?:^|[\[\]\s])([A-Z0-9][A-Z0-9-]{1,40})[\]\s].*? verdict=([A-Za-z_][\w.]*)(?:\((?:[^()]|\([^()]*\))*\))?')
_RECOVERED_REV=re.compile(r'3D-RECOVERED[^\n]*?revision=(\d+)')
_RECOVERED_VERDICT=re.compile(r'3D-RECOVERED[^\n]*?verdict=(\w+)')
_STAMP=re.compile(r'^\s*(\d+(?:\.\d+)?)[ \t]')
def _line_stamp(line):
 m=_STAMP.match(line)
 return float(m.group(1)) if m else None
def _repaired_fails(text):
 """Windows in seconds for route_state FAILs a later 3D-RECOVERED verdict=PASS repaired in the same revision.
 A repaired FAIL is a recovery, not a regression (owner 2026-12-14 00:55: FAIL at 181.149801, RECOVERED
 verdict=PASS at 181.361969, same revision; the ledger reported it as `REGRESSION ... FAIL 0->4`)."""
 pending={};windows=[]
 for line in text.splitlines():
  if '3D-RECOVERED' in line:
   m=_RECOVERED_REV.search(line);v=_RECOVERED_VERDICT.search(line)
   if m and v and v.group(1)=='PASS':
    at=_line_stamp(line)
    for start in pending.pop(m.group(1),[]):
     if at is not None and start is not None and at>=start:windows.append(at-start)
   continue
  if ' verdict=FAIL' in line and '3D-VERIFIED' in line and 'verification=route_state' in line:
   m=re.search(r'revision=(\d+)',line)
   if m:pending.setdefault(m.group(1),[]).append(_line_stamp(line))
 return windows
def recovered_counts(text):
 """(count, worst window in seconds) of route_state FAILs repaired inside the same revision."""
 w=_repaired_fails(text)
 return (len(w),max(w) if w else 0.0)
def verdict_counts(text, source=None, sources=None):
 """{family: [pass, fail, diff]} from one session's log text. Verdict lines are keyed per (name, verification): a
 route_state PASS never mixes with an installed_shader FAIL (dia-20261206-1845 item 1)."""
 c={f:[0,0,0,0] for f in _FAMILIES}   # PASS, FAIL, DIFF, OTHER (a verdict that is not one of those three, e.g. verdict=kind(...))
 for line in text.splitlines():
  _count_line(line,c)
 if sources is not None and source:
  # Which file each family's verdict came from: a gate that cannot say where it looked cannot be trusted
  # when it says it found nothing.
  for k,v in c.items():
   if any(v): sources.setdefault(k,set()).add(source)
 repaired=_repaired_fails(text)
 if repaired:
  row=c.setdefault('3D-VERIFIED verification=route_state',[0,0,0,0])
  row[1]=max(0,row[1]-len(repaired))
 return c
def _count_line(line,c):
 """Count one log line into c. True when the line is a verdict this counter understands."""
 if '3D-RECOVERED' in line:return True   # a recovery repairs a FAIL below; it is never a verdict family of its own
 m=_VERDICT_LINE.search(line) if ' verdict=' in line else None
 if m:
  v=re.search(r' verification=(\w+)',line)
  key=m.group(1)+(' verification='+v.group(1) if v else '')
  row=c.setdefault(key,[0,0,0,0])
  row[0 if m.group(2)=='PASS' else 1 if m.group(2)=='FAIL' else 2 if m.group(2)=='DIFF' else 3]+=1
  return True
 if '[CROP-VERIFY]' in line and ' attempt=' in line:
  # Owner report 2026-12-11 23:47, live crop case: a crop line that does not say which rect it
  # applied, which source content edges it compared, and whether the rect came from the content
  # or from the window's aspect is not a verdict, and two sessions read "0 PASS 0 FAIL 0 DIFF"
  # while the crop never matched the picture. A rect derived from the window aspect is a FAIL,
  # never a silent pass, and a line carrying none of the three is unjudgeable, which is also not
  # a pass.
  source=re.search(r'source=(\S+)',line)
  if source and source.group(1)=='window-aspect':
   c.setdefault('CROP-VERIFY',[0,0,0,0])[1]+=1
  elif 'DIFF' in line:
   # An attempt that reports DIFF is an intermediate shot of the settle path, not a failure: the path retries and a
   # later attempt settles PASS. Owner session 20261219-174534-d79a: attempt 1 read aspect 1.7029 and attempt 2
   # 1.3591 against want 1.3463, both DIFF, and attempt 3 settled PASS at 1.3463 - and the ledger printed
   # "REGRESSION: CROP-VERIFY PASS 1->2 FAIL 0->2" for a crop that settled correctly. DIFF is counted as DIFF.
   c.setdefault('CROP-VERIFY',[0,0,0,0])[2]+=1
  elif 'MISSING' in line:
   # A missing crop is still a failure, and it stays one.
   c.setdefault('CROP-VERIFY',[0,0,0,0])[1]+=1
  elif source and re.search(r'rect=(\S+)',line) and re.search(r'edges=(\S+)',line):
   c.setdefault('CROP-VERIFY',[0,0,0,0])[0]+=1
  else:
   c.setdefault('CROP-VERIFY',[0,0,0,0])[1]+=1
  return True
 if '[TRANSITION]' in line and ' out: window=' in line:
  c.setdefault('TRANSITION',[0,0,0,0])[2 if 'DIFF' in line else 0]+=1
  return True
 if '[TRANSITION]' in line and ' in: window=' in line:
  # The entry record of a transition: it says the transition entered and a baseline was taken. Owner session
  # 20261219-191249 carried `[TRANSITION] fullscreen in: window=1003x409 ... during=3d` and the ledger still read
  # "produced no verdict line", because only the `out: window=` comparison was read. The record is neither a pass nor a
  # fail, so it is counted in OTHER - that is what the column is for - and the family is then visibly measured.
  c.setdefault('TRANSITION in',[0,0,0,0])[3]+=1
  return True
 if '[camera] pip fps=' in line:
  m=re.search(r'pip fps=([0-9.]+)',line)
  if m:c['camera pip fps'][0 if float(m.group(1))>=_PIP_MIN_FPS else 1]+=1
  return True
 if '[wire] 1s ' in line:
  c['wire 1s'][0]+=1
  return True
 return False
def _verdict_shaped(line):
 """True for a line that reads as a verdict, whatever family name it carries."""
 return (' verdict=' in line or line.lstrip().startswith('verdict=')
         or ('[CROP-VERIFY]' in line and ' attempt=' in line)
         or ('[TRANSITION]' in line and (' out: window=' in line or ' in: window=' in line)))
def uncounted_verdicts(text):
 """Lines that read as a verdict but that this counter does not count.

 A gate that silently skips a verdict line prints a table that reads like a clean run: the owner's
 20261219-013828-3589 bundle said CROP-VERIFY PASS 0 while the same log carried two PASS lines, and a
 family the counter has never heard of would have left no trace at all. Any such line turns the table red.
 """
 return [line.strip() for line in text.splitlines()
         if _verdict_shaped(line) and not _count_line(line,{})]
_COST=re.compile(r'render cost frames=(\d+) (?:last|final)(\d+) ms/frame: frame-step=([0-9.]+) (?:screenshot|render)=([0-9.]+) (?:readback=([0-9.]+) )?decode=([0-9.]+) encode=([0-9.]+)')
_RASTER=re.compile(r'raster=(\d+)x(\d+)')
_SPEED=re.compile(r'completed frames=(\d+)/(\d+) openToFirstFrame=([0-9.]+)s frameWall=([0-9.]+)s total=([0-9.]+)s video=([0-9.]+)s wallPerVideoMinute=([0-9.]+)s ratioToRealTime=([0-9.]+)x fps=([0-9.]+)')
_PLAN=re.compile(r'plan ok: codec=(\S+) quality=(\S+) mux=(\S+) raster=(\d+)x(\d+)')
_SOURCE=re.compile(r'(?:capture: path=|render start: frames=\d+ raster=\d+x\d+ path=)(.+?\.(?:mp4|mkv|mov|m4v|ts|avi|webm))')
# Pinned speed fixtures. A run is compared only with the fixture it belongs to: same clip, same raster, same
# codec, same frame count. The log carries no source digest, so the clip is identified by its file name and the
# digest is recorded beside it for the reader; putting the digest in the plan line is what would let the row
# verify the clip instead of trusting the name (agenda item, not this patch).
# The bound is +15% on ms per frame. Two independent runs measured today agreed to 0.2% on per-pixel cost, but
# run-to-run spread on one machine is unmeasured, so the bound is wide enough for a thermal or scheduling wobble
# on an M1 Air and still far below a settings change (crf 12 to crf 0 doubles the cost). Two repeat runs of the
# fixture are what would tighten it.
# A bound needs two runs. One run cannot say what a normal wobble on that machine is, so a single recorded run
# is printed as a single run and nothing is compared against it; the second run sets the spread, and the bound is
# the slower of the two plus that spread (floored, because two runs that happen to agree cannot make a zero-width
# bound). 2026-12-19: the owner's film had exactly one measurement and was compared with another clip's number.
SPEED_BOUND_FLOOR=0.10
SPEED_BASELINES=(
 {'name':'gor-speed-fixture-1920x1040-240f.mp4 (ours; generator and digest in Tests/SessionLogs/speed_row_test.py)',
  'source':'gor-speed-fixture-1920x1040-240f.mp4','codec':'x265','quality':'crf(12)','raster':'1920x1040','frames':240,
  'runs':(),   # (ms per frame, total seconds) per recorded run, oldest first. Empty: no gor export of it yet.
  'clip_sha256':'f4e90be793563027a0d0c1866c79ac8009c5745f3c0aa2f6c852003c7cf913ad'},
)
def _source_name(text):
 m=_SOURCE.search(text)
 return m.group(1).replace('\\/','/').rsplit('/',1)[-1] if m else None
def _plain(text):
 # gor_diag.log carries JSON lines, so a slash arrives escaped: `1168\/1168`, `ms\/frame`, and every path. A reader
 # built on the raw text misses the line it was written for - the cost reader reported "no cost row" for the owner's
 # 20261219-171508-81eb run while the file held 47 of them. Read the text as the product meant it before matching.
 return text.replace('\\/','/')
def cost_text(entries):
 """The run's cost, in the note the owner reads after a run.

 The render path already prints the four per-frame numbers: Export/MpvSource.swift:341 every 25 frames and :349 one
 final row for every run, so a run of any length reports where its time went. Nothing consumed them - the run
 receipt is memory-only and no tool read the rows - so the numbers existed and reached nobody (2026-12-19).
 A missing row is named, never shown as zeros, and the readback volume is stated only when the raster is in the log.
 """
 text=_plain(_texts(list(entries.items())) if hasattr(entries,'items') else str(entries))
 rows=[m.groups() for m in _COST.finditer(text)]
 out=['','COST (render path; ms per frame, emitter Export/MpvSource.swift:341/349)']
 if not rows:
  out.append('  NO COST ROW: no `render cost` line in this session. A final row is written for every run, so its absence means the render path did not run or the row was not captured.')
  return '\n'.join(out)+'\n'
 delivered,window,step,shot,readback,decode,encode=rows[-1]
 out.append('  frames=%s (%s-frame row): frame-step=%s render=%s%s decode=%s encode=%s'
             %(delivered,window,step,shot,(' readback=%s'%readback) if readback is not None else '',decode,encode))
 # The columns overlap and are never summed: on the owner's 20261219-171508 run render+readback came to 63.6 ms
 # against a 50.8 ms frame-step, so a total built from them would double-count. frame-step is the frame wall.
 out.append('  frame-step is the render and pull cost for that window (%.1f ms/frame); encode runs on the encoder threads at %.1f ms/frame%s'%(float(step),float(encode),' and is the slower of the two' if float(encode)>float(step) else ''))
 m=_RASTER.search(text)
 if not m:
  out.append('  raster=unknown: no `raster=<w>x<h>` line in this session, so the readback volume is not stated.')
  return '\n'.join(out)+'\n'
 w,h=int(m.group(1)),int(m.group(2))
 per_frame=w*h*8
 total=int(delivered)*per_frame
 out.append('  raster=%dx%d  readback %d B/frame (RGBA16)  run readback %.2f GB'
             %(w,h,per_frame,total/1e9))
 return '\n'.join(out)+'\n'
def speed_text(entries):
 """The run's speed, in the note the owner reads after a run.

 The render path prints one render-speed row per run: frames delivered against planned, the first frame, the
 frame wall, the total, the video length and the fps. Nothing compared it with anything, so on 2026-12-19 a 2.5x
 speed claim was made from one run and withdrawn inside the hour: it was a different raster from the run it was
 compared with, and no note carried either number side by side. A session that ran no export says NOT_RUN and
 names what it planned; a run that matches a pinned fixture says whether it is above that fixture's baseline.
 """
 text=_plain(_texts(list(entries.items())) if hasattr(entries,'items') else str(entries))
 plan=_PLAN.findall(text);sp=_SPEED.findall(text)
 out=['','SPEED (render path; ms per frame, emitter Export/MpvSource.swift render-speed row)']
 if not sp:
  if plan:
   codec,quality,mux,rw,rh=plan[-1]
   out.append('  NOT_RUN this session: an export was planned (codec=%s quality=%s raster=%sx%s) but no completed line was captured. A planned or partial run has no fps.'%(codec,quality,rw,rh))
  else:
   out.append('  NOT_RUN this session: no export ran (no plan line and no completed line).')
  return '\n'.join(out)+'\n'
 frames,planned,first,wall,total,video,per_min,ratio,fps=sp[-1]
 n,np=int(frames),int(planned);w=float(wall);t=float(total)
 if n<=0 or w<=0:
  out.append('  NOT_RUN this session: the completed line carries frames=%d frameWall=%s, so there is no fps to report.'%(n,wall))
  return '\n'.join(out)+'\n'
 msf=w*1000.0/n
 codec=quality=raster=None
 if plan:codec,quality,mux,rw,rh=plan[-1];raster='%sx%s'%(rw,rh)
 src=_source_name(text)
 out.append('  %s frames=%d/%d frameWall=%.2f s total=%.2f s ms/frame=%.1f raster=%s codec=%s quality=%s fps=%s'
             %('MEASURED' if n==np else 'MEASURED (PARTIAL)',n,np,w,t,msf,raster or 'unknown',codec or 'unknown',quality or 'unknown',fps))
 if n!=np:
  out.append('  PARTIAL: %d of %d frames were delivered, so this fps is not comparable with a completed run.'%(n,np))
 if src:out.append('  source=%s'%src)
 hit=0
 for b in SPEED_BASELINES:
  # The clip, its raster, the codec and the frame count decide whether this is the fixture. Quality is compared,
  # not required: a slower setting on the same fixture is exactly what the bound exists to catch.
  if b['raster']!=raster or b['codec']!=codec or b['frames']!=n:continue
  if b['source'] and b['source']!=src:continue
  hit+=1
  runs=list(b['runs'])
  setting='' if b['quality']==quality else ' (quality %s against pinned %s)'%(quality,b['quality'])
  if not runs:
   out.append('  FIXTURE: BASELINE NOT MEASURED - %s; this run reads %.1f ms/frame and %.2f s total, printed and not compared. The first export of that clip with the recorded settings, its plan and speed lines back, records the baseline.'%(b['name'],msf,t))
  elif len(runs)==1:
   out.append('  FIXTURE: BASELINE SINGLE RUN - %s: one run recorded at %.2f ms/frame, %.2f s total; this run reads %.1f ms/frame and is printed, not compared. One run cannot say what a normal wobble is, so there is no bound yet: the second run on this clip sets it%s.'%(b['name'],runs[0][0],runs[0][1],msf,setting))
  else:
   slow=max(r[0] for r in runs);fast=min(r[0] for r in runs)
   spread=(slow-fast)/fast if fast>0 else 0.0
   bound=slow*(1+max(spread,SPEED_BOUND_FLOOR))
   if msf>bound:
    out.append('  FIXTURE: REGRESSION - %s: %.1f ms/frame > %.1f (slowest recorded %.2f, spread %.1f%%, bound +%.0f%%)%s.'%(b['name'],msf,bound,slow,spread*100,max(spread,SPEED_BOUND_FLOOR)*100,setting))
   else:
    out.append('  FIXTURE: PASS - %s: %.1f ms/frame <= %.1f (runs %s ms/frame, spread %.1f%%, bound +%.0f%%)%s.'%(b['name'],msf,bound,', '.join('%.2f'%r[0] for r in runs),spread*100,max(spread,SPEED_BOUND_FLOOR)*100,setting))
 if not hit:
  out.append('  FIXTURE: no pinned baseline matches this run (source=%s codec=%s quality=%s raster=%s frames=%d); its speed is printed, never compared.'%(src,codec,quality,raster,n))
 return '\n'.join(out)+'\n'
def note_text(entries,identity,archive_parent):
 """The note the owner reads after a run: verdict ledger, the run's speed, then its cost, in one file.

 Three sections, one reader: whether the run was correct, how fast it went, and where its time went. A run's
 correctness, speed and cost are read together or the speed is read by nobody (2026-12-19).
 """
 return (verdicts_text(entries,identity,archive_parent)
         +speed_text(entries).encode('utf-8')
         +cost_text(entries).encode('utf-8'))
def _texts(members):
 return '\n'.join(d.decode('utf-8','replace') for n,d in members if n not in ('player-session-status.json','VERDICTS.txt','STATUS.json') and not n.endswith('.zip'))
def _trees(text):
 m=_BUILD.search(text)
 return ('build='+m.group(1)[:12]+' tree='+m.group(2)[:12]) if m else 'build=unknown tree=unknown'
def previous_zip_members(archive_parent,identity):
 """Members of the newest earlier session ZIP in the archive folder, or None."""
 import zipfile
 if not archive_parent:return None,None
 best=None
 for z in Path(archive_parent).glob('????????-??????-????.zip'):
  if identity and z.stem>=identity:continue
  if best is None or z.stem>best.stem:best=z
 if best is None:return None,None
 with zipfile.ZipFile(best) as zf:
  return best.stem,[(n,zf.read(n)) for n in zf.namelist() if not n.endswith('/') and zf.getinfo(n).file_size<=64*1024*1024]
def verdicts_text(entries,identity,archive_parent):
 # Every log the archive carries is read on its own, so a verdict keeps the file it came from.
 cur={};now_parts=[];sources={};read_files=[]
 for name,data in entries.items():
  text=data.decode('utf-8','replace') if isinstance(data,(bytes,bytearray)) else str(data)
  if name in ('player-session-status.json','VERDICTS.txt','STATUS.json') or name.endswith('.zip'):continue
  read_files.append(name)
  now_parts.append(text)
  for k,v in verdict_counts(text,source=name,sources=sources).items():
   row=cur.setdefault(k,[0,0,0,0])
   for i in range(min(len(v),4)):row[i]+=v[i]
 now='\n'.join(now_parts)
 pid,members=previous_zip_members(archive_parent,identity)
 prev_text=_texts(members) if members else '';prev=verdict_counts(prev_text) if members else None
 return render_verdicts(cur,prev,identity,_trees(now),pid,_trees(prev_text) if members else None,recovered=recovered_counts(now),sources=sources,uncounted=uncounted_verdicts(now),read_files=read_files).encode('utf-8')
def _families(cur,prev):
 names=list(_FAMILIES)
 for k in sorted(set(cur)|set(prev or {})):
  if k in names:continue
  # A verdict key is family+verification, so it belongs to its family row and never to a second row of
  # its own (2026-12-19: CROP-VERIFY read "no verdict" while 'CROP-VERIFY verification=crop_bounds'
  # was counted one row below it).
  if any(k.startswith(b+' ') for b in _FAMILIES):continue
  names.append(k)
 return names
def _sum(cur,f):
 """[pass, fail, diff, other] for a family across every verification key under its name."""
 tot=[0,0,0,0]
 for k,v in cur.items():
  if k==f or k.startswith(f+' '):
   for i in range(min(len(v),4)):tot[i]+=v[i]
 return tot
def _covered(cur,f):
 # A family is measured when ANY key under its name carries a count: verdict keys are name+verification,
 # so a bare cur.get(f) missed CROP-VERIFY, camera pip fps and wire 1s with the lines right there in the log.
 return any(k==f or k.startswith(f+' ') for k,v in cur.items() if any(v))
def render_verdicts(cur,prev,identity,tree,prev_id,prev_tree,recovered=(0,0.0),sources=None,uncounted=(),read_files=()):
 reg=[];first=[]
 if prev is not None:
  for f in _families(cur,prev):
   pf=_sum(prev,f);cf=_sum(cur,f)
   # Set first-measured (card 2026-12-19): a family the earlier session never printed is not a zero
   # baseline. Owner bundle 20261219-013828-3589 read "REGRESSION: CROP-VERIFY ... 0->2" because the
   # session 97 s earlier carried no CROP-VERIFY line at all - same build, same tree, nothing regressed.
   if cf[1]>0 and not _covered(prev,f):
    first.append('FIRST MEASURED: %s PASS %d FAIL %d (the earlier session carried no verdict for this family, so there is nothing to regress from)'%(f,cf[0],cf[1]))
   elif pf[1]==0 and cf[1]>0:reg.append('REGRESSION: %s PASS %d->%d FAIL %d->%d'%(f,pf[0],cf[0],pf[1],cf[1]))
 # A family that produced no verdict line at all is named, never left as a 0 0 0 row that reads
 # like a clean comparison (owner report 2026-12-11 23:47: CROP-VERIFY was 0 0 0 in both sessions
 # and the line above it said "no verdict regression").
 # "logs read: none of the archive logs" was a lie whenever a log HAD been read and simply carried no line for this
 # family (owner session 20261219-191249). The line names the files that were read, and says the family produced
 # nothing in them.
 missing=['NO VERDICT: %s produced no verdict line in %s'%(f,', '.join(sorted(read_files)) or 'no log file')
          for f in _families(cur,prev) if not _covered(cur,f)]
 rec=[]
 if recovered[0]:
  rec.append('3D-RECOVERED %d (worst %d ms): repaired inside the same revision, counted as recovery, not FAIL'%(recovered[0],int(round(recovered[1]*1000))))
 if uncounted:
  # A verdict line the counter did not count means the counts are wrong, and a wrong number is worse than a missing
  # one: the table prints no numbers at all, names the families whose counts are therefore unknown, and says what it
  # could not read (owner bundle 20261219-171508-81eb warned and then printed trustable-looking numbers anyway).
  fams=sorted({(re.search(r'\[([^\]]+)\]',l).group(1) if re.search(r'\[([^\]]+)\]',l) else 'no tag') for l in uncounted})
  out=['UNCOUNTED VERDICT: %d line(s) carry a verdict this table did not count; the table is incomplete and prints no counts.'%len(uncounted),
       'families whose counts are therefore unknown: %s'%(', '.join(fams) or 'none named'),
       'lines: %s'%(' | '.join(uncounted[:3]))]
  out.append('')
  out.append('session %s  %s'%(identity or 'unknown',tree))
  out.append('earlier  %s  %s'%(prev_id or 'none',prev_tree or '-'))
  return '\n'.join(out)+'\n'
 out=reg+first+rec+missing or ['no verdict regression'+('' if prev is not None else ' (no earlier session to compare)')]
 out.append('')
 out.append('session %s  %s'%(identity or 'unknown',tree))
 out.append('earlier  %s  %s'%(prev_id or 'none',prev_tree or '-'))
 out.append('%-44s %-26s %-26s'%('family','this: PASS FAIL DIFF OTHER','earlier: PASS FAIL DIFF OTHER'))
 for f in _families(cur,prev):
  a=_sum(cur,f);b=(_sum(prev,f) if prev is not None else None)
  out.append('%-44s %-26s %-26s'%(f,'no verdict' if not any(a) else '%d %d %d %d'%tuple(a),
                                    ('no verdict' if not any(b) else '%d %d %d %d'%tuple(b)) if b is not None else '-'))
  # The per-verification split stays visible one level in, so a PASS under crop_bounds is never folded
  # into a bare family number without its name.
  for k in sorted(k for k in set(cur)|set(prev or {}) if k!=f and k.startswith(f+' ')):
   ka=cur.get(k,[0,0,0,0]);kb=(prev.get(k,[0,0,0,0]) if prev is not None else None)
   out.append('  %-42s %-26s %-26s'%(k,'no verdict' if not any(ka) else '%d %d %d %d'%tuple(ka),
                                     ('no verdict' if not any(kb) else '%d %d %d %d'%tuple(kb)) if kb is not None else '-'))
 return '\n'.join(out)+'\n'


def jsonl_as_json(data):
 """Set jsonl-crop-fence: a .jsonl stream as one JSON array (bytes), one element per line."""
 rows=[]
 for line in data.decode('utf-8','replace').splitlines():
  if not line.strip():continue
  try:rows.append(json.loads(line))
  except ValueError:rows.append({'text':line})
 return ('[\n'+',\n'.join(json.dumps(x,ensure_ascii=False,sort_keys=True) for x in rows)+'\n]\n').encode('utf-8')


def allocate(token,pid,producers,parent='/tmp/gor/sessions',slots=16):
 from datetime import datetime
 import secrets
 parent=Path(parent)
 # The fixed /tmp/gor prefix must not follow another process's symlink or
 # foreign directory. Intermediate mkdir defaults must not weaken privacy.
 if not parent.is_absolute():raise SessionError('absolute sessions root required')
 current=Path('/tmp')
 strict=True
 try:parts=parent.relative_to(current).parts
 except ValueError:current=Path(parent.anchor);parts=parent.parts[1:];strict=False # macOS TMPDIR is not under /tmp
 for part in parts:
  current=current/part
  made=True
  try:current.mkdir(mode=0o700)
  except FileExistsError:made=False
  st=current.lstat()
  if not stat.S_ISDIR(st.st_mode):raise SessionError('unsafe sessions root')
  # Existing system ancestors may be root-owned, but never traverse a link.
  if (strict or made) and st.st_uid!=os.geteuid():raise SessionError('unsafe sessions root')
 if not private_dir(parent):raise SessionError('unsafe sessions root') # leaf: ours and closed to others
 archive=Path.home()/'Library/Logs/gor'
 archive.mkdir(mode=0o700,parents=True,exist_ok=True)
 while True:
  identity=datetime.now().strftime('%Y%m%d-%H%M%S')+'-'+secrets.token_hex(2)
  # A finished player's id is free in the session root but still owns its ZIP and receipt.
  if os.path.lexists(archive/(identity+'.zip')) or any(archive.glob('.gor-log-archives-v2*/'+identity+'.json')):continue
  path=parent/identity
  try:path.mkdir(mode=0o700);break
  except FileExistsError:continue
 (path/'.capture-owner').write_text('gor-player-capture-v1')
 sessions=Sessions(path,archive_parent=archive)
 sessions.begin(token,pid,producers)
 with sessions.locked():
  r=sessions.checked(token);r['player_id']=identity;sessions.save(r)
 return dict(root=str(path),token=token,player_id=identity)


def fanout_app_row(data,parent='/tmp/gor/sessions'):
 if not isinstance(data,bytes) or len(data)>65536:raise SessionError('invalid app row')
 root=Path(parent)
 if not root.exists() or not private_dir(root):return 0
 accepted=0
 for path in list(root.iterdir()):
  if not private_dir(path):continue
  marker=path/'.capture-owner'
  if marker.is_symlink() or not marker.is_file() or marker.read_text()!='gor-player-capture-v1':continue
  try:
   s=Sessions(path)
   with s.locked():
    r=s.load()
    if not r or r['state']!='open':continue
    try:os.kill(r['pid'],0)
    except ProcessLookupError:continue
    token=r['token'];producer=next(iter(r['producers']))
   s.admit_file(token,'app.log',producer)
   s.append(token,'app.log',data);accepted+=1
  except (OSError,SessionError):continue
 return accepted


def recover_orphans(parent='/tmp/gor/sessions'):
 """Background worker only. Newest three dead-owned sessions are attempted.
 Older sessions are preserved until their resource writer safety is known.
 A PID that exists or cannot be inspected is never an orphan candidate.
 """
 root=Path(parent)
 if not root.exists() or not private_dir(root):return []
 candidates=[];results=[]
 for path in root.iterdir():
  if not private_dir(path) or not PLAYER_ID.fullmatch(path.name):continue
  record={'player_id':path.name}
  try:
   marker=path/'.capture-owner';st=marker.lstat()
   if not stat.S_ISREG(st.st_mode) or st.st_uid!=os.getuid() or st.st_nlink!=1 or marker.read_text()!='gor-player-capture-v1':continue
   if not any(bounded_log_archives._owned(path/(bounded_log_archives.BASE+('' if i==0 else '-%d'%i))) for i in range(8)):raise SessionError('owned raw root has no session receipt')
   sessions=Sessions(path)
   with sessions.locked():loaded=sessions.load()
   if not loaded or loaded.get('player_id')!=path.name or not isinstance(loaded.get('token'),str) or not TOKEN.fullmatch(loaded['token']):raise SessionError('invalid orphan identity receipt')
   record=loaded
   pid=record.get('pid')
   if not Sessions.integer(pid) or pid<=0:raise SessionError('invalid orphan owner receipt')
   try:os.kill(pid,0);continue
   except ProcessLookupError:pass
   except PermissionError:continue
   if verified_published_session(record):
    retire_delivery_failure(record)
    continue
   candidates.append((path.name,sessions,record))
  except (OSError,ValueError,SessionError) as error:
   report_delivery_failure({'player_id':path.name},'orphan-inspection',error)
 ordered=sorted(candidates,reverse=True)
 for _,sessions,record in ordered[3:]:
  import errno
  report_delivery_failure(record,'orphan-deferred-newest3',OSError(errno.EAGAIN,'orphan archive attempt deferred'))
 for _,sessions,record in ordered[:3]:
  try:results.append(sessions.finish(record['token'],crash=True))
  except BaseException as error:report_delivery_failure(record,'orphan-recovery',error)
 # Older/unknown resource roots are not rmtree candidates without writer proof.
 # This is an explicit residual, not a claim to satisfy destructive cleanup.
 return results

def report_recovery_error(parent,error):
 """One bounded owned worker error log when no player identity is available."""
 if not private_dir(parent):return
 fd=os.open(Path(parent)/'.recovery-errors.txt',os.O_RDWR|os.O_CREAT|os.O_NOFOLLOW,0o600)
 try:
  st=os.fstat(fd)
  if not stat.S_ISREG(st.st_mode) or st.st_uid!=os.getuid() or st.st_nlink!=1:return
  fcntl.flock(fd,fcntl.LOCK_EX)
  line=('step=recovery-worker errno=%s error=%s\n'%(getattr(error,'errno',None),type(error).__name__)).encode()[:256]
  if st.st_size+len(line)>65536:os.ftruncate(fd,0)
  os.lseek(fd,0,os.SEEK_END);os.write(fd,line);os.fsync(fd)
 finally:os.close(fd)

def start_orphan_recovery(parent='/tmp/gor/sessions'):
 """Constant launch-side work: nonblocking single-worker lease, no dir scan."""
 root=Path(parent)
 if not private_dir(root):return False
 lockfd=os.open(root/'.recovery.lock',os.O_RDWR|os.O_CREAT|os.O_NOFOLLOW,0o600)
 try:
  st=os.fstat(lockfd)
  if not stat.S_ISREG(st.st_mode) or st.st_uid!=os.getuid() or st.st_nlink!=1:return False
  try:fcntl.flock(lockfd,fcntl.LOCK_EX|fcntl.LOCK_NB)
  except BlockingIOError:return False
  child=os.fork()
  if child==0:
   try:
    os.setsid();os.nice(19)
    null=os.open('/dev/null',os.O_RDWR)
    for fd in (0,1,2):os.dup2(null,fd)
    if null>2:os.close(null)
    recover_orphans(root)
   except BaseException as error:
    try:report_recovery_error(root,error)
    except BaseException:pass # the destination itself may also reject writes
   finally:os.close(lockfd)
   os._exit(0)
  # Closing the parent's fd does not unlock the child's inherited flock.
  return True
 finally:os.close(lockfd)


# 199bl user-visible close artifacts. Original archive retention is unchanged.
# DELIVERY_PARENT is a module-level test seam, never read from child environment.
DELIVERY_PARENT=Path('/tmp')
PLAYER_ID=re.compile(r'^[0-9]{8}-[0-9]{6}-[a-f0-9]{4}$')

def delivery_record_from_root(parent):
 """Recover only a path ID bound to a validated allocator-owned raw root."""
 path=Path(parent)
 if not PLAYER_ID.fullmatch(path.name) or not private_dir(path):return {}
 fd=None
 try:
  fd=os.open(path/'.capture-owner',os.O_RDONLY|os.O_NOFOLLOW)
  st=os.fstat(fd)
  if not stat.S_ISREG(st.st_mode) or st.st_uid!=os.getuid() or st.st_nlink!=1 or st.st_size!=len('gor-player-capture-v1'):return {}
  if os.read(fd,64)!=b'gor-player-capture-v1':return {}
  return {'player_id':path.name}
 except OSError:return {}
 finally:
  if fd is not None:os.close(fd)

def delivery_stem(record):
 from datetime import datetime
 identity=record.get('player_id','')
 if not PLAYER_ID.fullmatch(identity):raise SessionError('invalid delivery player identity')
 stamp=identity[:15]
 return 'gor-logs-'+stamp+'-'+identity

def verified_published_session(record):
 """Skip only exact recorded paths with matching checked ZIP identity/bytes.
 Merely existing arbitrary receipt paths never consume/escape recovery slots.
 """
 import zipfile,io,hashlib
 if record.get('state') not in ('final','incomplete') or record.get('archive_error'):return False
 try:
  identity=record['player_id'];token=record['token']
  expected=Path(record['archive_parent'])/(identity+'.zip')
  delivery=DELIVERY_PARENT/(delivery_stem(record)+'.zip')
  if record.get('zip')!=str(expected) or record.get('delivery_zip')!=str(delivery):return False
  digests=[]
  for path in (expected,delivery):
   fd=os.open(path,os.O_RDONLY|os.O_NOFOLLOW)
   with os.fdopen(fd,'rb') as f:
    st=os.fstat(f.fileno())
    if not stat.S_ISREG(st.st_mode) or st.st_uid!=os.getuid() or st.st_nlink!=1 or st.st_size>16*1024*1024:return False
    data=f.read(16*1024*1024+1)
   with zipfile.ZipFile(io.BytesIO(data)) as z:
    status=json.loads(z.read('STATUS.json'))
    if status.get('player_id')!=identity or status.get('token')!=token or z.testzip() is not None:return False
   digests.append(hashlib.sha256(data).digest())
  return digests[0]==digests[1]
 except (OSError,ValueError,KeyError,TypeError,zipfile.BadZipFile):return False

def retire_delivery_failure(record):
 """Remove only our bounded private FAILED receipt after verified publication.
 No wildcard/suffix deletion; foreign/symlink/edited markers stay untouched.
 """
 fd=None
 try:
  path=DELIVERY_PARENT/(delivery_stem(record)+'.FAILED.txt')
  fd=os.open(path,os.O_RDONLY|os.O_NOFOLLOW)
  fcntl.flock(fd,fcntl.LOCK_EX)
  st=os.fstat(fd);header=('GOR ZIP FAILED v2 player='+record['player_id']+'\n').encode()
  if not stat.S_ISREG(st.st_mode) or st.st_uid!=os.getuid() or st.st_nlink!=1 or st.st_mode&0o077 or st.st_size>512:return
  if os.read(fd,len(header))!=header:return
  current=path.lstat()
  if (current.st_dev,current.st_ino)!=(st.st_dev,st.st_ino):return
  path.unlink()
 except OSError:pass
 finally:
  if fd is not None:os.close(fd)

def report_delivery_failure(record,step,error):
 """Bounded reason, no raw log/token/paths. Never masks the original error.
 A full/unwritable delivery filesystem may also refuse the failure marker;
 stderr plus existing session receipt then remain the available evidence.
 """
 import sys
 number=getattr(error,'errno',None)
 line=('step=%s errno=%s error=%s\n'%(step,number if number is not None else 'unavailable',type(error).__name__)).encode()[:256]
 fd=None
 try:
  destination=DELIVERY_PARENT/(delivery_stem(record)+'.FAILED.txt')
  # Exactly one <=512-byte receipt per player. Repeated failures replace its
  # bounded body in place under flock, not temp-suffix accumulation.
  header=('GOR ZIP FAILED v2 player='+record['player_id']+'\n').encode()
  try:fd=os.open(destination,os.O_RDWR|os.O_CREAT|os.O_EXCL|os.O_NOFOLLOW,0o600);created=True
  except FileExistsError:fd=os.open(destination,os.O_RDWR|os.O_NOFOLLOW);created=False
  fcntl.flock(fd,fcntl.LOCK_EX)
  st=os.fstat(fd)
  if not stat.S_ISREG(st.st_mode) or st.st_uid!=os.getuid() or st.st_nlink!=1 or st.st_mode&0o077:raise SessionError('unsafe failure receipt')
  if not created and (st.st_size>512 or os.read(fd,len(header))!=header):raise SessionError('foreign failure receipt preserved')
  # The accepted header stays intact. An interrupted rewrite still leaves an
  # attributable FAILED file; repeated calls can repair the bounded body.
  if created:os.write(fd,header);os.fsync(fd)
  os.lseek(fd,len(header),os.SEEK_SET);os.write(fd,line);os.ftruncate(fd,len(header)+len(line));os.fsync(fd)
  return str(destination)
 except BaseException as marker_error:
  print(line.decode(errors='replace').strip()+' marker_errno='+str(getattr(marker_error,'errno',None)),file=sys.stderr,flush=True)
 finally:
  if fd is not None:os.close(fd)
 return None
