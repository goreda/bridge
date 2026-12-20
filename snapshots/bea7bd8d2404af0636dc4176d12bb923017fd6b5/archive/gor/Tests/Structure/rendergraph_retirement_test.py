"""RenderGraph stale-input retirement through the shipped update preflight (retire_update_sources).
Fixture repo/project only: not an owner install and not native execution.
Stale bytes come from the preserved historical copy (new head) or, in an older tree, from the old core path; both must hash to 51b52a13."""
from pathlib import Path
import hashlib, importlib.util, os, shutil, subprocess, tempfile
R = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('rg_prov', R / 'tools/gor_provenance.py'); p = importlib.util.module_from_spec(spec); spec.loader.exec_module(p)
STALE = 'Packages/gorav/Sources/GorAVMetalPresenter/core/RenderGraph.swift'
CANON = 'Packages/gorav/Sources/GorAVPlaybackCore/RenderGraph.swift'
HIST = 'Tests/Structure/rendergraph-historical/RenderGraph.swift.51b52a13.txt'
H = 'sha256'
sha = lambda b: hashlib.sha256(b).hexdigest()
src = R / HIST if (R / HIST).is_file() else R / STALE
stale = src.read_bytes(); canon = (R / CANON).read_bytes()
assert sha(stale) == '51b52a13f7cabd8120daa4ea7e81f031851674172b33ffe7cbafe1800cd4501d' and len(stale) == 10111, 'stale bytes are not the owner be763 copy'   # historical byte identity pinned here, not in the preflight
ent = p.UPDATE_RETIREMENTS[STALE]
assert ent[0] == sha(stale) and set(ent[1]) == {CANON, HIST}, ent
env = dict(os.environ, GIT_AUTHOR_NAME='t', GIT_AUTHOR_EMAIL='t@localhost', GIT_COMMITTER_NAME='t', GIT_COMMITTER_EMAIL='t@localhost')
def run(*a): return subprocess.check_output(a, env=env, stderr=subprocess.STDOUT)
def tree(root): return {str(q.relative_to(root)): q.read_bytes() for q in root.rglob('*') if q.is_file() and '.gor-backups' not in q.parts}

def scenario(variant):
    td = Path(tempfile.mkdtemp()); repo = td / 'repo'; r = repo / 'archive/gor'; r.mkdir(parents=True)
    delivered = {'Package.swift': b'// fixture\n', 'build.sh': b'echo fixture\n', CANON: canon, HIST: stale, 'Packages/gorav/Package.swift': b'// fixture\n',
                 'Sources/gor/App/main.swift': b'// fixture\n'}
    for rel, body in delivered.items():
        q = r / rel; q.parent.mkdir(parents=True, exist_ok=True); q.write_bytes(body)
    run('git', 'init', '-q', '-b', 'main', str(repo)); run('git', '-C', str(repo), 'add', '.'); run('git', '-C', str(repo), 'commit', '-qm', 'f')
    commit = run('git', '-C', str(repo), 'rev-parse', 'HEAD').decode().strip()
    project = td / 'project'; shutil.copytree(r, project)
    q = project / STALE; q.parent.mkdir(parents=True, exist_ok=True); q.write_bytes(stale)           # the owner's installed extra
    if variant == 'modified-graph': q.write_bytes(stale + b'\n// edited\n')
    if variant == 'unknown-extra': (project / 'Packages/gorav/Sources/GorAVMetalPresenter/core/Other.swift').write_bytes(b'x')
    if variant == 'historical-edited': (project / HIST).write_bytes(stale + b'x')    # installed copy differs from the committed delivered tree
    if variant == 'canon-edited': (project / CANON).write_bytes(canon + b'\n// local\n')
    if variant == 'historical-missing': (project / HIST).unlink(); (r / HIST).unlink(); run('git', '-C', str(repo), 'add', '-A'); run('git', '-C', str(repo), 'commit', '-qm', 'g'); commit = run('git', '-C', str(repo), 'rev-parse', 'HEAD').decode().strip()
    if variant != 'no-journal':
        bk = project / '.gor-backups'
        if variant == 'older-failed-overlay':
            o = bk / '261124-120000-pre-update'; o.mkdir(parents=True); (o / 'changes.txt').write_text('added\tSources/gor/App/main.swift\nchanged\tPackage.swift\n'); (o / 'Package.swift').write_bytes(b'// older\n')
        b = bk / '261125-000000-pre-update'; b.mkdir(parents=True)
        # latest valid pre-update journal: the canonical PlaybackCore graph pre-existed on be763, so it is "changed", never "added"
        (b / 'changes.txt').write_text('changed\t' + CANON + '\nchanged\tPackage.swift\n'); (b / CANON).parent.mkdir(parents=True); (b / CANON).write_bytes(canon + b'// be763\n'); (b / 'Package.swift').write_bytes(b'// old\n')
    return td, repo, project, commit

