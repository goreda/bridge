#!/usr/bin/env python3
"""A card carries synthetic data, never the owner's real media, paths or session identities."""
import argparse
import os
import re
import subprocess
import sys as _sys

_sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
import gatebase  # noqa: E402
import sys

# A packet's card text: cards cut from 2026-12-20 carry SPEC.md, the older ones TASK.md. A packet that carries
# both is read once, by SPEC.md, so the same claim is never counted twice (the same rule check-placed.py uses).
CARD_TEXT = ('SPEC.md', 'TASK.md')

PATTERNS = [
    ('HOME_PATH', re.compile(r'/Users/')),
    ('SESSION_ID', re.compile(r'\b\d{8}-\d{6}(?:-[0-9a-z]{2,})?\b')),
    ('SESSION_FIELD', re.compile(r'\bplayer=\d{8}-')),
    ('MEDIA_TAG', re.compile(r'\b(?:1080p|2160p|720p|480p|WEB-DL|WEBRip|BluRay|BDRip|AMZN|DD_?5[._]1)\b')),
    ('MEDIA_FILE', re.compile(r'\.(?:mp4|mkv|mov|m4v|avi|srt|vtt|ass)\b', re.I)),
    # A product coordinate: a source file name and a line number. It is a location inside a tree that is not on the
    # bridge, so the bridge does not carry it. Measured 2026-12-27: none of the five patterns above matches one, which
    # is how a public README gained seven of them and this gate said nothing - it was not looking at that file at all.
    ('PRODUCT_COORDINATE', re.compile(
        r'\b[A-Za-z0-9_][A-Za-z0-9_./-]*\.(?:swift|c|cc|cpp|h|hpp|m|mm|metal|json|sh|py|tsv|yml|yaml|swiftpm):\d+\b')),
]

# Named exceptions, each with its reason and the rules it is exempt from. An exception is a line the desk has to
# defend, so it names the rule: a file may legitimately point at its own public sibling, and that is not the same
# thing as pointing at a product location in a tree the bridge does not carry.
EXCEPTIONS = {
    'docs/DISPATCH.tsv': ("a line reference into the bridge's own public file; not a product location",
                          {'PRODUCT_COORDINATE'}),
    # A gate and its test carry the patterns they refuse as definitions, not as findings. Measured 2026-12-27: this
    # scanner trips its own home-path and media-tag rules on the pattern text, and the test trips the session, path
    # and coordinate rules on its fixtures. The exemption is the rule that was measured, not the file.
    'tools/check-card-privacy.py': ('the scanner itself: these are its own pattern definitions',
                                    {'HOME_PATH', 'MEDIA_TAG'}),
    'tools/test-check-card-privacy.py': ("the gate's own negative fixtures, which must contain what it refuses",
                                         {'SESSION_ID', 'HOME_PATH', 'PRODUCT_COORDINATE'}),
    # The ledger is a list of paths; a path is the row, not a finding. Only the rule a path trips is exempt, so a
    # value written into a reason is still read.
    'tools/card-privacy-baseline.tsv': ('the debt ledger lists paths, and a path is the row', {'MEDIA_FILE'}),
}

# A file over this size, or one that does not decode as UTF-8, is not text this gate can read; it is named as
# unread rather than counted as clean.
TEXT_MAX_BYTES = 2000000

# What a cut writes. A round that only touches tools/, docs/ or the desk ledgers is not cutting anything, so there is
# no card to look for, and a red there is a red about nothing (2026-12-21, after a tools-only push set turned precut
# red). A pending change on one of these paths is a cut in the making, and rule 129 applies to it.
CUT_PATH_PREFIXES = ('packets/', 'deliveries/', 'archive/gor')


def is_cut_path(path):
    return path.startswith(CUT_PATH_PREFIXES)


