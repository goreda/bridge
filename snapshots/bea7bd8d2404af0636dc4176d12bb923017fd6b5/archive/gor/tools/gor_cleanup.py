#!/usr/bin/env python3
"""Exact-path gor cleanup. plan/apply/rollback, no recursive deletion.

apply consumes a reviewed plan with content hashes. It moves only the three
obsolete script backups and the four root records. It never purges custody.
Run from build.sh only after new docs/ readers are installed.
"""
import argparse, contextlib, datetime, hashlib, json, os, stat, sys
from pathlib import Path

BACKUPS = ('build.sh.install-prev', 'build.sh.pre-r6-backup', 'build.sh.pre-r61-backup')
DOCS = ('ARCHITECTURE.md', 'HANDOFF.md', 'MEMORY.md', 'VENDOR.md')
KEEP = ('gor.app', 'Resources', 'Sources', 'Packages', 'Tests', 'models',
        'selftest-fixtures', 'whisper-cpp-src', '.gor-backups', '.gor-stage',
        '.gor-mirror', '.gor-capture-pending', 'gor.xcworkspace')

class Stop(Exception): pass

def ensure(ok, reason):
    if not ok: raise Stop(reason)

def fingerprint(p, allow_links=False):
    st = p.lstat()
    ensure(stat.S_ISREG(st.st_mode), 'not a regular file: ' + str(p))
    ensure(allow_links or st.st_nlink == 1, 'hardlink protected: ' + str(p))
    ensure(st.st_uid == os.getuid(), 'unexpected file owner: ' + str(p))
    h = hashlib.sha256()
    with p.open('rb') as f:
        ensure(os.fstat(f.fileno()).st_ino == st.st_ino, 'identity changed')
        for block in iter(lambda: f.read(1024*1024), b''): h.update(block)
        end = os.fstat(f.fileno())
    ensure((st.st_dev,st.st_ino,st.st_size,st.st_mtime_ns)==
           (end.st_dev,end.st_ino,end.st_size,end.st_mtime_ns), 'file changed while reading')
    return dict(sha256=h.hexdigest(), bytes=st.st_size, mode=stat.S_IMODE(st.st_mode))

def same(p, fp, allow_links=False):
    return fingerprint(p, allow_links=allow_links) == fp

def sync_dir(p):
    fd=os.open(p,os.O_RDONLY)
    try: os.fsync(fd)
    finally: os.close(fd)

def move_exclusive(src, dst, fp):
    # Regular files, same volume. link fails atomically if dst exists. A crash
    # between link and unlink leaves two names for the same preserved bytes.
    os.link(src,dst,follow_symlinks=False)
    ensure(same(dst,fp,True) and os.path.samestat(src.lstat(),dst.lstat()),'move identity mismatch')
    sync_dir(dst.parent)
    src.unlink();sync_dir(src.parent)
    ensure(same(dst,fp),'move readback mismatch')

def safe_root(raw):
    p = Path(raw).absolute()
    ensure(p == p.resolve(), 'symlinked root or ancestor')
    ensure(p.is_dir() and p.stat().st_uid == os.getuid(), 'root owner/type mismatch')
    ensure((p/'build.sh').is_file() and not (p/'build.sh').is_symlink(), 'missing build.sh')
    return p

def safe_parent(p):
    ensure(p == p.resolve(), 'symlinked parent: ' + str(p))
    ensure(p.is_dir() and p.stat().st_uid == os.getuid(), 'unsafe parent')

def save(p, data):
    tmp = p.with_name(p.name+'.writing')
    flags = os.O_WRONLY|os.O_CREAT|os.O_EXCL
    fd = os.open(tmp, flags, 0o600)
    try:
        with os.fdopen(fd,'w') as f:
            json.dump(data,f,indent=2);f.write('\n');f.flush();os.fsync(f.fileno())
        os.replace(tmp,p)
        d = os.open(p.parent,os.O_RDONLY)
        try: os.fsync(d)
        finally: os.close(d)
    finally:
        if tmp.exists(): tmp.unlink()

def plan(root):
    items=[]
    for name in BACKUPS+DOCS:
        p=root/name
        if not os.path.lexists(p): continue
        fp=fingerprint(p)
        kind='DELETE_AFTER_BACKUP' if name in BACKUPS else 'MOVE_TO_DOCS'
        dest='custody/'+name if name in BACKUPS else 'docs/'+name
        row=dict(path=name, action=kind, destination=dest, fingerprint=fp)
        if name in DOCS:
            docs=root/'docs'
            if docs.exists(): safe_parent(docs)
            dst=root/dest
            if os.path.lexists(dst):
                # A different docs version may be the newly delivered replacement.
                # Its identity must be reviewed explicitly in this plan.
                row['existing_destination']=fingerprint(dst)
        items.append(row)
    return dict(version=1,root=str(root),build_script=fingerprint(root/'build.sh'),items=items,keep=list(KEEP),
                rule='No purge, exact-path custody only; new docs readers must be installed before apply.')

