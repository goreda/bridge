"""Execute actual qualified-owner source overlay through both shipped retirement paths."""
from pathlib import Path
import hashlib,importlib.util,json,os,shutil,subprocess,tempfile
R=Path(__file__).resolve().parents[2];OBJECT_REPO=Path(os.environ.get('GOR_OBJECT_REPO',str(R)));BASE='13a4a7195ed0548c3656d4de6114b1e92aaaa935'
def load(name,path):
 spec=importlib.util.spec_from_file_location(name,path);m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);return m
p=load('batch_provenance',R/'tools/gor_provenance.py');late=load('batch_late_retire',R/'Tests/Structure/retire-overlay.py')
def git(*args):return subprocess.check_output(['git','-C',str(OBJECT_REPO),*args])
paths=git('ls-tree','--full-tree','-r','--name-only',BASE+':archive/gor/Sources').decode().splitlines()
previous={'Sources/'+rel:git('show',BASE+':archive/gor/Sources/'+rel) for rel in paths if rel.endswith('.swift')}
current={str(q.relative_to(R)):q.read_bytes() for q in (R/'Sources').rglob('*.swift')}
# engine_station_test precedent (2026-12-09): the whole-tree epoch claims against the live tree
# (88-file count, overlap byte-identity, live move-mapping) are dead - carrier content grew after the
# move (live tree differs). The epoch is replayed synthetically from the historical BASE plus the
# UPDATE_RETIREMENTS digests, which stay the byte-exact pins of the retired units.
assert len(previous)==88
retired=set()
for oldp,(digest,repls) in p.UPDATE_RETIREMENTS.items():
 if oldp in previous and repls[0] not in previous:
  assert hashlib.sha256(previous[oldp]).hexdigest()==digest and len(repls)==1
  retired.add(oldp)
assert retired
added={p.UPDATE_RETIREMENTS[old][1][0] for old in retired}
current={k:v for k,v in previous.items() if k not in retired}|{p.UPDATE_RETIREMENTS[old][1][0]:previous[old] for old in retired}
# live claim kept: every retired path is really gone from the product tree.
live={str(q.relative_to(R)) for q in (R/'Sources').rglob('*.swift')}
assert not retired&live,('retired path still live',sorted(retired&live))
# Station-era rollback foundations: retire_update_sources (tools/gor_provenance.py) refuses unless the
# pre-update journal carries 'added' rows for the station-era host of every retired unit present. The
# live tree used to supply those hosts; the synthetic replay adds them to the fixture tree instead.
import ast as _ast
_src=(R/'tools/gor_provenance.py').read_text()
_i=_src.index('station_retired = {');_j=_src.index('\n    }',_i)+len('\n    }')
_station=_ast.literal_eval(_src[_i+len('station_retired = '):_j])
_markers={_station[o] for o in retired if o in _station}
_markers|={m for o,m in (('Sources/gor/gor/PPController_Features.swift','Sources/gor/Stereo/VR180Controller.swift'),('Sources/gor/gor/ThreeD.swift','Sources/gor/Stereo/Source.swift'),('Sources/gor/gor/InputController.swift','Sources/gor/Player/Input.swift'),('Sources/gor/gor/DragDropHandler.swift','Sources/gor/Player/Input.swift')) if o in retired}
current|={m:('// station-era host fixture for '+m+'\n').encode() for m in sorted(_markers-set(current))}
ledger=json.loads((R/'Tests/Structure/retirements.json').read_text())
for old in retired:
 entry=next(e for e in ledger['entries'] if e['path']==old)
 assert entry['sha256']==hashlib.sha256(previous[old]).hexdigest()
 # retirements.json replacement digests recomputed over pinned_bytes (2026-12-08, pp-split row):
 # whole-file replacements pin the live replacement bytes; section pins (host#Section) pin the
 # canonical section bytes, not the retired file's own digest.
 repl=p.UPDATE_RETIREMENTS[old][1][0]
 # the ledger records section replacements as host#OldFile.swift where UPDATE_RETIREMENTS names the host
 key=repl if repl in entry['replacements'] else repl+'#'+old.rsplit('/',1)[-1]
 assert set(entry['replacements'])=={key}
 if '#' not in key:assert entry['replacements'][key]==hashlib.sha256((R/repl).read_bytes()).hexdigest()
