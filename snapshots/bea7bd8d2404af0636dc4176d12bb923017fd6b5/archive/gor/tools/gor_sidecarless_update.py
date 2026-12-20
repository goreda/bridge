#!/usr/bin/env python3
"""gor-only update route WITHOUT the sidecar, plus exact sidecar retirement. SOURCE CANDIDATE, Linux fixtures only.
Not run on a Mac. No native/private-auth qualification. Disk: ESTIMATE + post-measure report, never a hard cap.
Order: lock -> estimate -> own temp -> gor-only acquire at a pinned tip -> drain durable capture queue (remote ACK)
       -> install (caller) -> continuation proof bound to tip+source manifest -> retire sidecar -> own-temp cleanup (always).
The sidecar is retired ONLY after install+continuation succeeded and every legacy capture has a remote ACK.
No path here pulls, clones or fetches a full monorepo: acquisition is one pinned-tip shallow, blob-less, sparse /archive/gor/."""
import os,sys,stat,json,time,errno,fcntl,shutil,hashlib,tempfile,subprocess,importlib.util,secrets,re
from pathlib import Path
ORIGIN='https://github.com/goreda/instinct.git';BRANCH='mac-source-sync-20261103'
QUEUE_NAME='.gor-capture-pending';SIDECAR_REL=('Downloads','gor-repo-sync')
OPERATIONAL={'build-r6-candidate.sh','capture.log','sync.sh','sync.sh.install-prev','sync.sh.pre-r61-backup'}

def _macos_metadata(rel):
    """macOS writes these into any directory a Finder window touched; they are not work."""
    name=rel.rsplit('/',1)[-1]
    return name=='.DS_Store' or name.startswith('._')


def dirty_blockers(status_lines):
    """Porcelain status lines that block a retirement: everything except untracked operational
    files and untracked macOS metadata (.DS_Store, ._*). A modified tracked file always blocks."""
    bad=[]
    for line in status_lines:
        if not line.strip():
            continue
        rel=line[3:] if len(line)>3 else ''
        if line.startswith('?? ') and (rel in OPERATIONAL or _macos_metadata(rel)):
            continue
        bad.append(line)
    return bad


def dirty_refusal(bad):
    """Name every blocking entry, one per line, so the owner can see what stopped the delete."""
    return Refusal('sidecar dirty/unpublished files; no delete; blocking:\n' + '\n'.join(bad))
class Refusal(RuntimeError):pass

def _env():
    e=dict(os.environ,GIT_TERMINAL_PROMPT='0',GIT_OPTIONAL_LOCKS='0',GIT_PAGER='cat')
    for k in ('GIT_DIR','GIT_WORK_TREE','GIT_INDEX_FILE'):e.pop(k,None)
    return e
def _git_deadline(phase):
    return 600 if phase=='checkout' else 300 if phase=='fetch' else 120

def _git_executable(e):
    # build.sh supplies the underlying executable before installing its wrapper.
    # Standalone module invocation discovers git once from PATH; wrapped invocation
    # must supply GOR_REAL_GIT and may never silently fall back to the wrapper.
    real=e.get('GOR_REAL_GIT')
    if real is not None:
        if not real or not os.path.isabs(real):raise ValueError('invalid-executable')
    else:
        if e.get('GOR_BUILD_SH_SHA256_AT_START') or e.get('GOR_SNAPSHOT'):raise ValueError('missing-underlying-executable')
        real=shutil.which('git')
    if not real:raise ValueError('missing-executable')
    real=os.path.realpath(real)
    if not os.path.isfile(real) or not os.access(real,os.X_OK):raise ValueError('invalid-executable')
    return real

def _git_stop(p):
    # Kill even when the leader exited: a descendant can still hold its pipes.
    try:os.killpg(p.pid,9)
    except ProcessLookupError:pass
    except OSError:pass
    try:p.communicate(timeout=1)
    except BaseException:
        for pipe in (p.stdout,p.stderr):
            try:
                if pipe:pipe.close()
            except BaseException:pass
        try:p.wait(timeout=1)
        except BaseException:pass
    finally:
        for pipe in (p.stdout,p.stderr):
            try:
                if pipe:pipe.close()
            except BaseException:pass

def git(repo,*a,lazy=True,offline=False):
    """One bounded deadline per phase; shallow/filter/sparse acquisition unchanged.
    Scope is unchanged; actual transferred bytes/time and owner peak are NOT_MEASURED.
    """
    phase=a[0] if a else 'unknown';limit=_git_deadline(phase);started=time.monotonic();p=None;completed=False
    def refusal(rc,reason):
        return Refusal('git phase='+phase+' rc='+str(rc)+' reason='+reason+' elapsed_s='+str(round(time.monotonic()-started,1))+' deadline_s='+str(limit)+'; phase did not complete')
    try:
        e=_env()
        if not lazy:e['GIT_NO_LAZY_FETCH']='1'
        executable=_git_executable(e)
        pre=['-c','protocol.allow=never'] if offline else []
        print('ACQUIRE_GIT phase='+phase+' state=started deadline_s='+str(limit),file=sys.stderr,flush=True)
        p=subprocess.Popen([executable,'-c','maintenance.auto=false','-c','gc.auto=0',*pre,'-C',str(repo),*a],env=e,stdout=subprocess.PIPE,stderr=subprocess.PIPE,start_new_session=True)
        while True:
            remaining=limit-(time.monotonic()-started)
            if remaining<=0:raise refusal(124,'deadline')
            try:out,err=p.communicate(timeout=min(15,remaining));break
            except subprocess.TimeoutExpired:
                if time.monotonic()-started>=limit:raise refusal(124,'deadline')
                print('ACQUIRE_GIT phase='+phase+' state=working elapsed_s='+str(round(time.monotonic()-started,1)),file=sys.stderr,flush=True)
        if p.returncode:
            text=err.decode('utf-8','replace').lower()
            reason=('no-space' if 'no space left' in text else 'authentication' if 'authentication failed' in text or 'could not read username' in text else 'network' if any(s in text for s in ('could not resolve','unable to access','connection timed out','connection reset')) else 'git-exit')
            raise refusal(p.returncode,reason)
        completed=True
        print('ACQUIRE_GIT phase='+phase+' state=done elapsed_s='+str(round(time.monotonic()-started,1)),file=sys.stderr,flush=True)
        return out
    except Refusal:raise
    except (KeyboardInterrupt,SystemExit):raise refusal(130,'interrupted') from None
    except BaseException as error:
        reason='invalid-executable' if isinstance(error,ValueError) else 'spawn-or-io-error'
        raise refusal(126,reason) from None
    finally:
        if p is not None:
            if not completed:_git_stop(p)
            else:
                for pipe in (p.stdout,p.stderr):
                    try:
                        if pipe:pipe.close()
                    except BaseException:pass

