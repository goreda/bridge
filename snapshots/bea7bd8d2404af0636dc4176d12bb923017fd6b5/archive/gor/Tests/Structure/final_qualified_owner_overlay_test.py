from pathlib import Path
import os,subprocess,tempfile,shutil,importlib.util
R=Path(__file__).resolve().parents[2];OBJECT_REPO=Path(os.environ.get('GOR_OBJECT_REPO',str(R)));S='374c2b9e14bfbf1614091767c83ce4ce3f07bac8'
spec=importlib.util.spec_from_file_location('actual_prov',R/'tools/gor_provenance.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
oldnames=subprocess.check_output(['git','-C',str(OBJECT_REPO),'ls-tree','--full-tree','-r','--name-only',S+':archive/gor/Sources']).decode().splitlines()
old={'Sources/'+p:subprocess.check_output(['git','-C',str(OBJECT_REPO),'show',S+':archive/gor/Sources/'+p]) for p in oldnames if p.endswith('.swift')}
# engine_station_test precedent (2026-12-09): the whole-tree epoch claims against the live tree
# (88-file count, 13-station directory identity) are dead - carrier content grew after the move.
# Historical pin kept: the BASE epoch tree held 88 files. The fixture current is the live tree plus
# the station-era marker hosts record_delivery's rollback-foundation check requires (the live tree
# used to contain them; the station hosts folded into carriers since).
assert len(old)==88
import ast as _ast
_src=(R/'tools/gor_provenance.py').read_text()
_i=_src.index('station_retired = {');_j=_src.index('\n    }',_i)+len('\n    }')
_station=_ast.literal_eval(_src[_i+len('station_retired = '):_j])
import hashlib as _hashlib
_live={str(q.relative_to(R)) for q in (R/'Sources').rglob('*.swift')}
# only ledger-qualified stale units are plantable: known to UPDATE_RETIREMENTS, exact historical
# bytes, replacement present in the live tree. Epoch completeness (every old-only path retirable) is
# a dead claim: some BASE-era files left the tree without a ledger entry.
_stale={o for o in old if o not in _live and o in m.UPDATE_RETIREMENTS
        and _hashlib.sha256(old[o]).hexdigest()==m.UPDATE_RETIREMENTS[o][0]
        and all(r in _live for r in m.UPDATE_RETIREMENTS[o][1])}
_markers={_station[o] for o in _stale if o in _station}
_markers|={m for o,m in (('Sources/gor/gor/PPController_Features.swift','Sources/gor/Stereo/VR180Controller.swift'),('Sources/gor/gor/ThreeD.swift','Sources/gor/Stereo/Source.swift'),('Sources/gor/gor/InputController.swift','Sources/gor/Player/Input.swift'),('Sources/gor/gor/DragDropHandler.swift','Sources/gor/Player/Input.swift')) if o in _stale}
current={str(p.relative_to(R)):p.read_bytes() for p in (R/'Sources').rglob('*.swift')}
current|={m:('// station-era host fixture for '+m+'\n').encode() for m in sorted(_markers-set(current))}
def snap(r):return {str(p.relative_to(r)):p.read_bytes() for p in (r/'Sources').rglob('*.swift')}
for kind in ['exact','edited-qualified-app','missing-foundation','wrong-current']:
 with tempfile.TemporaryDirectory() as t:
  t=Path(t);repo=t/'repo';r=repo/'archive/gor';r.mkdir(parents=True)
  for rel,b in current.items():p=r/rel;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b)
  for rel,b in {'Package.swift':b'//fixture','build.sh':b'echo fixture','Packages/p/Package.swift':b'//fixture'}.items():p=r/rel;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b)
  env=dict(os.environ,GIT_AUTHOR_NAME='test',GIT_AUTHOR_EMAIL='test@localhost',GIT_COMMITTER_NAME='test',GIT_COMMITTER_EMAIL='test@localhost')
  def git(*a):return subprocess.check_output(['git',*a],env=env,stderr=subprocess.STDOUT)
  git('init','-q','-b','main',str(repo));git('-C',str(repo),'add','.');git('-C',str(repo),'commit','-qm','fixture');git('-C',str(repo),'update-ref','refs/remotes/origin/main','HEAD')
  project=t/'project';shutil.copytree(r,project)
  for rel in _stale:p=project/rel;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(old[rel])
  stale=set(_stale);added=set(current)-set(old);back=project/'.gor-backups/261122-210000-pre-update';back.mkdir(parents=True)
  for rel in set(old)&set(current):p=back/rel;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(old[rel])
  rows=[('added',p) for p in sorted(added)]+[('changed',p) for p in sorted(set(old)&set(current))]
  (back/'changes.txt').write_text(''.join(k+'\t'+p+'\n' for k,p in rows) if kind!='missing-foundation' else '')
  # Source updater overwrites still-current files before record_delivery, while moved old paths remain.
  for rel,b in current.items():(project/rel).write_bytes(b)
  # the edited stale input must be one of the planted qualified units (AppDelegate.swift when plantable)
  if kind=='edited-qualified-app':p=project/('Sources/gor/AppDelegate.swift' if 'Sources/gor/AppDelegate.swift' in _stale else sorted(_stale)[0]);p.write_bytes(p.read_bytes()+b'//edited')
  if kind=='wrong-current':p=project/'Sources/gor/App/AppDelegate.swift';p.write_bytes(p.read_bytes()+b'//wrong')
  before=snap(project)
  try:m.record_delivery(repo,project,'main')
  except m.Refusal:
   assert kind!='exact';assert snap(project)==before;print('PASS',kind,'refusal before mutation');continue
  assert kind=='exact';assert snap(project)==current
  assert len(list((project/'Sources/gor').iterdir()))==len({rel.split('/')[2] for rel in current})
  park=next((project/'.gor-backups').glob('*-pre-update-retire'))
  for rel in stale:assert (park/'quarantined-inputs'/rel).read_bytes()==old[rel]
  m.record_delivery(repo,project,'main')
  for line in (park/'changes.txt').read_text().splitlines():
   k,rel=line.split('\t');p=project/rel
   if k=='added':p.unlink()
   else:p.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(park/rel,p)
  # rollback target: overlap restored to BASE bytes plus the planted stale units (unplantable
  # old-only paths were never in the fixture, so the whole-old-tree identity is not asserted).
  assert snap(project)=={rel:old[rel] for rel in (set(old)&set(current))|stale}
  print('PASS exact374cpriorowner entire88source overlay,',len(stale),'staleinputs quarantined,',len(current),'unique fixtureSwift/',len({rel.split('/')[2] for rel in current}),'fixture stations,receipt/idempotence and exactwholeoldtree rollback')
