"""Ui move, epoch-reanchored 2026-12-08: actual prior-owner overlay, quarantine and rollback.
The station-era standalone targets are gone: units now live as grown sections in carriers (Sources/gor/App/MenuActions.swift, Sources/gor/Controller/PPController-Crop.swift, Sources/gor/UI/SidebarUI.swift, Sources/gor/UI/SpineUI.swift, Sources/gor/UI/Style.swift).
Byte-exactness of the retired units is pinned by the historical UPDATE_RETIREMENTS digests and the
fixture below (retirement succeeds only on the exact historical bytes); the dead whole-tree epoch claims
(88 files, live byte-identity, baseline multiset, Package.swift identity) were dropped - carrier content grew after the move.
The mpv-surface inventory section below is the gate12 re-anchored contract (2026-12-08)."""
from pathlib import Path
import csv, hashlib, importlib.util, io, json, os, shutil, subprocess, tempfile
R=Path(__file__).resolve().parents[2];OBJECT_REPO=Path(os.environ.get('GOR_OBJECT_REPO',str(R)))
BASE='7b4b62f0e0e0c0af5917924081b694c409cbe0a7'
spec=importlib.util.spec_from_file_location('ui_provenance',R/'tools/gor_provenance.py');p=importlib.util.module_from_spec(spec);spec.loader.exec_module(p)
import re as _re
_src=(R/'tools/gor_provenance.py').read_text()
p_retired=dict(_re.findall(r"'(Sources/gor/[^']+)': '(Sources/gor/[^']+)'",_src[_src.index('station_retired = {'):_src.index('required_foundations.update')]))
moves={'Sources/gor/GorUI/SpineUI.swift': 'Sources/gor/UI/SpineUI.swift', 'Sources/gor/GorUI/SidebarUI.swift': 'Sources/gor/UI/SidebarUI.swift', 'Sources/gor/GorUI/MenuActions.swift': 'Sources/gor/App/MenuActions.swift', 'Sources/gor/GorEffectsModel/PhotonFont.swift': 'Sources/gor/UI/Style.swift', 'Sources/gor/GorEffectsModel/VariationBroadcaster.swift': 'Sources/gor/UI/Style.swift', 'Sources/gor/GorFit/IconBarFit.swift': 'Sources/gor/UI/Style.swift', 'Sources/gor/GorUI/FlatControlRefreshGate.swift': 'Sources/gor/Controller/PPController-Crop.swift', 'Sources/gor/GorUI/PhotonActiveEngineHeader.swift': 'Sources/gor/UI/SpineUI.swift', 'Sources/gor/GorEffectsModel/AdaptiveColor.swift': 'Sources/gor/UI/Style.swift'}
old={k:subprocess.check_output(['git','-C',str(OBJECT_REPO),'show',BASE+':archive/gor/'+k]) for k in moves}
current={str(q.relative_to(R)):q.read_bytes() for q in (R/'Sources').rglob('*.swift')}
previous={k:v for k,v in current.items() if k not in set(moves.values())}|old
spec_ss=importlib.util.spec_from_file_location('ss',R/'Tests/Structure/section_source.py');ss=importlib.util.module_from_spec(spec_ss);spec_ss.loader.exec_module(ss)
ledger=json.loads((R/'Tests/Structure/retirements.json').read_text())
for a,b in moves.items():
 h=hashlib.sha256(old[a]).hexdigest();assert p.UPDATE_RETIREMENTS[a]==(h,(b,)),a
 e=next(e for e in ledger['entries'] if e['path']==a)
 for key,d in e['replacements'].items():
  host=key.partition('#')[0]
  assert host==b,(a,key,b)
  assert hashlib.sha256(ss.pinned_bytes(R,key)).hexdigest()==d,(a,key)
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
  assert all((project/b).is_file() for b in set(moves.values()));assert not (project/'Sources/gor/GorEffectsModel').exists();assert not (project/'Sources/gor/GorFit').exists();assert not (project/'Sources/gor/GorUI').exists()
  p.verify_installed(repo,run('git','-C',str(repo),'rev-parse','HEAD').decode().strip(),project)
  p.record_delivery(repo,project,'main')
  for line in (park/'changes.txt').read_text().splitlines():
   kind2,rel=line.split('\t');q=project/rel
   if kind2=='added':
    if q.exists():q.unlink()
   else:q.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(park/rel,q)
  assert snapshot(project)==previous
  print('PASS actual prior-owner overlay: 9 exact old paths quarantined, receipt/idempotence, carrier-era journal composition, empty GorEffectsModel/GorFit/GorUI pruned, exact whole-source rollback')
# mpv-surface inventory: the table is generated from the tree (Tests/PlayerBackend/inventory.py) and the
# contract lives in Tests/PlayerBackend/inventory_contract.py. A cell's anchor is its own call site, and
# an era cell resolves by kind and name to the row that carries it - never by row index, which is what
# rotted when UI->App, Picture->Viewport and Engine->Playback moved the tree.
import sys as _sys; _sys.path.insert(0,str(R/'Tests/PlayerBackend')); import inventory_contract as _inv
_inv_summary=_inv.check(R)
_cells,_ambiguous=_inv.station(R,'ui',193)
print('PASS inventory:',len(_cells),'station cells (%d resolved, %d ambiguous), %d-row table, every anchor carries its name'%(len(_cells)-_ambiguous,_ambiguous,_inv_summary['rows']))
print('UI_MOVE_GATE PASS; Darwin/native not run by this test')