# ---------- fd-safe filesystem helpers ----------
def _sha(b):return hashlib.sha256(b).hexdigest()
def _quiet(chan):
    """The capture helper prints CAPTURE_ACK lines to stdout; prepare/drain stdout is a JSON contract, so helper output goes to stderr."""
    def f(p):
        old=sys.stdout
        try:
            sys.stdout=sys.stderr
            return chan.send(p)
        finally:sys.stdout=old
    return f
def _open_dir(name,dirfd=None):return os.open(name,os.O_RDONLY|os.O_DIRECTORY|os.O_NOFOLLOW,dir_fd=dirfd)
def _fsync_dir(path):
    fd=os.open(path,os.O_RDONLY|os.O_DIRECTORY)
    try:os.fsync(fd)
    finally:os.close(fd)
def inventory_fd(rootfd,hash_prefix=('.git/'+'gor-capture-pending',)):
    rootdev=os.fstat(rootfd).st_dev
    """Walk via directory fds, never following links. Refuses symlink/special/hardlinked entries. Queue files are content-hashed."""
    rows={}
    def walk(fd,rel):
        for n in sorted(os.listdir(fd)):
            r=(rel+'/'+n) if rel else n;st=os.stat(n,dir_fd=fd,follow_symlinks=False)
            if stat.S_ISLNK(st.st_mode) or not (stat.S_ISDIR(st.st_mode) or stat.S_ISREG(st.st_mode)):raise Refusal('sidecar alias/special entry refused: '+r)
            if stat.S_ISREG(st.st_mode):
                if st.st_nlink!=1:raise Refusal('sidecar hardlink refused: '+r)
                h=None
                if any(r.startswith(p+'/') for p in hash_prefix):
                    f=os.open(n,os.O_RDONLY|os.O_NOFOLLOW,dir_fd=fd)
                    try:h=_sha(os.read(f,st.st_size+1) if st.st_size<(64<<20) else b'BIG'+str(st.st_size).encode())
                    finally:os.close(f)
                rows[r]=('f',st.st_dev,st.st_ino,st.st_size,st.st_mtime_ns,h)
            else:
                if st.st_dev!=rootdev:raise Refusal('mount boundary inside sidecar refused: '+r)
                rows[r]=('d',st.st_dev,st.st_ino);sub=_open_dir(n,fd)
                try:
                    if os.fstat(sub).st_ino!=st.st_ino:raise Refusal('directory swapped during inventory: '+r)
                    walk(sub,r)
                finally:os.close(sub)
    walk(rootfd,'');return rows
def rm_fd(dirfd,name,inv=None,rel='',root_dev=None):
    """Remove name under dirfd bottom-up through fds. With inv, every entry must match its inventoried (dev,ino); an unknown or swapped
    entry stops the removal. Every directory must be on root_dev (mount boundary). Symlinks are unlinked, never followed."""
    st=os.stat(name,dir_fd=dirfd,follow_symlinks=False)
    if inv is not None and rel:
        row=inv.get(rel)
        if row is None or (row[1],row[2])!=(st.st_dev,st.st_ino):raise Refusal('entry changed before delete: '+rel)
    if root_dev is not None and st.st_dev!=root_dev:raise Refusal('mount boundary inside tree refused: '+(rel or name))
    if stat.S_ISDIR(st.st_mode):
        fd=_open_dir(name,dirfd)
        try:
            if os.fstat(fd).st_ino!=st.st_ino:raise Refusal('directory swapped before delete')
            for n in os.listdir(fd):rm_fd(fd,n,inv,(rel+'/'+n) if rel else n,root_dev)
        finally:os.close(fd)
        os.rmdir(name,dir_fd=dirfd)
    else:os.unlink(name,dir_fd=dirfd)
def rm_root(pfd,name,ident,inv=None):
    """Delete the directory `name` under pfd ONLY if it is the exact inode `ident`=(dev,ino). The root is first renamed to a private tombstone
    name inside the same parent (atomic), its identity is re-verified through the tombstone, and only the tombstone is emptied and removed.
    A replacement directory that appears at `name` is therefore never touched. A tombstone left by a crash is reported, never auto-reused."""
    tomb='.gor-retiring-'+secrets.token_hex(8)
    st=os.stat(name,dir_fd=pfd,follow_symlinks=False)
    if (st.st_dev,st.st_ino)!=ident or not stat.S_ISDIR(st.st_mode):raise Refusal('root identity changed before delete')
    os.rename(name,tomb,src_dir_fd=pfd,dst_dir_fd=pfd)
    ts=os.stat(tomb,dir_fd=pfd,follow_symlinks=False)
    if (ts.st_dev,ts.st_ino)!=ident:
        # we moved something that is not the inventoried root: put it back if the name is still free, then refuse
        try:os.rename(tomb,name,src_dir_fd=pfd,dst_dir_fd=pfd)
        except OSError:pass
        raise Refusal('root identity changed during delete; moved entry restored when possible')
    rm_fd(pfd,tomb,inv,'',ident[0]);return tomb