def own_update_state(root):
    """True when .gor-update-state.json is THIS run's own sidecarless record, not another run's state.

    A successful --update writes that file in its prepare phase and removes it in finish, and finish
    runs only after the result capture is queued - on the default path that is a background process,
    so the file is still on disk when this cleanup runs from the exit trap. The gate below used to
    read that as "active or unresolved state" and skip the whole cleanup on every run: the owner's
    2026-12-15 23:0x install of d75d3c4 and his next install of 021b851 both reported
    "cleanup preserved existing data: active or unresolved state: .gor-update-state.json".

    The file names its owner_pid, and build.sh passes its own pid to both the prepare that wrote it
    and this apply. So a file naming this process's parent is this run's own record: reported, left
    for finish to remove, never a reason to skip. Any other owner - live or not - still blocks,
    because a second run's state is exactly what this gate exists for.
    """
    state=root/'.gor-update-state.json'
    if not os.path.lexists(state):return False
    try:owner=json.loads(state.read_text()).get('owner_pid')
    except Exception:owner=None
    if owner is None:return False
    if str(owner)==str(os.getppid()):return True
    # A pid that is not alive cannot own an ACTIVE state: it is the leftover of a run that died
    # before finish could unlink it (SIGKILL, a trap that never ran, a power loss). Blocking on it
    # skipped the whole cleanup on every later run, and the owner's log read "cleanup preserved
    # existing data: active or unresolved state: .gor-update-state.json" with nothing to do about
    # it. A pid that is alive and not ours still blocks: that is the case this gate exists for.
    try:
        os.kill(int(owner),0)
    except ProcessLookupError:
        return True
    except (OSError,ValueError):
        return False
    return False

def state_owner_note(root):
    """The pids behind the state-file gate, so the next log line says which one it saw."""
    state=root/'.gor-update-state.json'
    try:owner=json.loads(state.read_text()).get('owner_pid')
    except Exception:owner=None
    if owner is None:return ' (no owner_pid in the file; this run is pid %d)' % os.getppid()
    return ' (owner_pid=%s, this run is pid %d)' % (owner,os.getppid())

def locks_clear(root):
    for n in ('.gor-source.lock','.gor-update.lock'):
        ensure(not os.path.lexists(root/n),'active or unresolved state: '+n)
    ensure(own_update_state(root) or not os.path.lexists(root/'.gor-update-state.json'),
           'active or unresolved state: .gor-update-state.json'+state_owner_note(root))

@contextlib.contextmanager
def project_lock(root, owner_pid=None):
    lock=root/'.gor-build.lock';owned=False
    if owner_pid is not None:
        ensure(owner_pid==os.getppid(),'lock handoff must be direct parent')
        ensure(lock.is_dir() and not lock.is_symlink(),'missing parent build lock')
        ensure((lock/'pid').read_text().strip()==str(owner_pid),'parent lock identity mismatch')
        os.kill(owner_pid,0)
    else:
        try: lock.mkdir(mode=0o700)
        except FileExistsError: raise Stop('build lock active; no cleanup')
        owned=True;(lock/'pid').write_text(str(os.getpid())+'\n')
    try: yield
    finally:
        if owned:
            ensure((lock/'pid').read_text().strip()==str(os.getpid()),'lock ownership changed')
            (lock/'pid').unlink();lock.rmdir()

def apply(root, p, backup_parent, readers_ready, owner_pid=None, list_only=False):
    with project_lock(root,owner_pid):
        return _apply(root,p,backup_parent,readers_ready,list_only)

