"""Engine move, epoch-reanchored 2026-12-08: actual prior-owner overlay, quarantine and rollback.
The station-era standalone targets are gone: units now live as grown sections in carriers (Sources/gor/Playback/Gates.swift, Sources/gor/Playback/Gorav.swift, Sources/gor/Playback/MPV.swift).
Byte-exactness of the retired units is pinned by the historical UPDATE_RETIREMENTS digests and the
fixture below (retirement succeeds only on the exact historical bytes); the dead whole-tree epoch claims
(88 files, live byte-identity, baseline multiset, Package.swift identity) were dropped - carrier content grew after the move.
The mpv-surface inventory section below is the gate12 re-anchored contract (2026-12-08)."""
from pathlib import Path
import csv, hashlib, importlib.util, io, json, os, shutil, subprocess, tempfile
R=Path(__file__).resolve().parents[2];OBJECT_REPO=Path(os.environ.get('GOR_OBJECT_REPO',str(R)))
BASE='3a1ed85e6fb317fb03be5ab6cfeb475d3ae63374'
spec=importlib.util.spec_from_file_location('engine_provenance',R/'tools/gor_provenance.py');p=importlib.util.module_from_spec(spec);spec.loader.exec_module(p)
import re as _re
_src=(R/'tools/gor_provenance.py').read_text()
p_retired=dict(_re.findall(r"'(Sources/gor/[^']+)': '(Sources/gor/[^']+)'",_src[_src.index('station_retired = {'):_src.index('required_foundations.update')]))
moves={'Sources/gor/GorMPVBackend/MPVCommand.swift': 'Sources/gor/Playback/MPV.swift', 'Sources/gor/GorAVBackend/GorAVAppGate.swift': 'Sources/gor/Playback/Gates.swift', 'Sources/gor/GorAVBackend/GorAVHostMotion.swift': 'Sources/gor/Playback/Gorav.swift', 'Sources/gor/GorAVBackend/GorAVHostWindow.swift': 'Sources/gor/Playback/Gorav.swift', 'Sources/gor/GorAVBackend/GorAVLocalOffer.swift': 'Sources/gor/Playback/Gorav.swift', 'Sources/gor/GorAVBackend/GorAVNativeGate.swift': 'Sources/gor/Playback/Gates.swift', 'Sources/gor/GorAVBackend/GorAVPlayerHost.swift': 'Sources/gor/Playback/Gorav.swift', 'Sources/gor/GorAVBackend/GorAVPostOpenFallback.swift': 'Sources/gor/Playback/Gorav.swift', 'Sources/gor/GorAVBackend/GorAVStreamAdmission.swift': 'Sources/gor/Playback/Gorav.swift'}
old={k:subprocess.check_output(['git','-C',str(OBJECT_REPO),'show',BASE+':archive/gor/'+k]) for k in moves}
current={str(q.relative_to(R)):q.read_bytes() for q in (R/'Sources').rglob('*.swift')}
previous={k:v for k,v in current.items() if k not in set(moves.values())}|old
spec_ss=importlib.util.spec_from_file_location('ss',R/'Tests/Structure/section_source.py');ss=importlib.util.module_from_spec(spec_ss);spec_ss.loader.exec_module(ss)

# --- pin-drift classification (BB10) ---
# A red pin used to say only "digest differs", the same message whether the carrier section
# moved after the pin was written (stale) or the pin never described these bytes (wrong).
# These helpers split the two and name the commit that moved the section, so the red answers
# "who changed it" by itself. Cost: one `git show` plus one section hash per commit touching
# the carrier, capped and stopped early once both facts are known.
def carrier_commits(carrier, cap=200):
    """Commits touching the carrier, newest first."""
    out = subprocess.check_output(['git', '-C', str(OBJECT_REPO), 'log', '--format=%H', '--',
                                   'archive/gor/' + carrier], text=True).split()
    return out[:cap]

def section_digest_at(commit, carrier, key):
    """The pinned section's digest as of one commit, computed with the SAME resolver the live
    check uses. A commit where the carrier or the section does not resolve raises; the caller
    treats that as 'not observable at this commit' rather than as a match."""
    raw = subprocess.check_output(['git', '-C', str(OBJECT_REPO), 'show', commit + ':archive/gor/' + carrier])
    with tempfile.TemporaryDirectory() as td:
        root = Path(td)
        target = root / carrier
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(raw)
        return hashlib.sha256(ss.pinned_bytes(root, key)).hexdigest()

