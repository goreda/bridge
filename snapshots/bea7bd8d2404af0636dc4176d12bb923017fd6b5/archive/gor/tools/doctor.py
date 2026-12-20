"""doctor - what this machine has, in one command and one line.

Three runners fell over on 2026-12-19 and nobody could read, from one place, what a machine
needs. This answers that: it probes every tool the workflows actually call, checks the vendored
package's records, and verifies the private FFmpeg provider the same way the workflow's own
"Verify the restored provider" step does (ready.json plus the five archives, by sha256).

    python3 archive/gor/tools/doctor.py            one line, the verdict
    python3 archive/gor/tools/doctor.py --verbose  the table behind it
    python3 archive/gor/tools/doctor.py --tsv      tool<TAB>version<TAB>path, for toolchain.tsv

Exit: 0 everything required is present, 2 something is missing (a stated gap, not a tree
failure), 3 the doctor itself could not measure (never a silent pass).

Nothing here builds anything. It reads what is on disk and asks each tool its version.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]      # archive/gor
REPO = ROOT.parents[1]                          # repository root

# (name, probe argv, needed by). Probes are the tool's own version switch; a tool that answers
# with a version is present. `required` means the workflows cannot run without it.
TOOLS = [
    ('python3',    ['--version'],                      'every workflow step, every structure test', True),
    ('git',        ['--version'],                      'checkout, delivery records, provenance', True),
    ('swift',      ['--version'],                      'gor-full-tests (suite), mac-compile (harnesses)', True),
    ('swiftc',     ['--version'],                      'mac-compile chrome-geometry and harness steps', True),
    ('clang',      ['--version'],                      'provider build (build-with-gorav-provider.py)', True),
    ('xcrun',      ['--show-sdk-version'],             'mac-compile SDK steps, provider cache key', False),
    ('xcodebuild', ['-version'],                       'mac-compile (one step)', False),
    ('perl',       ['-v'],                             'the timeout wrapper around long steps', True),
    ('jq',         ['--version'],                      'workflow JSON handling', False),
    ('curl',       ['--version'],                      'provider restore fallback', False),
    ('shasum',     ['--version'],                      'provider verification, delivery digests', False),
    ('make',       ['--version'],                      'gor-full-tests', False),
    ('node',       ['--version'],                      'one workflow step', False),
    ('unzip',       ['-v'],                            'provider extraction', False),
    ('tar',        ['--version'],                      'provider extraction', False),
]

PROVIDER_LIBS = ('libavformat', 'libavcodec', 'libswscale', 'libswresample', 'libavutil')
RECORDS = (
    ('Packages/gorav/source-lock.json', 'the vendored gorav package record'),
    ('gorav-197d-pin.json', 'the declared adaptations and added files'),
    ('ffmpeg-provider.lock', 'the FFmpeg provider pin'),
    ('Packages/gorav-provider/ffmpeg-provider-source-lock-7.1.json', 'the provider source lock'),
)


def version_of(argv):
    """The tool's own first version-looking line, or None when the probe says nothing."""
    try:
        out = subprocess.run(argv, capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.SubprocessError):
        return None
    text = (out.stdout or '') + (out.stderr or '')
    for line in text.splitlines():
        line = line.strip()
        if any(ch.isdigit() for ch in line) and line:
            return line[:80]
    return text.strip().splitlines()[0][:80] if text.strip() else None


def probe(name, args):
    path = shutil.which(name)
    if path is None:
        return None, None
    return path, version_of([path] + args)


def provider_state():
    """The workflow's own rule, in one place: ready.json plus five archives, by sha256."""
    root = ROOT / '.build/gorav-provider'
    if not root.is_dir():
        return 'absent', 'nothing at %s' % root.relative_to(REPO)
    keydirs = sorted(p for p in root.iterdir() if p.is_dir())
    if not keydirs:
        return 'absent', 'no key directory under %s' % root.relative_to(REPO)
    keydir = keydirs[0]
    ready = keydir / 'ready.json'
    if not ready.is_file():
        return 'broken', 'no ready.json in %s' % keydir.relative_to(REPO)
    try:
        recorded = json.loads(ready.read_text())
    except (OSError, ValueError) as ex:
        return 'broken', 'ready.json unreadable (%s)' % type(ex).__name__
    srcs = sorted(p for p in keydir.iterdir() if p.is_dir())
    if not srcs:
        return 'broken', 'no extracted source under %s' % keydir.relative_to(REPO)
    src = srcs[0]
    for header in ('libavformat/avformat.h', 'libavutil/avutil.h'):
        if not (src / header).is_file():
            return 'broken', 'header missing: %s' % header
    import hashlib
    for lib in PROVIDER_LIBS:
        want = recorded.get(lib)
        archive = src / lib / (lib + '.a')
        if not want:
            return 'broken', '%s not recorded in ready.json' % lib
        if not archive.is_file():
            return 'broken', '%s/%s.a missing' % (lib, lib)
        got = hashlib.sha256(archive.read_bytes()).hexdigest()
        if got != want:
            return 'broken', '%s archive does not match ready.json' % lib
    return 'ready', 'verified at %s' % src.relative_to(REPO)


