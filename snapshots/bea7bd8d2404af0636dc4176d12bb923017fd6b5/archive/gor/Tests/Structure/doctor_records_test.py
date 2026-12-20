"""doctor must tell a partial checkout from a broken tree.

Measured 2026-12-19: doctor reported "records missing: ffmpeg-provider.lock, ..." on a seat whose
copy simply did not carry those files, and only a human could tell that from a real tree defect.
A doctor that cries wolf on a partial copy is a doctor nobody trusts, so the two cases get two
words and two exit codes:

    record in HEAD, absent on disk  -> incomplete checkout, exit 4
    record absent from HEAD as well -> missing from the tree, exit 2

This test builds a real git repository, so the classification is measured rather than argued:
the same doctor file is run three times against three states of the same tree.
"""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]          # the gor tree
DOCTOR = ROOT / 'tools/doctor.py'

# The smallest tree that reaches the record check: the doctor, the toolchain record and the
# manifest, plus the four records it looks for.
CARRIED = {
    'archive/gor/tools/doctor.py': None,            # filled from the real file
    'archive/gor/tools/toolchain.tsv': None,      # the real record: a stub would trip the drift check
    'archive/gor/tools/machine-manifest.tsv': None,
    'archive/gor/Packages/gorav/source-lock.json': '{}',
    'archive/gor/gorav-197d-pin.json': '{}',
    'archive/gor/ffmpeg-provider.lock': 'x',
    'archive/gor/Packages/gorav-provider/ffmpeg-provider-source-lock-7.1.json': '{}',
}


# Each mutation must make one case fail, and --self-test proves it here rather than leaving
# "mutation-tested" as data nobody ran (the defect tools/guard_check.py exists to catch).
MUTATIONS = [
    {'file': 'tools/doctor.py', 'case': 'partial copy',
     'find': '        if incomplete:\n            return 4\n        if tree_defect:\n            return 2',
     'replace': '        if incomplete:\n            return 2\n        if tree_defect:\n            return 2',
     'why': 'a partial copy returns the tree-defect code 2 instead of 4'},
    {'file': 'tools/doctor.py', 'case': 'tree defect',
     'find': '        if tree_defect:\n            return 2',
     'replace': '        if tree_defect:\n            return 4',
     'why': 'a tree defect returns the incomplete-checkout code 4 instead of 2'},
    # A wording mutation on one site stays green, measured: the phrase "not in this copy" is printed
    # by the per-record state line and again by the summary line, so editing one leaves the other to
    # satisfy the assertion. That is the "two sites, one edited" defect, so this mutation attacks the
    # classification itself instead.
    {'file': 'tools/doctor.py', 'case': 'partial copy',
     'find': 'incomplete = bool(records_not_in_copy) and not (records_from_tree or drift)',
     'replace': 'incomplete = False',
     'why': 'a partial copy is never classified as incomplete'},
]

ACTIVE_MUTATION = None


def mutated_doctor():
    """The doctor source the fixture writes, with ACTIVE_MUTATION applied when one is set."""
    text = (ROOT / 'tools/doctor.py').read_text()
    if ACTIVE_MUTATION:
        if ACTIVE_MUTATION['find'] not in text:
            raise SystemExit('mutation does not apply (find text absent): %s' % ACTIVE_MUTATION['why'])
        text = text.replace(ACTIVE_MUTATION['find'], ACTIVE_MUTATION['replace'], 1)
    return text


def git(repo, *args):
    return subprocess.run(['git', '-C', str(repo)] + list(args), capture_output=True, text=True)


def write_ready_provider(repo):
    """A provider state the doctor calls ready, so the record cases are the only variable: without
    it every case would also fail on 'provider absent' and the exit codes could not be told apart."""
    import hashlib
    src = repo / 'archive/gor/.build/gorav-provider/key/src'
    recorded = {}
    for lib in ('libavformat', 'libavcodec', 'libswscale', 'libswresample', 'libavutil'):
        (src / lib).mkdir(parents=True, exist_ok=True)
        body = ('archive-%s' % lib).encode()
        (src / lib / (lib + '.a')).write_bytes(body)
        recorded[lib] = hashlib.sha256(body).hexdigest()
    (src / 'libavformat/avformat.h').write_text('/* h */')
    (src / 'libavutil/avutil.h').write_text('/* h */')
    (src.parent / 'ready.json').write_text(__import__('json').dumps(recorded))