class OwnTemp:
    """Temp work dir that proves it is ours (marker with token + dev/ino) before it is ever removed."""
    def __init__(self,parent=None):self.parent=parent;self.path=None
    @classmethod
    def restore(cls,path,token,dev,ino):
        t=cls();t.path=Path(path);t.token=token;t.ident=(dev,ino);return t
    def create(self):
        self.path=Path(tempfile.mkdtemp(prefix='gor-update-',dir=self.parent));os.chmod(self.path,0o700)
        st=os.lstat(self.path);self.token=secrets.token_hex(16)
        (self.path/'.gor-own-temp').write_text(json.dumps({'token':self.token,'pid':os.getpid(),'dev':st.st_dev,'ino':st.st_ino}))
        self.ident=(st.st_dev,st.st_ino);return self.path
    def cleanup(self):
        if self.path is None:return 'never-created'
        p=self.path
        try:pfd=_open_dir(str(p.parent))
        except OSError:return 'already-absent'
        try:
            try:st=os.stat(p.name,dir_fd=pfd,follow_symlinks=False)
            except FileNotFoundError:return 'already-absent'
            try:
                if not stat.S_ISDIR(st.st_mode) or (st.st_dev,st.st_ino)!=self.ident:raise Refusal('identity')
                dfd=_open_dir(p.name,pfd)
                try:
                    if (os.fstat(dfd).st_dev,os.fstat(dfd).st_ino)!=self.ident:raise Refusal('identity')
                    mfd=os.open('.gor-own-temp',os.O_RDONLY|os.O_NOFOLLOW,dir_fd=dfd)
                    try:m=json.loads(os.read(mfd,4096).decode())
                    finally:os.close(mfd)
                finally:os.close(dfd)
                if m.get('token')!=self.token:raise Refusal('marker')
            except Exception:return 'REFUSED-not-provably-own: left in place'
            try:rm_root(pfd,p.name,self.ident)
            except Refusal as e:return 'REFUSED-'+str(e)
            return 'removed'
        finally:os.close(pfd)

def source_manifest(source_dir):
    """sha256 over sorted (relative path, mode, content sha256) of regular files. Symlinks (file or directory) and special files REFUSE.
    This is a binding value between acquisition, install and continuation. It is NOT a committed-tree proof: gor_provenance / delivery-mode
    verification in build.sh stays the gate for that."""
    rows=[];root=Path(source_dir)
    for here,ds,fs in os.walk(root,followlinks=False):
        ds[:]=[d for d in ds if d!='.git']
        for n in list(ds)+list(fs):
            q=Path(here)/n;st=os.lstat(q)
            if stat.S_ISLNK(st.st_mode) or not (stat.S_ISDIR(st.st_mode) or stat.S_ISREG(st.st_mode)):raise Refusal('source symlink/special entry refused: '+str(q.relative_to(root)))
        for n in sorted(fs):
            q=Path(here)/n;st=os.lstat(q);rows.append(str(q.relative_to(root))+'\0%o\0'%(st.st_mode&0o7777)+_sha(q.read_bytes()))
    return _sha('\n'.join(sorted(rows)).encode())
def allocated(root):
    t=0
    for here,ds,fs in os.walk(root,followlinks=False):
        for n in ds+fs:t+=os.lstat(Path(here)/n).st_blocks*512
    return t

def measured_bytes(root):
    """Regular-file logical bytes; no symlink following, not peak allocation or wire traffic."""
    root=Path(root)
    if root.is_symlink():raise Refusal('measurement root is a symlink')
    total=0
    if not root.exists():return 0
    for here,ds,fs in os.walk(root,followlinks=False):
        ds[:]=[n for n in ds if not (Path(here)/n).is_symlink()]
        for n in fs:
            st=os.lstat(Path(here)/n)
            if stat.S_ISREG(st.st_mode):total+=st.st_size
    return total

def byte_snapshot(project):
    return {k:measured_bytes(Path(project)/p) for k,p in (('build','.build'),('backup','.gor-backups'))}

def finish_telemetry(project,report,chan=None,snapdir=None):
    """Post-retirement receipt, durably queued before send; failures retain the receipt."""
    report.setdefault('retirement',{'state':'SKIPPED','reason':'finish refused before retirement'})
    report['measurement_scope']='regular-file logical bytes; before/after deltas, NOT peak or total write IO; fetched is Git object-store disk bytes, NOT network transfer'
    data=('GOR_UPDATE_TELEMETRY '+json.dumps(report,sort_keys=True)+'\n').encode()
    # Keep a local final receipt even when the network or queue cannot accept it.
    path=Path(project)/'.gor-update-telemetry.json';tmp=path.with_suffix('.json.tmp')
    if path.is_symlink() or tmp.exists() or tmp.is_symlink():raise Refusal('telemetry receipt path occupied or aliased')
    with open(tmp,'xb') as f:f.write(data);f.flush();os.fsync(f.fileno())
    os.replace(tmp,path);_fsync_dir(path.parent)
    for n in range(60):
        stamp=time.strftime('%y%m%d-%H%M%S',time.localtime(time.time()+n))
        if not (queue_dir(project)/(stamp+'.txt')).exists():break
    else:raise Refusal('telemetry capture stamps occupied; local receipt kept')
    enqueue(project,stamp,data)
    if chan is not None:
        with tempfile.TemporaryDirectory(prefix='gor-telemetry-') as td:
            cap=Path(td)/'capture';cap.mkdir();git(cap,'init','-q');git(cap,'remote','add','origin',chan['origin'])
            channel=_load_channel(Path(project)/HELPER_NAME,chan['helper_sha']).Channel(cap)
            ok,bad=drain(project,lambda p:channel.send(p),Path(td)/'snap')
            return {'queued':True,'acked':len(ok),'failed':len(bad)}
    return {'queued':True,'remote_ack':'NOT_ATTEMPTED'}