def pending_changes(base=None):
    """Every path this working tree adds or changes: against HEAD, against origin/main, and untracked.

    A cut is a change that is waiting to land, so this is the set the cut gate starts from, before is_cut_path()
    narrows it to the paths a cut actually writes. None means git could not list them, which is a broken
    measurement rather than an empty tree.
    """
    paths = set()
    for args in (['git', 'diff', 'HEAD', '--name-only', '--diff-filter=ACMR'],
                 ['git', 'diff', gatebase.range_args(base) if base else 'origin/main...HEAD',
                  '--name-only', '--diff-filter=ACMR'],
                 ['git', 'ls-files', '--others', '--exclude-standard']):
        p = subprocess.run(args, capture_output=True, text=True)
        if p.returncode != 0:
            # 2026-12-25 (main): the base read used to `continue` here, so a clone that could not resolve the base
            # reported CARD_PRIVACY_NO_CUT_PENDING 0 and exited 0 over a cut it never looked at. The base read now
            # raises; the two working-tree reads keep their own handling because they do not need a base.
            if '--diff-filter=ACMR' in args and 'HEAD' not in args:
                raise gatebase.BaseUnresolved("git %s failed: %s" % (" ".join(args), (p.stderr or "").strip()[:200]))
            return None
        paths.update(x for x in p.stdout.splitlines() if x)
    return sorted(paths)


def card_files_for(paths):
    """The card text of the packets those paths belong to.

    The whole packets/ tree carries findings on cards that are already on the bridge, and rule 100.4 keeps their
    text, so a whole-tree run would be red forever and teach the desk to read past it. A path with no SPEC.md or
    TASK.md above it contributes nothing.
    """
    files = set()
    for path in paths:
        d = os.path.dirname(path)
        while d and d != 'packets':
            found = [n for n in CARD_TEXT if os.path.exists(os.path.join(d, n))]
            if found:
                files.add(os.path.join(d, found[0]))
                break
            d = os.path.dirname(d)
    return sorted(files)


def is_text(path):
    try:
        if os.path.getsize(path) > TEXT_MAX_BYTES:
            return False
        with open(path, 'rb') as f:
            chunk = f.read(4096)
    except OSError:
        return False
    if b'\x00' in chunk:
        return False
    try:
        chunk.decode('utf-8')
    except UnicodeDecodeError:
        return False
    return True


def tree_text_files(root='.'):
    """Every text file the tree carries, so the default scope is the tree and not a list of paths.

    The list of card filenames this gate used to read was the defect: a file the list did not name was never opened,
    and 2026-12-27 a public README carrying seven product coordinates was green because of it. A list always leaves
    one file out; the tree does not.
    """
    p = subprocess.run(['git', 'ls-files', '-z'], capture_output=True, cwd=root)
    names = [x.decode('utf-8', 'surrogateescape') for x in p.stdout.split(b'\x00') if x] if p.returncode == 0 else []
    if not names:
        for dirpath, dirnames, filenames in os.walk(root):
            dirnames[:] = [d for d in dirnames if d != '.git']
            for name in filenames:
                names.append(os.path.relpath(os.path.join(dirpath, name), root))
    return sorted(n for n in names if is_text(os.path.join(root, n)))


def scan(path, rel=None):
    exempt = EXCEPTIONS.get(rel, (None, set()))[1] if rel else set()
    out = []
    with open(path, encoding='utf-8') as f:
        for n, line in enumerate(f, 1):
            for kind, rx in PATTERNS:
                if kind in exempt:
                    continue
                if rx.search(line):
                    out.append((n, kind, line.strip()[:120]))
                    break
    return out

BASELINE = 'tools/card-privacy-baseline.tsv'