def _apply(root, p, backup_parent, readers_ready, list_only=False):
    ensure(readers_ready, 'docs reader migration not confirmed')
    ensure(p['version']==1 and p['root']==str(root), 'plan root/version mismatch')
    locks_clear(root)
    own_state=own_update_state(root)
    ensure(p==plan(root),'plan changed; re-review exact hashes before cleanup')
    if list_only:  # block dia-20261207-1545 C: print every path with its size, change nothing
        for item in p['items']:
            print('would %s %s bytes=%s' % (item['action'], item['path'], item['fingerprint']['bytes']))
        return dict(status='LIST_ONLY',items=len(p['items']),bytes=sum(i['fingerprint']['bytes'] for i in p['items']),moved=0,own_update_state=own_state)
    parent=Path(backup_parent).absolute()
    # No new persistent checkout, cache or backup is created in gor.
    ensure(not parent.is_relative_to(root) and not root.is_relative_to(parent), 'backup must be a separate directory outside gor')
    parent.mkdir(parents=True,exist_ok=True,mode=0o700);safe_parent(parent)
    ensure(parent.stat().st_dev==root.stat().st_dev,'cross-device custody unsupported, nothing moved')
    stamp=datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%S.%fZ')
    backup=parent/(stamp+'-cleanup');backup.mkdir(mode=0o700)
    (backup/'custody').mkdir(mode=0o700)
    j=dict(version=1,root=str(root),backup=str(backup),status='APPLYING',operations=[],plan=p)
    journal=backup/'journal.json';save(journal,j)
    lock=root/'.gor-cleanup.lock'
    try: lock.mkdir(mode=0o700)
    except FileExistsError: raise Stop('cleanup lock exists, resume/rollback prior journal first')
    try:
        for item in p['items']:
            src=root/item['path'];fp=item['fingerprint']
            ensure(same(src,fp),'source changed')
            custody=backup/'custody'/item['path']
            dst=root/item['destination'] if item['action']=='MOVE_TO_DOCS' else custody
            if item['action']=='MOVE_TO_DOCS':
                docs=root/'docs'
                if not docs.exists(): docs.mkdir()
                safe_parent(docs)
                if 'existing_destination' in item:
                    ensure(same(dst,item['existing_destination']),'docs destination changed')
                    # Preserve the old root, retain newly delivered docs bytes.
                    dst=custody
                else: ensure(not os.path.lexists(dst),'destination collision')
            ensure(not os.path.lexists(dst),'destination collision')
            op=dict(source=str(src),destination=str(dst),fingerprint=fp,state='PREPARED')
            j['operations'].append(op);save(journal,j)
            # rename keeps original bytes/mode; journal PREPARED survives interruption.
            move_exclusive(src,dst,fp)
            ensure(same(dst,fp),'post-move readback failed')
            op['state']='MOVED';save(journal,j)
        j['status']='APPLIED';save(journal,j)
    except BaseException:
        j['status']='INTERRUPTED';save(journal,j);raise
    finally:
        lock.rmdir()
    return dict(status=j['status'],journal=str(journal),rollback=['python3',str(Path(__file__).resolve()),'rollback','--root',str(root),'--journal',str(journal)],
                bytes_relocated=sum(o['fingerprint']['bytes']for o in j['operations']),disk_space_freed=0,own_update_state=own_state)

def rollback(root, journal, owner_pid=None):
    with project_lock(root,owner_pid):
        return _rollback(root,journal)

def _rollback(root, journal):
    path=Path(journal).absolute();safe_parent(path.parent)
    j=json.loads(path.read_text());ensure(j['version']==1 and j['root']==str(root),'journal mismatch')
    backup=Path(j['backup']);ensure(backup==path.parent and not backup.is_relative_to(root),'bad custody root')
    locks_clear(root)
    for op in reversed(j['operations']):
        src=Path(op['source']);dst=Path(op['destination']);fp=op['fingerprint']
        ensure(src.parent==root and src.name in BACKUPS+DOCS,'source outside allowed exact list')
        ensure(dst==backup/'custody'/src.name or dst==root/'docs'/src.name,'unexpected destination')
        safe_parent(dst.parent)
        if os.path.lexists(src):
            if os.path.lexists(dst):
                ensure(os.path.samestat(src.lstat(),dst.lstat()) and same(src,fp,True),'rollback collision, preserve both')
                dst.unlink()
            ensure(same(src,fp),'restored source changed')
        else:
            ensure(same(dst,fp),'custody changed or missing')
            move_exclusive(dst,src,fp)
        op['state']='RESTORED';save(path,j)
    j['status']='ROLLED_BACK';save(path,j)
    return dict(status=j['status'],journal=str(path))

def main():
    a=argparse.ArgumentParser(description=__doc__);a.add_argument('mode',choices=('plan','apply','rollback'));a.add_argument('--root',required=True)
    a.add_argument('--plan');a.add_argument('--journal');a.add_argument('--backup-parent');a.add_argument('--docs-readers-ready',action='store_true');a.add_argument('--build-owner-pid',type=int);a.add_argument('--list-only',action='store_true')
    v=a.parse_args();root=safe_root(v.root)
    if v.mode=='plan': result=plan(root)
    elif v.mode=='apply':
        ensure(v.plan and v.backup_parent,'apply needs reviewed --plan and --backup-parent')
        result=apply(root,json.loads(Path(v.plan).read_text()),v.backup_parent,v.docs_readers_ready,v.build_owner_pid,v.list_only)
    else:
        ensure(v.journal,'rollback needs --journal');result=rollback(root,v.journal,v.build_owner_pid)
    print(json.dumps(result,indent=2))
if __name__=='__main__':
    try: main()
    except (Stop,OSError,ValueError,KeyError) as e:
        print('cleanup preserved existing data: '+str(e),file=sys.stderr);sys.exit(2)