# ---------- capture queue (project-local, outside any sidecar, durable before remote ACK) ----------
import re
HELPER_NAME='gor-capture-channel.py'
def _tip_helper_sha(src_root):
    """sha256 the TIP's architecture/delivery.tsv manifest pins for the capture helper (delivery.tsv: path<TAB>sha256<TAB>mode). Missing row/file = refuse."""
    f=Path(src_root)/'architecture'/'delivery.tsv'
    if not f.is_file() or f.is_symlink():raise Refusal('tip has no architecture/delivery.tsv; capture helper cannot be pinned')
    rows=[l.split('\t') for l in f.read_text().splitlines() if l.startswith(HELPER_NAME+'\t')]
    if len(rows)!=1 or not re.fullmatch('[0-9a-f]{64}',rows[0][1]):raise Refusal('tip delivery.tsv has no unique pinned row for '+HELPER_NAME)
    return rows[0][1]
def _load_channel(path,expect_sha):
    """Explicit helper path + sha256 pin (no dirname/sibling assumption). Bytes are read once, hashed, then executed from those same bytes."""
    import types
    path=Path(path)
    if path.is_symlink() or not path.is_file():raise Refusal('capture helper missing or symlink: '+str(path))
    data=path.read_bytes()
    if _sha(data)!=expect_sha:raise Refusal('capture helper bytes differ from the pinned sha256; refused')
    m=types.ModuleType('gor_capture_channel');m.__file__=str(path);exec(compile(data,str(path),'exec'),m.__dict__);return m
def queue_dir(project):
    q=Path(project)/QUEUE_NAME
    if q.is_symlink():raise Refusal('capture queue alias refused')
    q.mkdir(exist_ok=True);return q
def enqueue(project,stamp,data):
    """Durably persist a capture (fsync file + dir) BEFORE any remote work. Same stamp+bytes is idempotent; same stamp+other bytes refuses."""
    import re
    if not re.fullmatch(r'\d{6}-\d{6}',stamp):raise Refusal('capture stamp must be yymmdd-hhmmss')
    q=queue_dir(project);dest=q/(stamp+'.txt')
    if dest.exists():
        if dest.read_bytes()!=data:raise Refusal('persistent capture collision')
        return dest
    tmp=q/('.'+stamp+'.tmp')
    with open(tmp,'xb') as f:f.write(data);f.flush();os.fsync(f.fileno())
    os.rename(tmp,dest);_fsync_dir(q);return dest
def _read_nofollow(path):
    fd=os.open(path,os.O_RDONLY|os.O_NOFOLLOW)
    try:
        st=os.fstat(fd)
        if not stat.S_ISREG(st.st_mode):raise Refusal('capture entry is not a regular file')
        return b''.join(iter(lambda:os.read(fd,1<<20),b'')),(st.st_dev,st.st_ino)
    finally:os.close(fd)
def _write_ack(dest,ack,digest):
    """Atomic, durable ACK mark: tmp (O_EXCL|O_NOFOLLOW) + fsync, rename, fsync dir. The ACK records the digest of the bytes that were SENT."""
    t=str(dest.with_suffix('.ack.tmp'))
    try:os.unlink(t)
    except FileNotFoundError:pass
    fd=os.open(t,os.O_WRONLY|os.O_CREAT|os.O_EXCL|os.O_NOFOLLOW,0o600)
    try:os.write(fd,(ack+'\n'+digest+'\n').encode());os.fsync(fd)
    finally:os.close(fd)
    os.replace(t,dest.with_suffix('.ack'));_fsync_dir(dest.parent)
def acked(dest):
    a=dest.with_suffix('.ack')
    try:
        raw,_=_read_nofollow(str(a));cur,_=_read_nofollow(str(dest))
        return raw.decode().split()[1]==_sha(cur)
    except Exception:return False
def drain(project,send,snapdir):
    """Send every unACKed queue file from an immutable byte snapshot; ACK is recorded only for the snapshot digest and only if the queue file
    still has exactly those bytes afterwards (else it stays pending). All bytes are kept on any failure. Returns (acked_names,failed_names)."""
    q=queue_dir(project);ok=[];bad=[];sd=Path(snapdir);sd.mkdir(parents=True,exist_ok=True)
    for f in sorted(q.glob('*.txt')):
        try:
            if acked(f):ok.append(f.name);continue
            data,ident=_read_nofollow(str(f));digest=_sha(data)
            snap=sd/f.name
            if snap.exists():snap.unlink()
            fd=os.open(str(snap),os.O_WRONLY|os.O_CREAT|os.O_EXCL|os.O_NOFOLLOW,0o600)
            try:os.write(fd,data);os.fsync(fd)
            finally:os.close(fd)
            ack=send(snap)
            again,ident2=_read_nofollow(str(f))
            if _sha(again)!=digest or ident2!=ident:raise Refusal('capture changed while sending; stays pending')
            _write_ack(f,ack,digest);ok.append(f.name)
        except Exception:bad.append(f.name)
    return ok,bad