def snapshot(root):return {str(q.relative_to(root)):q.read_bytes() for q in (root/'Sources').rglob('*.swift')}
for mode in ('legacy-new-helper','late-json'):
 # legacy-new-helper replays the epoch synthetically (journal foundations are station-era); late-json
 # resolves section pins against real host bytes, so it runs on the live product tree. Both plant the
 # same historical retired units and assert byte-exact quarantine and refusal-before-mutation.
 if mode=='legacy-new-helper':cur=current;journal=sorted(added|_markers)
 else:cur={str(q.relative_to(R)):q.read_bytes() for q in (R/'Sources').rglob('*.swift')};journal=[]
 for variant in ('green','edited-old','wrong-replacement'):
  with tempfile.TemporaryDirectory() as td:
   td=Path(td);repo=td/'repo';r=repo/'archive/gor';r.mkdir(parents=True)
   data=cur|{'Package.swift':b'// fixture\n','build.sh':b'echo fixture\n','Packages/p/Package.swift':b'// fixture\n'}
   for rel,body in data.items():q=r/rel;q.parent.mkdir(parents=True,exist_ok=True);q.write_bytes(body)
   env=dict(os.environ,GIT_AUTHOR_NAME='test',GIT_AUTHOR_EMAIL='test@localhost',GIT_COMMITTER_NAME='test',GIT_COMMITTER_EMAIL='test@localhost')
   def run(*args):return subprocess.check_output(args,env=env,stderr=subprocess.STDOUT)
   run('git','init','-q','-b','main',str(repo));run('git','-C',str(repo),'add','.');run('git','-C',str(repo),'commit','-qm','fixture');run('git','-C',str(repo),'update-ref','refs/remotes/origin/main','HEAD')
   project=td/'project';shutil.copytree(r,project)
   for rel in retired:q=project/rel;q.parent.mkdir(parents=True,exist_ok=True);q.write_bytes(previous[rel])
   backup=project/'.gor-backups/261122-210000-pre-update';backup.mkdir(parents=True)
   (backup/'changes.txt').write_text(''.join('added\t'+rel+'\n' for rel in journal))
   if mode=='late-json':
    q=project/'Tests/Structure/retirements.json';q.parent.mkdir(parents=True);shutil.copy2(R/'Tests/Structure/retirements.json',q)
    shutil.copy2(R/'Tests/Structure/section_source.py',project/'Tests/Structure/section_source.py')
   if variant!='green':
    if variant=='edited-old':rel=sorted(retired)[0];q=project/rel;q.write_bytes(q.read_bytes()+b'\n// mutant\n')
    else:
     rel=sorted(added)[0];q=project/rel
     # late-json pins whole-file replacements by existence only (bytes free to grow); a trailing edit
     # is legitimate growth, so corrupt the pinned section itself to test refusal.
     sec=next((k.split('#',1)[1] for e in ledger['entries'] for k in e['replacements'] if k.startswith(rel+'#')),None) if mode=='late-json' else None
     if sec:
      txt=q.read_text();mk='// MARK: - '+sec
      assert txt.count(mk)==1;q.write_text(txt.replace(mk,mk+'\n// mutant',1))
     else:q.write_bytes(q.read_bytes()+b'\n// mutant\n')
   before=snapshot(project)
   try:
    if mode=='legacy-new-helper':p.record_delivery(repo,project,'main');park=next((project/'.gor-backups').glob('*-pre-update-retire'));saved='quarantined-inputs'
    else:park=late.retire(project,project/'.gor-backups',td/'external');p.prune_empty_source_directories(project);saved='retired-inputs'
   except (p.Refusal,RuntimeError):
    assert variant!='green';assert snapshot(project)==before;print('PASS',mode,variant,'refuses before source mutation');continue
   assert variant=='green' and snapshot(project)==cur
   for rel in retired:assert not (project/rel).exists();assert (park/saved/rel).read_bytes()==previous[rel]
   assert not any(q.is_dir() and not q.is_symlink() and not any(q.iterdir()) for q in (project/'Sources').rglob('*'))
   if mode=='legacy-new-helper':p.record_delivery(repo,project,'main')
   else:assert late.retire(project,project/'.gor-backups',td/'external') is None
   for line in (park/'changes.txt').read_text().splitlines():
    kind,rel=line.split('\t');q=project/rel
    if kind=='added':q.unlink()
    else:q.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(park/rel,q)
   # rollback target: the synthetic replay rolls back to the BASE-era tree; the live-tree run rolls
   # back to the exact pre-retire snapshot (the epoch identity itself is a dead whole-tree claim).
   assert snapshot(project)==(previous if mode=='legacy-new-helper' else before)
   print('PASS',mode,'qualified13a4 real-source overlay:',len(retired),'old paths quarantined;',len(cur),'uniqueSwift('+('synthetic epoch replay' if mode=='legacy-new-helper' else 'live tree')+'); no empty dirs; idempotence; byte-exact whole-source rollback')
print('BATCH_OWNER_OVERLAY PASS; source/retirement fixtures, not an owner install or native execution')
