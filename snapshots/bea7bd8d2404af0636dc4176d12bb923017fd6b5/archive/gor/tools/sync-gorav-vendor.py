#!/usr/bin/env python3
"""Deterministic source-only gorav refresh. Never builds or changes app defaults.
Uses a local Git source; refuses unrecorded drift and unapproved local overlays.
All validation precedes writes. Upstream/local conflicts require a reviewed merge,
not an implicit preference. Does not remove files from the installed snapshot.
"""
import argparse,hashlib,json,re,subprocess
from pathlib import Path

def sha(data):return hashlib.sha256(data).hexdigest()
def git(repo,*args):return subprocess.check_output(['git','-C',str(repo),*args],stderr=subprocess.DEVNULL)
def eligible(name):
 # The boundary is deliberate, not incidental: when this tool scanned every file under dest, 15
 # non-eligible files (Tests/**/run-portable.sh, run-mutants.py, README.md) that upstream ships and
 # this tool does not manage made every refresh refuse with 'unrecorded vendor drift' while all 537
 # locked files matched byte for byte. Widen this only together with what the tool writes.
 return (name=='Package.swift' or (name.startswith(('Sources/','Tests/','Shaders/')) and Path(name).suffix in {'.swift','.c','.h','.metal','.modulemap','.lua'})
         # The notes that sit beside the sources they document (owner 2026-12-17 16:05): a .md under
         # Sources/ is part of the target it documents, and one of them - seek-composition-tests/
         # README-SEEKVECTORS.md, 2079 B upstream - was excluded from the package because it never
         # arrived, while the sync's suffix list was the reason it never arrived. Five such files exist
         # upstream, none in the vendor tree; the width is measured, not hoped for.
         or (name.startswith('Sources/') and Path(name).suffix=='.md')
         or name=='tools/p27-frame-tap-test.py'
         # G-050j: the provider patch step is a build input, not source, so it needs its own entry.
         # Exactly this directory and exactly these three files: the patch, the step that applies it,
         # and the lock that names both. Nothing else under archive/ is carried.
         or (name.startswith('archive/kits/ffmpeg-configure-diff/') and Path(name).name in
             {'gorav-7.1-http-redirect-crosshost.patch','apply-provider-patch.sh','provider-patch.lock.json'})
         # The hud-state harness reads its golden vectors and its fixture from its own directory, and
         # they are .json: without them the harness has no vectors to compare and reports every key
         # as a miss (29 keys on 2026-12-13). Only this directory, only .json.
         or (name.startswith('Sources/hud-state-tests/') and Path(name).suffix=='.json'))
def tree(repo,rev):
 rows={}
 for row in git(repo,'ls-tree','-rz',rev).split(b'\0'):
  if not row:continue
  meta,raw=row.split(b'\t');mode,kind,oid=meta.decode().split();name=raw.decode()
  if not eligible(name):continue
  if mode=='120000':continue  # dia-20261207-1820 B6: tree() skips symlinks
  if kind!='blob' or mode not in ('100644','100755'):raise ValueError('unsupported source mode: '+name)
  rows[name]=git(repo,'cat-file','blob',oid)
 return rows

def pin_declared(dest):
 """What the pin declares for this tree: {path: recorded digest} for adaptations and added files alike, and
 the declared paths it records no bytes for. The check and the refresh both read the pin through this one
 function, so neither can hold a different idea of what the pin said."""
 pin_path=Path(dest).parent.parent/'gorav-197d-pin.json'
 if not pin_path.is_file():return {},set()
 pin=json.loads(pin_path.read_text())
 digests=pin.get('adaptation_digests') or {}
 adapted={p:digests[p] for p in (pin.get('declared_adaptations') or []) if digests.get(p)}
 adapted.update({p:d for p,d in (pin.get('added_files') or {}).items() if d})
 return adapted,{p for p in (pin.get('declared_adaptations') or []) if not digests.get(p)}

def reviewed_merges(dest):
 """The pin's reviewed-merge records: {path: {base, upstream, merged, reason}}.

 A pin-declared adaptation that ALSO changed upstream cannot be carried by either side alone: the
 upstream bytes are the engine's new truth, ours are the local variant, and only a person can decide
 what the merged file says. Until 2026-12-16 the tool had no way to express that decision and refused
 with 'upstream/local conflict', so the owner's refresh to gorav dc5a15bb had to be hand-written and
 the tool's overlay and removal guards were skipped for it. A record here names the three byte
 digests the decision was made over - the pin's base, upstream at the revision, and the merged file -
 so the same transition can be replayed by the tool and a different one cannot borrow the record.
 """
 pin_path=Path(dest).parent.parent/'gorav-197d-pin.json'
 if not pin_path.is_file():return {}
 return (json.loads(pin_path.read_text()).get('reviewed_merges') or {})