# ---------- exact sidecar retirement ----------
def retire_sidecar(home,project,send,lock_ok,after_ack=None,snapdir=None):
    """Delete exactly $HOME/Downloads/gor-repo-sync, only if every legacy capture is durably copied to the project queue AND remote-ACKed,
    the source is clean+published, and nothing changed since the inventory. `after_ack` is a test hook (race injection)."""
    if not lock_ok:raise Refusal('writer lock missing')
    if snapdir is None:snapdir=tempfile.mkdtemp(prefix='gor-snap-')
    home=Path(home).resolve();downloads=home/SIDECAR_REL[0];root=downloads/SIDECAR_REL[1]
    if not os.path.lexists(root):return {'state':'absent','captures':0}
    if downloads.is_symlink() or downloads.resolve()!=downloads or root.is_symlink() or root.resolve()!=root or root in (home,Path('/')) or root==Path(project).resolve():raise Refusal('sidecar path alias/root refused')
    pfd=_open_dir(str(downloads))
    try:
        try:rfd=_open_dir(root.name,pfd)
        except OSError:raise Refusal('sidecar is not a plain directory')
        try:
            ident=os.fstat(rfd);pst=os.fstat(pfd)
            if ident.st_dev!=pst.st_dev:raise Refusal('sidecar is a mount boundary; refused')
            if os.environ.get('GOR_UPDATE_LIST_ONLY')=='1':  # block dia-20261207-1545 C: first update after the lock fix lists, deletes nothing
                rows=[];total=0
                for ent in sorted(os.listdir(root)):
                    pth=root/ent;n=0
                    if pth.is_symlink() or pth.is_file():n=pth.lstat().st_size
                    else:
                        for dp,dn,fn in os.walk(pth,followlinks=False):
                            for f in fn:
                                try:n+=os.lstat(os.path.join(dp,f)).st_size
                                except OSError:pass
                    rows.append([str(pth),n]);total+=n
                    print('would delete %s bytes=%d'%(pth,n))
                print('would delete %s (the directory itself) total_bytes=%d'%(root,total))
                return {'state':'LIST_ONLY','root':str(root),'entries':rows,'total_bytes':total,'deleted':0}
            inv=inventory_fd(rfd)
            # source must be clean + published (local Git only, no network)
            st=git(root,'status','--porcelain','--untracked-files=all',lazy=False,offline=True).decode().splitlines()
            bad=dirty_blockers(st)
            if bad:raise dirty_refusal(bad)
            br=git(root,'symbolic-ref','--short','HEAD',lazy=False,offline=True).decode().strip()
            if git(root,'rev-parse','HEAD',lazy=False,offline=True)!=git(root,'rev-parse','refs/remotes/origin/'+br,lazy=False,offline=True):raise Refusal('unpublished local source commit; no delete')
            # 1) durable copy of every legacy capture into the project queue; 2) remote ACK; both before any delete
            qrel='.git/gor-capture-pending';legacy=[r for r in inv if r.startswith(qrel+'/') and r.endswith('.txt') and r.count('/')==qrel.count('/')+1]
            qfd=None
            try:qfd=_open_dir(qrel,rfd)
            except OSError:pass
            names=[]
            if qfd is not None:
                try:
                    for n in sorted(os.listdir(qfd)):
                        if not n.endswith('.txt'):continue
                        f=os.open(n,os.O_RDONLY|os.O_NOFOLLOW,dir_fd=qfd)
                        try:data=b''.join(iter(lambda:os.read(f,1<<20),b''))
                        finally:os.close(f)
                        stamp=n[:-4];enqueue(project,stamp,data);names.append(n)
                finally:os.close(qfd)
            ok,bad=drain(project,send,snapdir)
            if bad:raise Refusal('capture ACK failed for '+str(len(bad))+' file(s); sidecar kept')
            for n in names:
                if n not in ok or not acked(queue_dir(project)/n):raise Refusal('legacy capture not ACKed; sidecar kept')
            if after_ack:after_ack(root)
            # recheck: path identity, then full inventory incl. queue hashes
            now=os.lstat(root)
            if (now.st_dev,now.st_ino)!=(ident.st_dev,ident.st_ino):raise Refusal('sidecar path swapped during ACK; no delete')
            if inventory_fd(rfd)!=inv:raise Refusal('sidecar changed during ACK; no delete')
            try:rm_root(pfd,root.name,(ident.st_dev,ident.st_ino),inv)
            except Refusal as e:return {'state':'PARTIAL_STOPPED','reason':str(e),'captures':len(names),'acked_in_project_queue':True}
            return {'state':'deleted exact sidecar','captures':len(names),'entries':len(inv)}
        finally:os.close(rfd)
    finally:os.close(pfd)

# ---------- gor-only acquisition ----------
def tip_of(repo,branch):
    rows=git(repo,'ls-remote','--heads','origin','refs/heads/'+branch).splitlines()
    if len(rows)!=1:raise Refusal('source branch absent/ambiguous')
    return rows[0].split()[0].decode()
def record_row_relative(row):
    """(True,None) for a delivery-record row, or (False,reason) when it is not a path inside the tree.

    A row names a path inside the tree the record describes, so it is always relative. Path(src)/row
    silently drops the left side when the row is absolute, so an absolute row is checked OUTSIDE the
    acquired tree and the run reports "acquired tree is missing N delivered path(s)" - naming a row
    that was never a path in this tree. build.sh's check has the same shape in bash, where a row that
    starts with "/" is concatenated onto the root and can never exist there, so the same bad record
    also reads as a missing file. Refuse the row by name instead of resolving it.
    """
    if not row:return False,'empty row'
    path=Path(row)
    if path.is_absolute():return False,'absolute path'
    if '..' in path.parts:return False,'parent traversal'
    return True,None