def _why(ex, limit=160):
    """One line, bounded: a git failure's str() carries newlines and full command lines."""
    t = ' '.join(str(ex).split())
    return t if len(t) <= limit else t[:limit] + '...'

def classify_pin(live, pinned, commits, digest_at):
    """Pure: newest-first commits in, (class, mover, pin_seen_at, observed) out.
    'pin uncommitted': the newest commit touching the carrier does not hold the live bytes, so
    the live bytes are not in history at all; older commits are NOT scanned, since the pin
    question cannot be answered from history when the bytes under test are not in it.
    'pin stale': some commit still hashed to the pinned digest, so the pin was right once and
    the section moved afterwards; mover is the commit that introduced the live bytes (the
    newest commit still holding them, whose parent differs).
    'pin wrong': no commit in the window matches the pin; it never described these bytes.
    'pin unknown': nothing could be observed at all."""
    if not commits:
        return 'pin unknown', None, None, 0
    try: head = digest_at(commits[0])
    except Exception: head = None
    if head is not None and head != live:
        return 'pin uncommitted', None, None, 1
    mover = None; pin_seen_at = None; last_live = None; observed = 0
    for c in commits:
        try: d = digest_at(c)
        except Exception: continue
        observed += 1
        if d == live:
            last_live = c
        elif mover is None and last_live is not None:
            mover = last_live
        if d == pinned:
            pin_seen_at = c
        if mover is not None and pin_seen_at is not None:
            break
    if observed == 0:
        return 'pin unknown', None, None, 0
    return ('pin stale' if pin_seen_at is not None else 'pin wrong'), mover, pin_seen_at, observed

def pin_drift_note(live, pinned, carrier, key):
    """(class, detail) for a red pin, best effort. Every git and resolver failure is swallowed
    here: the classifier is a bonus on top of the red, never a condition of it. A caller that
    still gets an exception wraps this in its own guard and keeps the pin/live pair."""
    try:
        commits = carrier_commits(carrier)
    except Exception as ex:
        return 'pin unknown', 'classifier could not run here (%s: %s); this is the pin/live pair only' % (type(ex).__name__, _why(ex))
    cls, mover, pin_seen, observed = classify_pin(live, pinned, commits,
                                                 lambda c: section_digest_at(c, carrier, key))
    if cls == 'pin unknown':
        why = ('no commit touches the carrier' if not commits
               else 'the section does not resolve at any of the %d commits scanned' % len(commits))
        return cls, 'classifier could not run here (%s); this is the pin/live pair only' % why
    if cls == 'pin uncommitted':
        return cls, 'the live bytes match no commit (uncommitted change?); older commits not scanned for the pin'
    if cls == 'pin stale':
        return cls, 'the section moved after the pin was written; last moved at %s; pin last valid at %s' % (
            mover[:9] if mover else 'an unobserved commit', pin_seen[:9])
    return cls, 'the pin matches no commit among the last %d touching the carrier; it never described these bytes' % observed
# --- end pin-drift classification ---
ledger=json.loads((R/'Tests/Structure/retirements.json').read_text())
for a,b in moves.items():
 h=hashlib.sha256(old[a]).hexdigest();assert p.UPDATE_RETIREMENTS[a]==(h,(b,)),a
 e=next(e for e in ledger['entries'] if e['path']==a)
 for key,d in e['replacements'].items():
  host=key.partition('#')[0]
  assert host==b,(a,key,b)
  live=hashlib.sha256(ss.pinned_bytes(R,key)).hexdigest()
  if live!=d:
   carrier=key.partition('#')[0]
   try: cls,detail=pin_drift_note(live,d,carrier,key)
   except Exception as ex: cls,detail='pin unknown','classifier could not run here (%s: %s); this is the pin/live pair only'%(type(ex).__name__,_why(ex))
   msg='%s: %s pinned %s live %s; %s'%(cls,key,d[:12],live[:12],detail)
   if cls in ('pin stale','pin wrong'):
    msg+='; re-pin Tests/Structure/retirements.json in the same change or revert the section edit'
   raise AssertionError(msg)