def load_baseline(root='.'):
    """The debt ledger: path, rule, reason. A row without a reason is refused, and a row whose finding is gone is
    stale - the ledger may only shrink, and it shrinks in the commit that removes the finding it records."""
    path = os.path.join(root, BASELINE)
    rows, problems = {}, []
    if not os.path.exists(path):
        return rows, problems
    with open(path, encoding='utf-8') as f:
        for n, line in enumerate(f, 1):
            line = line.rstrip('\n')
            if not line.strip() or line.startswith('#'):
                continue
            fields = line.split('\t')
            if len(fields) != 4 or not fields[3].strip() or not fields[2].strip().isdigit():
                problems.append('%s:%d: a ledger row is path, rule, count and a reason' % (BASELINE, n))
                continue
            if (fields[0], fields[1]) in rows:
                problems.append('%s:%d: duplicate row %s %s' % (BASELINE, n, fields[0], fields[1]))
                continue
            rows[(fields[0], fields[1])] = (int(fields[2]), fields[3].strip())
    return rows, problems


def scan_tree(root='.'):
    """Every finding in every text file the tree carries, keyed by (path, rule)."""
    findings, hit_files, scanned = {}, [], 0
    for rel in tree_text_files(root):
        scanned += 1
        hits = scan(os.path.join(root, rel), rel)
        if hits:
            hit_files.append(rel)
        for _n, kind, _t in hits:
            findings[(rel, kind)] = findings.get((rel, kind), 0) + 1
    return findings, hit_files, scanned