def acquire(work,expected,origin,branch):
    import re
    if not re.fullmatch('[0-9a-f]{40}',expected):raise Refusal('missing pinned tip (set GOR_EXPECTED_TIP to install a named tree)')
    q=Path(work)/'source';q.mkdir();git(q,'init','-q');git(q,'remote','add','origin',origin)
    if tip_of(q,branch)!=expected:raise Refusal('tip moved before acquisition; no fetch')
    git(q,'fetch','--no-tags','--no-recurse-submodules','--depth','1','--filter=blob:none','origin','refs/heads/'+branch+':refs/remotes/origin/'+branch)
    if git(q,'rev-parse','refs/remotes/origin/'+branch).decode().strip()!=expected:raise Refusal('fetched wrong tip')
    git(q,'sparse-checkout','init','--no-cone');git(q,'sparse-checkout','set','--no-cone',*SPARSE_PATHS);git(q,'checkout','-qb',branch,'origin/'+branch)
    if tip_of(q,branch)!=expected:raise Refusal('tip moved during acquisition')
    # The acquired tree must carry every path the delivery record names, or the install refuses two steps later
    # with "delivery file missing" and the row that caused it looks like a bad row instead of a short fetch. The
    # owner's 2026-12-12 run hit exactly that: whisper-cpp-src joined the envelope, SPARSE_PATHS still listed only
    # the older roots, and the acquired tree never had the two files. Name the paths here, at the acquisition that
    # dropped them, and say where the list lives.
    src=q/'archive'/'gor'
    record=src/'architecture'/'delivery.tsv'
    if record.is_file():
        rows=[line.split('\t')[0] for line in record.read_text().splitlines()[1:] if line.strip()]
        bad=[(row,record_row_relative(row)[1]) for row in rows if not record_row_relative(row)[0]]
        if bad:
            raise Refusal('delivery record carries %d row(s) that are not tree-relative paths (%s); a row names a path inside the tree the record describes, so it cannot be resolved against this tree: first: %s'%(len(bad),', '.join(sorted({reason for _,reason in bad})),', '.join('%s [%s]'%(row,reason) for row,reason in bad[:5])))
        absent=[row for row in rows if not (src/row).is_file()]
        if absent:
            raise Refusal('acquired tree is missing %d delivered path(s), so the delivery record describes a tree this fetch does not carry (SPARSE_PATHS in %s is the list that decides what is fetched); first: %s'%(len(absent),Path(__file__).name,', '.join(absent[:5])))
    return q

# Delivered paths only (build.sh TRACKED + architecture/delivery.tsv roots). Excludes work/ deliveries/ zips/ harness/ evidence/ studies/ candidates/ etc (not installed; ~300 MB of blobs).
SPARSE_PATHS=['/archive/gor/'+x for x in ('Sources/','Packages/','Tests/','Resources/','tools/','scripts/','architecture/','docs/','plan/','models/','selftest-fixtures/','whisper-cpp-src/','Package.swift','build.sh','gor-capture-channel.py','gor-selftest.sh','ffmpeg-provider.lock','gorav-197d-pin.json','CHANGELOG.md','.swift-format',
 # The record's root documents. Measured 2026-12-18: the delivery record holds 2900 paths and exactly four
 # of them were not fetched - NOTICE-models.md, README.md, RULES.md, STATE.md - so the owner's install refused
 # with 'acquired tree is missing 4 delivered paths'. The list is compared against the record, not guessed.
 'NOTICE-models.md','README.md','RULES.md','STATE.md')]
STATE_NAME='.gor-update-state.json'
def _own_lock(project,owner_pid):
    lock=Path(project)/'.gor-build.lock'
    if not lock.is_dir() or (lock/'pid').read_text().strip()!=str(owner_pid):raise Refusal('the update process must own the project build lock')

def _recover_stale_state(project):
    """A failed earlier prepare (died before the EXIT trap existed) leaves STATE_NAME behind and every later --update refused. The caller holds
    the project build lock, so no live update or continuation can own this state. Remove only the provably-own temp it names (identity+marker
    checked), then the state file. An unreadable state is NOT guessed at: it still refuses."""
    sp=Path(project)/STATE_NAME
    try:
        st=json.loads(sp.read_text());tmp=OwnTemp.restore(st['temp'],st['temp_token'],st['temp_dev'],st['temp_ino'])
    except Exception:raise Refusal('previous update state present and unreadable; run finish/abort first')
    res={'tip':st.get('tip'),'own_temp':tmp.cleanup()}
    sp.unlink();return res