def in_head(path):
    """Does HEAD carry this path? A partial checkout is not a tree defect, and only git can say
    which one this is. Returns True / False / None (None = git could not answer)."""
    if shutil.which('git') is None:
        return None
    try:
        rel = path.relative_to(REPO).as_posix()
    except ValueError:
        return None
    try:
        out = subprocess.run(['git', '-C', str(REPO), 'cat-file', '-e', 'HEAD:' + rel],
                             capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.SubprocessError):
        return None
    if out.returncode == 0:
        return True
    # 128 with "Not a git repository" / "fatal: path ... does not exist" are different answers;
    # only the second is a tree statement, so ask the tree's own record of HEAD instead.
    try:
        ls = subprocess.run(['git', '-C', str(REPO), 'ls-tree', '-r', '--name-only', 'HEAD'],
                            capture_output=True, text=True, timeout=30)
    except (OSError, subprocess.SubprocessError):
        return None
    if ls.returncode != 0:
        return None
    return rel in ls.stdout.splitlines()


def records_state():
    """(missing_from_tree, not_in_this_copy, unmeasurable) - three answers, never one."""
    from_tree, not_in_copy, unmeasurable = [], [], []
    for rel, _ in RECORDS:
        path = ROOT / rel
        if path.is_file():
            continue
        answer = in_head(path)
        if answer is True:
            not_in_copy.append(rel)
        elif answer is False:
            from_tree.append(rel)
        else:
            unmeasurable.append(rel)
    return from_tree, not_in_copy, unmeasurable


def load_manifest():
    """The machine manifest: what a fresh machine needs, how to obtain it, how it is verified."""
    path = ROOT / 'tools/machine-manifest.tsv'
    if not path.is_file():
        return None, ['tools/machine-manifest.tsv is missing']
    lines = path.read_text().splitlines()
    if not lines:
        return None, ['tools/machine-manifest.tsv is empty']
    header = lines[0].split('\t')
    rows = []
    problems = []
    for line in lines[1:]:
        if not line.strip():
            continue
        fields = line.split('\t')
        if len(fields) != len(header):
            problems.append('machine-manifest row has %d columns: %s' % (len(fields), fields[0]))
            continue
        rows.append(dict(zip(header, fields)))
    return rows, problems


def manifest_coverage(rows):
    """Every tool this doctor probes must be named somewhere in the manifest (its own row or a
    row that verifies it), and every manifest tool row must name a probed tool."""
    if rows is None:
        return []
    text = ' '.join(' '.join(r.values()) for r in rows)
    problems = []
    for name in (t[0] for t in TOOLS):
        if name not in text:
            problems.append('machine-manifest never names %s' % name)
    # A manifest row may cover several probes on purpose (the `xcode` row provides swift, swiftc,
    # clang, xcrun and xcodebuild), so only the kinds are checked here; the coverage direction
    # above is the one that matters - a tool this doctor probes may not be absent from the list.
    for r in rows:
        if r.get('kind') not in ('tool', 'artifact', 'record'):
            problems.append('machine-manifest row %s has an unknown kind %r' % (r.get('id'), r.get('kind')))
    return problems