def snapshot(root):return {str(q.relative_to(root)):q.read_bytes() for q in (root/'Sources').rglob('*.swift')}
for kind in ('green','edited-old','wrong-replacement','missing-foundation'):
 with tempfile.TemporaryDirectory() as td:
  td=Path(td);repo=td/'repo';r=repo/'archive/gor';r.mkdir(parents=True)
  data=current|{'Package.swift':b'// fixture\n','build.sh':b'echo fixture\n','Packages/p/Package.swift':b'// fixture\n'}
  for rel,body in data.items():q=r/rel;q.parent.mkdir(parents=True,exist_ok=True);q.write_bytes(body)
  env=dict(os.environ,GIT_AUTHOR_NAME='test',GIT_AUTHOR_EMAIL='test@localhost',GIT_COMMITTER_NAME='test',GIT_COMMITTER_EMAIL='test@localhost')
  def run(*args):return subprocess.check_output(args,env=env,stderr=subprocess.STDOUT)
  run('git','init','-q','-b','main',str(repo));run('git','-C',str(repo),'add','.');run('git','-C',str(repo),'commit','-qm','fixture');run('git','-C',str(repo),'update-ref','refs/remotes/origin/main','HEAD')
  project=td/'project';shutil.copytree(r,project)
  for rel,body in old.items():q=project/rel;q.parent.mkdir(parents=True,exist_ok=True);q.write_bytes(body)
  backup=project/'.gor-backups/261122-210000-pre-update';backup.mkdir(parents=True)
  # Journal: current carrier adds plus the station-era marker rows required by station_retired foundations.
  jrows=sorted(set(moves.values())|{p_retired[m] for m in moves if m in p_retired})
  (backup/'changes.txt').write_text(''.join('added\t'+rel+'\n' for rel in jrows))
  if kind=='missing-foundation':(backup/'changes.txt').write_text('')
  elif kind!='green':
   rel=next(iter(moves)) if kind=='edited-old' else next(iter(moves.values()))
   q=project/rel;q.write_bytes(q.read_bytes()+b'\n// mutant\n')
  before=snapshot(project)
  try:p.record_delivery(repo,project,'main')
  except p.Refusal:
   assert kind!='green';assert snapshot(project)==before;assert not (project/p.RECORD).exists();print('PASS',kind,'refused before source mutation');continue
  assert kind=='green';assert snapshot(project)==current
  park=next((project/'.gor-backups').glob('*-pre-update-retire'))
  for rel,body in old.items():assert not (project/rel).exists();assert (park/'quarantined-inputs'/rel).read_bytes()==body;assert (park/rel).read_bytes()==body
  assert all((project/b).is_file() for b in set(moves.values()));assert not (project/'Sources/gor/GorAVBackend').exists();assert not (project/'Sources/gor/GorMPVBackend').exists()
  p.verify_installed(repo,run('git','-C',str(repo),'rev-parse','HEAD').decode().strip(),project)
  p.record_delivery(repo,project,'main')
  for line in (park/'changes.txt').read_text().splitlines():
   kind2,rel=line.split('\t');q=project/rel
   if kind2=='added':
    if q.exists():q.unlink()
   else:q.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(park/rel,q)
  assert snapshot(project)==previous
  print('PASS actual prior-owner overlay: 9 exact old paths quarantined, receipt/idempotence, carrier-era journal composition, empty GorAVBackend/GorMPVBackend pruned, exact whole-source rollback')
# mpv-surface inventory: the table is generated from the tree (Tests/PlayerBackend/inventory.py) and the
# contract lives in Tests/PlayerBackend/inventory_contract.py. A cell's anchor is its own call site, and
# an era cell resolves by kind and name to the row that carries it - never by row index, which is what
# rotted when UI->App, Picture->Viewport and Engine->Playback moved the tree.
import sys as _sys; _sys.path.insert(0,str(R/'Tests/PlayerBackend')); import inventory_contract as _inv
_inv_summary=_inv.check(R)
_cells,_ambiguous=_inv.station(R,'engine',8)
print('PASS inventory:',len(_cells),'station cells (%d resolved, %d ambiguous), %d-row table, every anchor carries its name'%(len(_cells)-_ambiguous,_ambiguous,_inv_summary['rows']))
print('ENGINE_MOVE_GATE PASS; Darwin/native not run by this test')