def prepare(project,expected_tip,owner_pid,*,origin=ORIGIN,branch=BRANCH,estimate_bytes=0,temp_parent=None,env_free=None,capture_helper=None):
    """Phase 1 (own process, before install): checks, own temp, pinned gor-only acquisition, queue drain. Persists a state file the
    FINISH phase (a later process, after the installed build.sh re-exec) needs. Prints nothing itself; returns the report.
    The caller exports report['source_dir']'s parent as GOR_SOURCE_QUARANTINE so every gor_sidecar() call site reads the acquired tree."""
    project=Path(project).resolve();report={'budget_kind':'ESTIMATE_NOT_HARD_CAP','estimate_scope':'exact-known gor source payload component only; NOT fetch+build+backup+rollback total; not a limit promise','steps':[]};tmp=OwnTemp(temp_parent)
    try:
        if not (project/'Package.swift').is_file() or not (project/'Sources/gor').is_dir():raise Refusal('invalid project (the sidecar is not required, the project is)')
        _own_lock(project,owner_pid)
        if (project/STATE_NAME).exists():report['recovered_stale_state']=_recover_stale_state(project)   # we hold the build lock: no live update owns it
        free=(env_free if env_free is not None else shutil.disk_usage(project).free);report.update(estimate_bytes=estimate_bytes,free_before=free,peak='NOT_MEASURED continuous; sampled after acquisition only')
        if estimate_bytes and free<estimate_bytes:raise Refusal('ESTIMATE refuses before fetch: free='+str(free)+' estimate='+str(estimate_bytes))
        _t=time.monotonic();report['bytes_before']=byte_snapshot(project);report['snapshot_seconds']=round(time.monotonic()-_t,1);queue_dir(project);work=tmp.create()
        cap=Path(work)/'capture';cap.mkdir();git(cap,'init','-q');git(cap,'remote','add','origin',origin)
        # Owner card 2026-12-15 (his 23:53 complaint): the update pins to the tip it is about to fetch, itself.
        # GOR_EXPECTED_TIP stays as an override for a named tree; an empty value is no longer the refusal
        # 'missing pinned tip' that stopped the run when the tree could not read its own origin. The probe reuses
        # the capture repo, which already carries origin, so no second remote is touched, and the acquisition
        # below still refuses any tree that is not exactly the tip named here.
        if not re.fullmatch('[0-9a-f]{40}',expected_tip or ''):
            expected_tip=tip_of(cap,branch)
            print('update: pinned '+expected_tip[:12]+' from '+branch,file=sys.stderr)
        _t=time.monotonic();src=acquire(work,expected_tip,origin,branch);report['acquire_seconds']=round(time.monotonic()-_t,1)   # acting-architect 2026-12-06 23:14: the owner's 405 s update has ~250 s before build.sh starts and nothing measured it
        report['fetched_git_object_bytes']=measured_bytes(src/'.git/objects');report['network_transfer_bytes']='NOT_MEASURED';report['fetched_source_bytes']=measured_bytes(src/'archive/gor')
        hsha=_tip_helper_sha(src/'archive/gor');hpath=Path(capture_helper) if capture_helper else src/'archive/gor'/HELPER_NAME
        chan=_load_channel(hpath,hsha).Channel(cap);report['sampled_allocated_bytes']=allocated(work);report['steps'].append('acquired gor-only tip')
        manifest=source_manifest(src/'archive/gor');token=_sha((expected_tip+manifest).encode())
        ok,bad=drain(project,_quiet(chan),Path(work)/'snap');report['capture_drain']={'acked':len(ok),'failed':len(bad)};report['steps'].append('drained project queue')
        report.update(source_root=str(src),source_dir=str(src/'archive/gor'),tip=expected_tip,manifest=manifest,token=token,temp=str(work))
        st=os.lstat(work);state={'tip':expected_tip,'manifest':manifest,'token':token,'temp':str(work),'temp_token':tmp.token,'temp_dev':st.st_dev,'temp_ino':st.st_ino,'origin':origin,'branch':branch,'drain_failed':len(bad),'helper_sha':hsha,'bytes_before':report['bytes_before'],'free_before':free,'fetched_git_object_bytes':report['fetched_git_object_bytes'],'fetched_source_bytes':report['fetched_source_bytes'],'network_transfer_bytes':'NOT_MEASURED','acquire_seconds':report.get('acquire_seconds'),'snapshot_seconds':report.get('snapshot_seconds')}
        t=project/(STATE_NAME+'.tmp');t.write_text(json.dumps(state));os.replace(t,project/STATE_NAME)
        return report
    except Refusal as e:
        e.report=report;report['own_temp']=tmp.cleanup();raise
    except BaseException:
        report['own_temp']=tmp.cleanup();raise

def finish(project,home,owner_pid,continuation_token,*,install_ok,retire_hook=None,result_queued=False,skip_reason=''):
    """Phase 2 (after the installed build.sh finished build+selftest+result): only if install_ok and the successor echoed the bound token,
    retire the sidecar; ALWAYS remove the own temp (verified) and the state file. Install failure/unbound token keeps sidecar and queue.
    `skip_reason` lets the caller say WHY a kept sidecar was kept: a run that installed and then went red in a later stage is not the same
    state as a run that never installed, and reading them the same put "install did not succeed" next to a published install receipt
    (owner run 2026-12-19 01:50: the install receipt for 1bcd2ef2556f was published at 01:49:55 and the run ended rc=2 at 01:50:01)."""
    project=Path(project).resolve();home=Path(home).resolve();sp=project/STATE_NAME;report={'steps':[]};chan=None
    if not sp.is_file():raise Refusal('no update state (prepare did not run or already finished)')
    st=json.loads(sp.read_text());report.update({k:st.get(k,'NOT_RECORDED') for k in ('tip','bytes_before','free_before','fetched_git_object_bytes','fetched_source_bytes','network_transfer_bytes','acquire_seconds','snapshot_seconds')});tmp=OwnTemp.restore(st['temp'],st['temp_token'],st['temp_dev'],st['temp_ino'])
    try:
        _own_lock(project,owner_pid)
        hp=project/HELPER_NAME
        if not install_ok:report['retirement']={'state':'SKIPPED','reason':(skip_reason.strip() or 'install did not succeed')}
        elif continuation_token!=st['token']:raise Refusal('continuation proof missing/unbound; sidecar and queue kept')
        elif not result_queued:report['retirement']={'state':'SKIPPED','reason':'new update result capture was not durably queued; nothing deleted'}
        else:
            cap=Path(st['temp'])/'capture';chan=_load_channel(hp,st['helper_sha']).Channel(cap)  # installed helper must equal the tip-pinned bytes
            ok,bad=drain(project,_quiet(chan),Path(st['temp'])/'snap-final')   # current queue incl. the NEW result capture, ACK-verified
            pend=[f.name for f in queue_dir(project).glob('*.txt') if not acked(f)]
            report['queue']={'acked_now':len(ok),'pending':pend}
            # An un-ACKed capture is a delivery debt of the capture queue, not a property of the
            # installed source. Gating retirement on it meant one pending capture kept every
            # retired source on disk for ever (owner run 2026-12-10: acked 305, failed 2, pending 1,
            # CGorExport stayed). Retirement now proceeds on its own preflight (delivered bytes,
            # mode and replacements verified) and the pending count is reported, so the queue keeps
            # its retry on the next run and nothing waits on the owner to delete files by hand.
            lf=open(project/'.gor-sidecar-retirement.lock','a+b')
            try:fcntl.flock(lf,fcntl.LOCK_EX|fcntl.LOCK_NB)
            except OSError:raise Refusal('another update/retirement holds the writer lock')
            report['retirement']=retire_sidecar(home,project,_quiet(chan),True,after_ack=retire_hook,snapdir=Path(st['temp'])/'snap')
            if report['retirement'].get('state')=='absent':report['retirement']['note']='no sidecar present; nothing retired'
            if pend:report['retirement']['capture_queue_pending']=len(pend)
        report['bytes_after']=byte_snapshot(project)
        report['bytes_delta']={k:report['bytes_after'][k]-st['bytes_before'][k] for k in ('build','backup')} if isinstance(st.get('bytes_before'),dict) else 'NOT_RECORDED'
        return report
    except Refusal as e:
        # Record the real refusal reason before re-raising: finish_telemetry's setdefault otherwise
        # overwrites the missing retirement key with the generic 'finish refused before retirement',
        # which hides which guard (lock, token, helper pin, retirement flock) actually refused.
        report['retirement']={'state':'REFUSED','reason':str(e)};e.report=report;raise
    finally:
        report['own_temp']=tmp.cleanup()
        try:sp.unlink()
        except FileNotFoundError:pass
        report['free_after']=shutil.disk_usage(project).free
        if install_ok and result_queued:
            try:report['telemetry_capture']=finish_telemetry(project,report,{'origin':st['origin'],'helper_sha':st['helper_sha']} if chan is not None else None)
            except Exception as e:report['telemetry_capture']={'status':'FAILED_RECEIPT_OR_QUEUE_PRESERVED','error_type':type(e).__name__}