def _print_exceptions():
    for path in sorted(EXCEPTIONS):
        print('CARD_PRIVACY_EXCEPTION %s - %s' % (path, EXCEPTIONS[path][0]))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('paths', nargs='*', help='files, or directories to search for card text')
    ap.add_argument('--changed', action='store_true',
                    help='every text file this working tree adds or changes; the ledger is not consulted')
    ap.add_argument('--tree', default='.', help='the tree to read')
    ap.add_argument('--write-baseline', action='store_true', help='rewrite the ledger from the tree as it stands')
    ap.add_argument('--quiet', action='store_true')
    a = ap.parse_args()
    if a.changed and a.paths:
        ap.error('give paths or --changed, not both')

    if a.write_baseline:
        findings, _hit, _scanned = scan_tree(a.tree)
        reason = ('carried from the 2026-12-27 audit: public before the rule, and the bridge history is not '
                  'rewritten (BLOCK 2536 c)')
        with open(os.path.join(a.tree, BASELINE), 'w', encoding='utf-8') as f:
            f.write('# path\trule\treason - debt, not permission: a row carries a finding that was already public when\n')
            f.write('# the rule landed. The ledger may only shrink; the commit that removes a finding drops its row.\n')
            for (path, rule), count in sorted(findings.items()):
                f.write('%s\t%s\t%d\t%s\n' % (path, rule, count, reason))
        print('CARD_PRIVACY_BASELINE_WRITTEN rows=%d' % len(findings))
        return 0

    if a.changed:
        try:
            pending = pending_changes(gatebase.resolve())
        except gatebase.BaseUnresolved as exc:
            return gatebase.refuse("check-card-privacy.py", exc)
        if pending is None:
            print('CARD_PRIVACY_NO_INPUT git could not list the working tree')
            return 1
        files = [p for p in pending if is_text(os.path.join(a.tree, p))]
        if not pending:
            # Nothing is pending, so nothing was asked of this gate. Rule 129 is about a run that was asked to
            # measure something and did not; a clean tree is not that run, and red here would train the desk to read
            # past red on every quiet round.
            print('CARD_PRIVACY_NO_CUT_PENDING 0 pending change(s), so there is nothing to scan')
            return 0
        if not files:
            print('CARD_PRIVACY_NO_INPUT %d pending change(s), none a text file: a measurement that read nothing'
                  % len(pending))
            return 1
        ledger, problems = load_baseline(a.tree)
        if problems:
            for problem in problems:
                print('CARD_PRIVACY_BASELINE_INVALID %s' % problem)
            return 1
        # The ledger is consulted per file and per rule: touching a file that carries debt does not red on the debt it
        # already had, and adding a finding the ledger does not name is red at once. Measured 2026-12-27 the other way
        # round (the ledger ignored here): one comment line in a debt file turned 255 old findings into a red, which
        # would have made 2,247 files untouchable and taught everyone to route around the gate.
        # The ledger carries a count per (path, rule): the debt a file already had is carried, and a finding past
        # that count is new and red. Without the count, a second coordinate in a debt file would ride on the first.
        budget = {k: v[0] for k, v in ledger.items()}
        carried = new = 0
        for rel in files:
            for n, kind, text in scan(os.path.join(a.tree, rel), rel):
                if budget.get((rel, kind), 0) > 0:
                    budget[(rel, kind)] -= 1
                    carried += 1
                    continue
                new += 1
                if not a.quiet:
                    print('%s:%d: %s: <redacted>' % (rel, n, kind))
        print('CARD_PRIVACY files=%d findings=%d files_scanned=%d of %d changed file(s) carried=%d new=%d '
              'ledger=counted' % (len(files), carried + new, len(files), len(pending), carried, new))
        _print_exceptions()
        return 1 if new else 0

    if a.paths:
        files = []
        for p in a.paths:
            if os.path.isdir(p):
                for root, _dirs, names in os.walk(p):
                    for name in CARD_TEXT:
                        if name in names:
                            files.append(os.path.join(root, name))
                            break
            elif os.path.isfile(p):
                files.append(p)
            else:
                # A path that is not there is a bad argument, not a card with no text: the scan used to die in open()
                # with a FileNotFoundError. The legitimate work this must not refuse: a directory that exists and
                # holds no card text, which is still CARD_PRIVACY_NO_INPUT and still exits 1.
                print('CARD_PRIVACY_PATH_NOT_FOUND %s - the path named is not in the tree, so nothing was read' % p)
                return 1
        files.sort()
        if not files:
            print('CARD_PRIVACY_NO_INPUT no SPEC.md or TASK.md under %s' % ' '.join(a.paths))
            return 1
        bad = 0
        for f in files:
            for n, kind, text in scan(f, os.path.relpath(f, a.tree)):
                bad += 1
                if not a.quiet:
                    print('%s:%d: %s: <redacted>' % (f, n, kind))
        print('CARD_PRIVACY files=%d findings=%d files_scanned=%d of %d given file(s) carried=0 new=%d'
              % (len(files), bad, len(files), len(files), bad))
        return 1 if bad else 0

    # The default is the tree, not a list of paths: a list always leaves one file out, and on 2026-12-27 that file was
    # a public README carrying seven product coordinates while this gate read only card text.
    findings, hit_files, scanned = scan_tree(a.tree)
    ledger, problems = load_baseline(a.tree)
    if problems:
        for problem in problems:
            print('CARD_PRIVACY_BASELINE_INVALID %s' % problem)
        return 1
    carried, new = {}, {}
    for key, count in findings.items():
        allowed = ledger.get(key, (0, ''))[0]
        if allowed:
            carried[key] = min(count, allowed)
        if count > allowed:
            new[key] = count - allowed
    stale = sorted(k for k in ledger if k not in findings)
    if not a.quiet:
        for (rel, kind), count in sorted(new.items()):
            print('%s: %s: %d finding(s), not in the ledger' % (rel, kind, count))
        for rel, kind in stale:
            print('%s: %s: ledger row with no finding left; drop the row in the commit that removed it' % (rel, kind))
    print('CARD_PRIVACY files=%d findings=%d files_scanned=%d with_findings=%d carried=%d new=%d stale_rows=%d '
          'exceptions=%d' % (scanned, sum(carried.values()) + sum(new.values()), scanned, len(hit_files),
                             sum(carried.values()), sum(new.values()), len(stale), len(EXCEPTIONS)))
    _print_exceptions()
    return 1 if (new or stale) else 0


if __name__ == '__main__':
    sys.exit(main())