def refresh(repo,revision,dest,preserve=(),write=False,accept_removal=()):
 dest=Path(dest);lock=json.loads((dest/'source-lock.json').read_text())
 revision=git(repo,'rev-parse',revision+'^{commit}').decode().strip()
 # Compare only what this tool manages. The lock records eligible paths alone, so scanning
 # every file under dest made an upstream script or README that eligible() excludes look like
 # unrecorded drift: 15 such files (Tests/**/run-portable.sh, run-mutants.py, README.md) sat in
 # the delivery tree and every refresh refused with "unrecorded vendor drift" while all 537
 # locked files matched byte for byte.
 actual={p.relative_to(dest).as_posix():p.read_bytes() for p in dest.rglob('*') if p.is_file() and p.name!='source-lock.json' and eligible(p.relative_to(dest).as_posix())}
 if any(p.is_symlink() for p in dest.rglob('*')):raise ValueError('vendor symlink refused')
 bad=drift(dest,extra=set(preserve))
 if bad:raise ValueError('unrecorded vendor drift: '+'; '.join('%s (%s)'%(p,r) for p,r in bad))
 adapted,_=pin_declared(dest)
 base=tree(repo,lock['revision']);upstream=tree(repo,revision)
 # An overlay is carried only when a record names it: the --preserve flag, the pin's declarations,
 # or the lock's own preserved_local from the refresh that carried it before. Nothing silently.
 carried=set(preserve)|set(adapted)|set((lock.get('preserved_local') or {}).get('files') or {})
 preserve=carried&set(actual)
 if not preserve.issubset(actual):raise ValueError('preserved path does not exist')
 overlays={p for p,b in actual.items() if base.get(p)!=b}
 if overlays-preserve:raise ValueError('unapproved local overlay: '+','.join(sorted(overlays-preserve)))
 output=dict(upstream);kept={};merges=reviewed_merges(dest);crossed={};local_only=set()
 for p in sorted(overlays):
  if upstream.get(p) not in (None,base.get(p),actual[p]):
   rec=merges.get(p) or {}
   named=(rec.get('base')==(sha(base[p]) if p in base else None) and rec.get('upstream')==sha(upstream[p])
          and rec.get('merged')==sha(actual[p]) and (rec.get('reason') or '').strip())
   if not named:
    raise ValueError('upstream/local conflict: '+p+' (this file is a declared adaptation and upstream changed it;'
                     ' a reviewed merge needs pin reviewed_merges['+p+'] naming base, upstream and merged digests'
                     ' plus a reason - see gorav-197d-pin.json)')
   crossed[p]=dict(rec)
  # The lock records the ENGINE bytes, never the carried overlay (drift() and check-gorav-pin R2 both
  # read it that way); the overlay is named by the pin below. A local file the engine does not have has
  # no engine bytes, so it records its own.
  kept[p]=sha(actual[p])
  if p not in upstream:local_only.add(p)
 accepted=set(accept_removal)
 removed=set(actual)-set(output)-local_only
 missing=removed-accepted
 if missing:raise ValueError('upstream removal needs separate review: '+','.join(sorted(missing)))
 if accepted-removed:raise ValueError('accepted removal is not an upstream removal: '+','.join(sorted(accepted-removed)))
 protected=['Sources/GorAVMacShell/FrameTap.swift','Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift','Sources/GorAVMacShell/ShellFrameSource.swift']
 result={'repository':lock['repository'],'revision':revision,'files':{p:sha(b) for p,b in sorted(output.items())}}
 if kept:result['preserved_local']={'base_revision':lock.get('preserved_local',{}).get('base_revision',lock['revision']),'files':kept}
 receipt={'source_revision':revision,'prior_revision':lock['revision'],'file_count':len(output),'changed':sorted(p for p in output if actual.get(p)!=output[p]),'preserved_local':kept,'reviewed_merges_crossed':sorted(crossed),'p27_unchanged':{p:actual[p]==output.get(p) for p in protected if p in actual}}
 if write:
  for p,b in sorted(output.items()):
   if p in kept:continue
   target=dest/p;target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(b)
  for p in sorted(removed):(dest/p).unlink()
  (dest/'source-lock.json').write_text(json.dumps(result,indent=2,sort_keys=True)+'\n')
  # (c) The provider lock carries the gorav revision it was built from, as a trailer the architecture
  # gate compares with the vendored lock's revision. The refresh owns both sides of that comparison, so
  # it rewrites the trailer here: a hand edit of the marker is exactly the drift this tool prevents.
  provider=dest.parent.parent/'ffmpeg-provider.lock'
  if provider.is_file():
   data=provider.read_bytes();marker=b'gorav_lock_source: '
   if marker in data:
    upstream,source=data.rsplit(marker,1)
    m=re.fullmatch(rb'goreda/gorav@([0-9a-f]{40}):(ffmpeg-provider\.lock [0-9a-f]{40}\n)',source)
    if not m:raise ValueError('provider lock source is malformed: '+str(provider))
    provider.write_bytes(upstream+marker+b'goreda/gorav@'+revision.encode()+b':'+m.group(2))
    receipt['provider_lock_source_revision']=revision
  # The pin follows the refresh. The engine identity moves with the lock, and every carried overlay is
  # declared here with its own bytes: a manifest the engine rewrote must not need a hand-written
  # declaration before the next sync, and R2/R6 measure exactly these two records against each other.
  pin=dest.parent.parent/'gorav-197d-pin.json'
  if pin.is_file():
   data=json.loads(pin.read_text());touched=False
   if data.get('engine_commit')!=revision:
    data['engine_commit']=revision
    data['engine_full_tree']=git(repo,'rev-parse',revision+'^{tree}').decode().strip()
    touched=True;receipt['pin_engine_commit']=revision
   declared=list(data.get('declared_adaptations') or [])
   digests=data.setdefault('adaptation_digests',{})
   reasons=data.setdefault('adaptation_reason',{})
   drops=dict(data.get('adaptation_drops') or {})
   added_files=data.setdefault('added_files',{})
   for p,d in sorted(kept.items()):
    if p in local_only:
     if added_files.get(p)!=d:added_files[p]=d;touched=True
     if p in drops:drops.pop(p);touched=True
     continue
    rec=(merges.get(p) or {}).get('reason') or 'carried local variant of a vendored path'
    if p not in declared:declared.append(p);touched=True
    if digests.get(p)!=d:digests[p]=d;touched=True
    if reasons.get(p)!=rec:reasons[p]=rec;touched=True
    if p in drops:drops.pop(p);touched=True
   if touched:
    data['declared_adaptations']=sorted(declared);data['adaptation_drops']=drops
    pin.write_text(json.dumps(data,indent=1,ensure_ascii=False)+'\n')
 return receipt