def run_update(project,home,expected_tip,install,continuation,*,retire_hook=None,result_commit=None,**kw):
    """Single-process composition (used by the fixtures): prepare -> install(src,tip,manifest) -> continuation(token) -> finish."""
    pid=os.getpid();rep=prepare(project,expected_tip,pid,**kw)
    ok=False;tok=None
    try:
        rc=install(Path(rep['source_dir']),expected_tip,rep['manifest'])
        ok=bool(isinstance(rc,dict) and rc.get('installed') is True and rc.get('tip')==expected_tip and rc.get('manifest')==rep['manifest'])
        if not ok:raise Refusal('install receipt does not bind to this tip+manifest')
        tok=continuation(rep['token'])
    except BaseException:
        try:finish(project,home,pid,None,install_ok=False)
        except Refusal:pass
        raise
    rq=bool(result_commit(Path(project)) is True) if result_commit else False   # explicit durable-enqueue proof from the result step
    fr=finish(project,home,pid,tok,install_ok=True,retire_hook=retire_hook,result_queued=rq)
    rep.update(fr);rep['steps']+=['installed','continuation bound'];return rep

def main(argv):
    import argparse
    a=argparse.ArgumentParser();sub=a.add_subparsers(dest='cmd',required=True)
    p=sub.add_parser('prepare');p.add_argument('--project',required=True);p.add_argument('--expected-tip',required=True);p.add_argument('--owner-pid',type=int,required=True);p.add_argument('--estimate-bytes',type=int,default=0);p.add_argument('--capture-helper',default='')
    e=sub.add_parser('enqueue');e.add_argument('--project',required=True);e.add_argument('--stamp',required=True)   # body on stdin; fsync file+dir
    d=sub.add_parser('drain');d.add_argument('--project',required=True)   # send+ACK-verify the queue now (state file supplies temp capture repo + helper pin)
    f=sub.add_parser('finish');f.add_argument('--project',required=True);f.add_argument('--home',default=str(Path.home()));f.add_argument('--owner-pid',type=int,required=True);f.add_argument('--token',default='');f.add_argument('--install-ok',choices=['0','1'],required=True);f.add_argument('--result-queued',choices=['0','1'],default='0');f.add_argument('--skip-reason',default='')
    n=a.parse_args(argv)
    try:
        if n.cmd=='enqueue':
            print(enqueue(Path(n.project).resolve(),n.stamp,sys.stdin.buffer.read()));return 0
        if n.cmd=='drain':
            project=Path(n.project).resolve();st=json.loads((project/STATE_NAME).read_text());chan=_load_channel(project/HELPER_NAME,st['helper_sha']).Channel(Path(st['temp'])/'capture')
            ok,bad=drain(project,_quiet(chan),Path(st['temp'])/'snap-result');print(json.dumps({'acked':len(ok),'failed':len(bad)}));return 0 if not bad else 3
        if n.cmd=='prepare':
            r=prepare(n.project,n.expected_tip,n.owner_pid,estimate_bytes=n.estimate_bytes,capture_helper=n.capture_helper or None);print('update: cleared a stale update state from an earlier failed prepare ('+json.dumps(r['recovered_stale_state'])+')',file=sys.stderr) if r.get('recovered_stale_state') else None;print(json.dumps({k:r[k] for k in ('temp','source_root','source_dir','tip','manifest','token','capture_drain','sampled_allocated_bytes','free_before')}))
        else:
            r=finish(n.project,n.home,n.owner_pid,n.token or None,install_ok=n.install_ok=='1',result_queued=n.result_queued=='1',skip_reason=n.skip_reason);print(json.dumps(r))
    except Refusal as e:print('REFUSED: '+str(e),file=sys.stderr);return 1
    return 0
if __name__=='__main__':sys.exit(main(sys.argv[1:]))