def record_drift():
    """toolchain.tsv must name exactly what this doctor probes, plus the provider. A record that
    drifts from the code it describes is a list nobody can trust (and the one thing this file
    exists to prevent)."""
    path = ROOT / 'tools/toolchain.tsv'
    if not path.is_file():
        return ['tools/toolchain.tsv is missing']
    lines = path.read_text().splitlines()
    if not lines:
        return ['tools/toolchain.tsv is empty']
    header = lines[0].split('\t')
    named = [l.split('\t')[0] for l in lines[1:] if l.strip()]
    expected = [t[0] for t in TOOLS] + ['ffmpeg-provider']
    problems = []
    if len(header) != 7:
        problems.append('toolchain.tsv header has %d columns, expected 7' % len(header))
    for bad in [l for l in lines[1:] if l.strip() and len(l.split('\t')) != 7]:
        problems.append('toolchain.tsv row has %d columns: %s' % (len(bad.split('\t')), bad.split('\t')[0]))
    for name in expected:
        if name not in named:
            problems.append('toolchain.tsv does not name %s' % name)
    for name in named:
        if name not in expected:
            problems.append('toolchain.tsv names %s, which this doctor does not probe' % name)
    return problems


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--verbose', action='store_true', help='print the table behind the verdict')
    ap.add_argument('--tsv', action='store_true', help='tool<TAB>version<TAB>path rows for toolchain.tsv')
    ap.add_argument('--plan', action='store_true', help='the setup steps a fresh machine would need, from the manifest')
    a = ap.parse_args(argv)

    rows = []
    for name, args, needed_by, required in TOOLS:
        path, version = probe(name, args)
        rows.append((name, version or '', path or '', needed_by, required))

    if a.tsv:
        for name, version, path, _, _ in rows:
            print('%s\t%s\t%s' % (name, version or 'NOT_PRESENT', path or '-'))
        return 0

    drift = record_drift()
    manifest, manifest_problems = load_manifest()
    drift = drift + manifest_problems + manifest_coverage(manifest)
    missing = [(n, w) for n, v, p, w, r in rows if r and not p]
    optional_missing = [(n, w) for n, v, p, w, r in rows if not r and not p]
    prov_state, prov_detail = provider_state()
    records_from_tree, records_not_in_copy, records_unmeasurable = records_state()

    if a.plan:
        # The setup plan a fresh machine would follow, derived from the same probes: only the
        # missing requirements, each with the command or action that provides it.
        steps = []
        for name, version, path, needed_by, required in rows:
            if path:
                continue
            step = next((r for r in (manifest or []) if r.get('id') == name), None)
            if step is None:
                step = next((r for r in (manifest or []) if name in ' '.join(r.values())), None)
            if step is not None:
                steps.append((name, step.get('obtain', ''), step.get('notes', '')))
        if prov_state != 'ready':
            step = next((r for r in (manifest or []) if r.get('kind') == 'artifact'), None)
            if step is not None:
                steps.append(('provider', step.get('obtain', ''), step.get('notes', '')))
        print('PLAN: %d step(s) to bring this machine to ready' % len(steps))
        for name, obtain, notes in steps:
            print('- %s: %s%s' % (name, obtain, ('  [' + notes + ']') if notes else ''))
        if not steps:
            print('- nothing missing')
        return 0

    if a.verbose:
        print('%-12s %-8s %s' % ('TOOL', 'STATE', 'VERSION / PATH'))
        for name, version, path, needed_by, required in rows:
            state = 'ok' if path else ('MISSING' if required else 'optional-missing')
            print('%-12s %-16s %s' % (name, state, version or '-'))
            if not path:
                print('%-12s %-16s needed by: %s' % ('', '', needed_by))
        print('provider: %s (%s)' % (prov_state, prov_detail))
        for rel, why in RECORDS:
            if (ROOT / rel).is_file():
                state = 'ok'
            elif rel in records_not_in_copy:
                state = 'not in this copy (present in HEAD)'
            elif rel in records_from_tree:
                state = 'MISSING FROM THE TREE'
            else:
                state = 'cannot tell (git could not answer)'
            print('record %-58s %s' % (rel, state))
        if optional_missing:
            print('optional, absent: %s' % ', '.join(n for n, _ in optional_missing))

    present = sum(1 for n, v, p, w, r in rows if p)
    tree_defect = bool(missing or prov_state != 'ready' or records_from_tree or drift)
    # An incomplete copy is a property of this checkout, not of the tree: missing tools and an
    # absent provider do not change that answer, so they must not swallow its code.
    incomplete = bool(records_not_in_copy) and not (records_from_tree or drift)
    unmeasurable = bool(records_unmeasurable) and not (records_from_tree or drift)
    if tree_defect or incomplete or unmeasurable:
        parts = []
        if missing:
            parts.append('missing %s' % ', '.join('%s (needs: %s)' % (n, w) for n, w in missing))
        if prov_state != 'ready':
            parts.append('provider %s: %s' % (prov_state, prov_detail))
        if records_from_tree:
            parts.append('records MISSING FROM THE TREE: %s' % ', '.join(records_from_tree))
        if records_not_in_copy:
            parts.append('records not in this copy (present in HEAD): %s' % ', '.join(records_not_in_copy))
        if records_unmeasurable:
            parts.append('records this doctor cannot classify (git gave no answer): %s' % ', '.join(records_unmeasurable))
        if drift:
            parts.append('record out of step: %s' % '; '.join(drift))
        print('doctor: %d/%d tools, %s' % (present, len(rows), '; '.join(parts)))
        # A partial checkout gets its own code, and it wins over readiness: a machine that also
        # lacks tools still needs to know first that it is looking at an incomplete copy, because
        # that is the one problem no install command fixes. The line lists every part either way.
        if incomplete:
            return 4
        if tree_defect:
            return 2
        return 3
    print('doctor: %d/%d tools, provider %s, %d records - ready'
          % (present, len(rows), prov_state, len(RECORDS)))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