def drift(dest,extra=()):
 """Every eligible file whose bytes disagree with the lock, or that the lock lacks.

 A landing that writes into the vendored tree must update the lock in the same commit: the
 refresh below refuses unrecorded drift, so a stale lock blocks the next sync instead of
 showing up where the write happened.

 The lock records the ENGINE bytes, so a local adaptation always disagrees with it. A path the
 pin declares adapted is not drift when its tree bytes equal the digest the pin records for it;
 a declared path whose bytes match neither the lock nor its recorded digest is still drift, so
 this does not make the check quieter, it makes it exact. 2026-12-14: without this the install
 refused on six intended paths, and the pin alone could not clear it.
 """
 dest=Path(dest);lock=json.loads((dest/'source-lock.json').read_text())
 pin_path=dest.parent.parent/'gorav-197d-pin.json'
 adapted={}
 nodigit=set()
 if pin_path.is_file():
  pin=json.loads(pin_path.read_text())
  digests=pin.get('adaptation_digests') or {}
  adapted={p:digests[p] for p in (pin.get('declared_adaptations') or []) if digests.get(p)}
  nodigit={p for p in (pin.get('declared_adaptations') or []) if not digests.get(p)}
  adapted.update({p:d for p,d in (pin.get('added_files') or {}).items() if d})
 exp=dict(lock['files']);exp.update(adapted)
 actual={p.relative_to(dest).as_posix():sha(p.read_bytes()) for p in dest.rglob('*')
         if p.is_file() and p.name!='source-lock.json' and eligible(p.relative_to(dest).as_posix())}
 out=[]
 # Three classes, three names. They used to print one phrase between them, so a reader could not tell a
 # file that was added to the tree from one that was deleted from it from one whose bytes moved - and a
 # vendored tree that grows a file nobody recorded is the same defect as one whose file quietly changed.
 for p in sorted(set(actual)|set(lock['files'])|set(exp)):
  if actual.get(p)==exp.get(p) or p in extra:continue
  if p in nodigit:reason='declared without recorded bytes'
  elif p not in exp:reason='untracked in tree'
  elif p not in actual:reason='missing from tree'
  else:reason='vendor lock drift'
  out.append((p,reason))
 return out


if __name__=='__main__':
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--source-repo',default='');p.add_argument('--revision',default='');p.add_argument('--dest',type=Path,default=Path(__file__).resolve().parents[1]/'Packages/gorav');p.add_argument('--preserve',action='append',default=[]);p.add_argument('--accept-removal',action='append',default=[],metavar='PATH',
                help='upstream deletion reviewed and accepted for this refresh; recorded in the receipt')
 p.add_argument('--write',action='store_true')
 p.add_argument('--check',action='store_true',help='compare the tree against its lock and exit non-zero on drift')
 a=p.parse_args()
 if not a.check and not (a.source_repo and a.revision):
  raise SystemExit('--source-repo and --revision are required unless --check is used')
 if a.check:
  bad=drift(a.dest)
  for name,reason in bad:print(reason+': '+name)
  raise SystemExit(1 if bad else 0)
 try:print(json.dumps(refresh(a.source_repo,a.revision,a.dest,a.preserve,a.write,a.accept_removal),indent=2,sort_keys=True))
 except (ValueError,subprocess.CalledProcessError) as e:p.exit(1,'REFUSED: '+str(e)+'\n')