def refuses(variant, why):
    td, repo, project, commit = scenario(variant); before = tree(project); jb = sorted((project / '.gor-backups').glob('*')) if (project / '.gor-backups').exists() else []
    try: p.retire_update_sources(repo, commit, project)
    except p.Refusal as e: msg = str(e)
    else: raise AssertionError(variant + ': expected a refusal')
    assert why in msg, (variant, msg)
    assert tree(project) == before, variant + ': a refusal must not mutate the install'
    assert (project / STALE).read_bytes() != b'' and (project / STALE).exists(), variant + ': extra must be preserved in place'
    assert sorted((project / '.gor-backups').glob('*')) == jb, variant + ': no new backup on refusal'
    print('PASS', variant, 'refuses before any mutation:', msg); shutil.rmtree(td)

# 1. green (latest journal, canonical replacement 'changed')
td, repo, project, commit = scenario('green'); before = tree(project)
p.retire_update_sources(repo, commit, project)
assert not (project / STALE).exists(), 'stale extra still installed'
park = next((project / '.gor-backups').glob('*-pre-update-retire'))
assert 'added\t' + CANON not in (park / 'changes.txt').read_text()
assert (park / 'quarantined-inputs' / STALE).read_bytes() == stale, 'quarantine copy differs'
assert (park / STALE).read_bytes() == stale, 'rollback backup copy differs'
journal = (park / 'changes.txt').read_text().splitlines(); assert 'deleted\t' + STALE in journal, journal
for rel in (CANON, HIST): assert (project / rel).read_bytes() == tree(project)[rel] and rel not in journal   # delivered replacements untouched
assert {k: v for k, v in tree(project).items() if k != STALE} == {k: v for k, v in before.items() if k != STALE}
# only the single stale file was retired: nothing else in the journal was deleted
assert [l for l in journal if l.startswith('deleted\t')] == ['deleted\t' + STALE]
# 2. second run is idempotent: nothing left to retire, no new backup, bytes unchanged
snap = tree(project); nbk = sorted(x.name for x in (project / '.gor-backups').iterdir())
p.retire_update_sources(repo, commit, project)
assert tree(project) == snap and sorted(x.name for x in (project / '.gor-backups').iterdir()) == nbk
print('PASS green: stale RenderGraph retired, quarantined byte-exact, journalled as deleted, second run idempotent')
# 3. rollback readback: replaying the journal restores the exact installed bytes
for line in journal:
    kind, rel = line.split('\t'); q = project / rel
    if kind == 'deleted': q.parent.mkdir(parents=True, exist_ok=True); shutil.copy2(park / rel, q)
assert (project / STALE).read_bytes() == stale and tree(project) == before
print('PASS rollback readback: journal replay restores the exact pre-retirement tree'); shutil.rmtree(td)
# 3b. older failed-overlay journal in addition to the latest one
td, repo, project, commit = scenario('older-failed-overlay'); before = tree(project)
p.retire_update_sources(repo, commit, project)
assert not (project / STALE).exists(); park = next((project / '.gor-backups').glob('*-pre-update-retire'))
assert (park / 'quarantined-inputs' / STALE).read_bytes() == stale and 'deleted\t' + STALE in (park / 'changes.txt').read_text().splitlines()
print('PASS older failed-overlay journal plus latest journal: retired, quarantined byte-exact'); shutil.rmtree(td)
# 4. negative controls
refuses('modified-graph', 'edited source or missing replacement')
refuses('unknown-extra', 'unknown extra build input')
refuses('historical-edited', 'delivered bytes/mode differ')
refuses('canon-edited', 'delivered bytes/mode differ')
refuses('historical-missing', 'edited source or missing replacement')
refuses('no-journal', 'existing pre-update rollback journal')
print('RENDERGRAPH_RETIREMENT PASS; fixture repo/project only, not an owner install or native execution')