def build_repo(tmp):
    repo = Path(tmp)
    for rel, body in CARRIED.items():
        p = repo / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        if body is None:                          # the doctor and the two records, as shipped
            if rel.endswith('tools/doctor.py'):
                p.write_text(mutated_doctor())
            else:
                p.write_text((ROOT / rel.replace('archive/gor/', '')).read_text())
        else:
            p.write_text(body)
    git(repo, 'init', '-q', '.')
    git(repo, 'config', 'user.email', 'doctor@test')
    git(repo, 'config', 'user.name', 'doctor test')
    git(repo, 'add', '-A')
    write_ready_provider(repo)
    git(repo, 'commit', '-qm', 'records')
    return repo


def run_doctor(repo):
    out = subprocess.run([sys.executable, str(repo / 'archive/gor/tools/doctor.py')],
                         capture_output=True, text=True)
    return out.returncode, (out.stdout or '') + (out.stderr or '')


def case_partial_copy():
    with tempfile.TemporaryDirectory() as tmp:
        repo = build_repo(tmp)
        victim = repo / 'archive/gor/ffmpeg-provider.lock'
        victim.unlink()                            # in HEAD, gone from disk
        code, text = run_doctor(repo)
        bad = []
        if code != 4:
            bad.append('a record in HEAD but absent on disk gave exit %d, wanted 4 (incomplete checkout)' % code)
        if 'not in this copy' not in text.lower():
            bad.append('the line does not say the record is missing from THIS COPY only')
        if 'missing from the tree' in text.lower():
            bad.append('a partial copy is reported as a tree defect')
        return bad


def case_tree_defect():
    with tempfile.TemporaryDirectory() as tmp:
        repo = build_repo(tmp)
        victim = repo / 'archive/gor/ffmpeg-provider.lock'
        victim.unlink()
        git(repo, 'rm', '-q', '--cached', 'archive/gor/ffmpeg-provider.lock')
        git(repo, 'commit', '-qm', 'drop the lock')   # absent from HEAD as well
        code, text = run_doctor(repo)
        bad = []
        if code != 2:
            bad.append('a record absent from HEAD gave exit %d, wanted 2 (tree defect)' % code)
        if 'missing from the tree' not in text.lower():
            bad.append('the line does not say the record is missing from the tree')
        return bad


def case_complete_copy():
    with tempfile.TemporaryDirectory() as tmp:
        repo = build_repo(tmp)
        code, text = run_doctor(repo)
        bad = []
        if 'missing from the tree' in text.lower() or 'not in this copy' in text.lower():
            bad.append('a complete checkout still reports a record problem: %s' % text.strip()[:200])
        if code == 4:
            bad.append('a complete checkout returned the incomplete-checkout code')
        return bad


CASES = [('partial copy', case_partial_copy),
         ('tree defect', case_tree_defect),
         ('complete copy', case_complete_copy)]


def self_test():
    """Every case green unmutated, every mutation red on the case it targets."""
    global ACTIVE_MUTATION
    problems = []
    for label, fn in CASES:
        bad = fn()
        if bad:
            problems.append('unmutated %s already fails: %s' % (label, bad[0]))
    caught = 0
    for m in MUTATIONS:
        ACTIVE_MUTATION = m
        try:
            fn = next(f for label, f in CASES if label == m['case'])
            bad = fn()
        finally:
            ACTIVE_MUTATION = None
        if not bad:
            problems.append('stayed green on: %s' % m['why'])
        else:
            caught += 1
    for problem in problems:
        print('SELFTEST_FAIL %s' % problem)
    if problems:
        return 1
    print('SELFTEST_OK cases=%d mutations=%d caught=%d' % (len(CASES), len(MUTATIONS), caught))
    return 0


def main(argv):
    if '--self-test' in argv:
        if not DOCTOR.is_file():
            print('NOT_RUN: %s is not in this tree' % DOCTOR)
            return 2
        if shutil.which('git') is None:
            print('NOT_RUN: git is not available, so HEAD cannot be asked')
            return 2
        return self_test()
    if not DOCTOR.is_file():
        print('NOT_RUN: %s is not in this tree' % DOCTOR)
        return 2
    if shutil.which('git') is None:
        print('NOT_RUN: git is not available, so HEAD cannot be asked')
        return 2
    ok = True
    for label, fn in CASES:
        try:
            problems = fn()
        except Exception as ex:
            problems = ['case raised %s: %s' % (type(ex).__name__, ex)]
        for problem in problems:
            print('FAIL %s: %s' % (label, problem))
        ok = ok and not problems
    print('doctor-records %s (%d cases)' % ('PASS' if ok else 'FAIL', len(CASES)))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
