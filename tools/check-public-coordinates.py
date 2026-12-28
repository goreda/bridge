#!/usr/bin/env python3
"""Count private product coordinates written into the bridge's own desk records.

The bridge is public and its desk records are a work list, not an archive: a line says whose card it is, which tree it
targets and what state it is in. It does not say which file the private tree grew, which revision it was cut against, or
what the file's bytes hash to (main, 2026-12-24).

This gate COUNTS. It prints one line per hit and a totals line, and exits 0. It does not fail the run: the day it was
written the nine-record set carried about 1350 hits, and turning that red would stop every delivery for a migration that
is its own piece of work. It is here so the size of the class is visible on every precut until the migration lands.

Exempt: the bridge's own packet stamps and packet pins under `packets/` - `packets/dia-20261217-1620/in2-226-r2` is a
pointer to a bridge directory, not a coordinate of the private tree - and any hex token that names an object in this repo
(`git cat-file -t`), because that is a bridge pin written in a queue row rather than a digest of the private tree.

A gate limits its count to what it actually measured. A gate that over-counts is as wrong as one that under-counts
Before a pattern is kept, its false positives are read first - a clock stamp and a packet-document anchor were the
first two. Two corrections came from intake against the first version: 846 of its sha hits were this repo's own
commits, now exempt through `git cat-file -t`, and the extension-less `Symbol :123` shape was invisible to it.

The card's private names are a class this gate was blind to: on 2026-12-24 a re-cut still carried three enum case names
in its SPEC after every path, line and hex had been removed (intake, 2026-12-24). Three shapes were read against their
false positives before one was kept. A run of three or more comma-separated bare words was rejected: 60 desk hits, and
the ones read were ordinary English (`fidelity, refusal, rollback`; `count, content, full`), so it cannot tell a case
name from prose. A backticked bare word was rejected for the same reason at scale (1202 hits: `open`, `evidence`, a hex
pin). A bare camelCase token was kept (`code_case`): the shape is a product symbol and nothing else, 1425 desk hits and
12 in the packets' own SPEC/README, and those are the class the rule forbids in a public half. A lower-case case name
(`nomem`, `nospc`, `flushed`) has no shape of its own - `flushed` is an English word - so this gate cannot catch that
one, and the desk holds the card's private name list and scans the packet's public half against it before every cut.

The packet section counts symbol lines, not names: a line that names a product symbol at all. Three shapes, each read
against its false positives first: a bare camelCase token; a dotted code value (`.unsupported`, in backticks or not),
which no ordinary sentence carries; and a backticked bare identifier (`make`, `LabSwrCode`). The packet's own file names
(`run.sh`, `files/check.py`) are exempt, since a card naming its own packet is not a coordinate of the private tree. A
card may call itself clean only when this section reports zero for it (main, 2026-12-24).
"""
import argparse
import hashlib
import os
import re
import subprocess
import sys
from pathlib import Path

try:
    import git_depth
except ImportError:  # run from another directory: the module sits beside this file
    import os as _os, sys as _sys
    _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
    import git_depth


ROOT = Path(__file__).resolve().parent.parent
FILES = [
    'docs/DISPATCH.tsv',
    'QUEUE-1NS.md',
    'QUEUE-IN2TINCT.md',
    'QUEUE-1NSTINCT.md',
    'QUEUE.md',
    'RETURNS-1NS.md',
    'RETURNS-IN2TINCT.md',
    'LAB-BOARD.md',
    'INBOX-1NS.md',
    'INBOX-IN2TINCT.md',
]

# The surface for the docs surface is a DEFINITION, not a list (main, 2026-12-25 09:02): every tracked file under
# docs/bridge/, read from git, so a document that lands tomorrow is measured without anyone remembering this file.
# The list below is the root desk records; docs/bridge/ is the directory, and the difference is the point.
DOCS_SURFACE = 'docs/bridge'
DEFAULT_REF = 'main'
# A git ref name is a route: `origin/<name>` is a fetch a reader can run. The default branch is not a route to
# anything the tree does not already serve, so it is exempt; every other name is the class that landed in
# docs/bridge/EXPOSURE.md on 2026-12-25 and was published with its branch and commit id.
REF_NAME = re.compile(r'\b(?:origin|refs/heads|refs/tags|refs/remotes)/[\w][\w./-]*')
# An object id with the word that says what it is: `commit <hex>`, `blob <hex>`, `tree <hex>`, `sha <hex>`. This is
# the shape a reader follows into the private tree, and the shape EXPOSURE.md published four times.
OBJECT_ID = re.compile(r'\b(?:commit|blob|tree|sha)\b[`\s:]*`?([0-9a-f]{8,40})`?', re.I)
OBJECT_BASELINE = Path('docs/bridge/OBJECT-ID-BASELINE.tsv')
# The counting classes get the same treatment: a LIST per class, not a number, because a number stays green when one
# event leaves and another arrives. The list holds a digest of each flagged token rather than the token itself: a
# product path written into this file would be refused by check-bridge-no-source as a product path in a record, and
# adding an allow line to make that gate pass is the one thing this desk does not do.
COORD_BASELINE = Path('docs/bridge/COORDINATE-BASELINE.tsv')
# A baseline that prints its own values is a publication (main, 2026-12-25 09:12). The values live in the private
# repository and this tree keeps the count and the sentence pointing there. Without the input the gate reports
# NOT_RUN with the reason: a run that could not read its input does not pass.
GATE_INPUT_ENV = 'BRIDGE_GATE_INPUT'
OBJECT_IDS_FILE = 'object-ids.tsv'
COORD_DIGESTS_FILE = 'coordinate-digests.tsv'
COUNTING = ('product_sha', 'code_case', 'file_line', 'product_file', 'sources_path', 'symbol_line')
# Root desk records are discovered by name, not enumerated: the desk's own ledgers at the root, whatever their
# date or suffix. A record added tomorrow is in the surface without an edit to this file.
ROOT_RECORD = re.compile(r'^(?:QUEUE|RETURNS|INBOX|LAB-BOARD)[^/]*\.(?:md|tsv)$')

# 2026-12-24: the lookarounds were hex-only, so `embeddedfonts` matched as the hex token `beddedf` and every dated packet
# name matched as `20261210`. A hex token is now bounded by non-alphanumerics, and a bare date is not a revision: the
# date shape is excluded after the match, because a queue row legitimately names the day a card was cut.
HEX = re.compile(r'(?<![0-9A-Za-z])[0-9a-f]{7,40}(?![0-9A-Za-z])')
DATE = re.compile(r'^(?:19|20)\d{6}$')
# 2026-12-24: the extension list was the product's language, not the product's files. A product .js, .ts, .py, .rs, .c,
# .h, .metal, .json or .sh path is the same coordinate as a .swift one and was invisible to this gate. Widened after a
# desk scan found the class; the false positives were read first - a bridge file name (run.sh, check.py) is exempt
# through BRIDGE_NAMES and the packet paths below, and a bare `settings.json` in prose is not counted because the
# pattern requires a name with a letter before the dot.
PRODUCT_FILE = re.compile(r'\b[A-Za-z][\w-]*\.(?:swift|mjs|mts|kt|java|mm|cpp|cc|js|ts|py|rs|c|h|metal|json|sh)\b')
FILE_LINE = re.compile(r'\b[\w.-]+\.(?:swift|mjs|mts|js|ts|py|rs|c|h|metal)\s*:\d+')
# A product symbol and a line number, extension optional: `Checker :15-32`, `PumpStats :7`. The space before the
# colon is required: without it the pattern counts clock stamps (`Dispatch21:05`) and packet-document anchors
# (`SPEC:15`, `README:74`). Checked against its own false positives before it was kept (intake, 2026-12-24). The two patterns above
# both require a file extension, so this shape was invisible to the first version of this gate (intake, 2026-12-24).
SYMBOL_LINE = re.compile(r'\b[A-Z][A-Za-z0-9_]+\s+:\d+(?:-\d+)?')
# A bare product symbol in public prose: camelCase, no path and no line. A lower-case case name has no shape of its
# own and is caught by the desk's private name list instead (see the docstring).
CODE_CASE = re.compile(r'\b[a-z][a-z0-9]*[A-Z][A-Za-z0-9]*\b')
# Platform names are not product symbols: `macOS` was counted 1000+ times and is the operating system the whole
# queue is written about. The allowlist is deliberately short and names only spellings that cannot be a case name.
PLATFORMS = {'macOS', 'iOS', 'iPadOS', 'watchOS', 'tvOS', 'macCatalyst', 'GitHub'}
# A dotted code value: `.unsupported`, `.ok`, in backticks or bare. The lookbehind keeps `x.swift`, `files/check.py`
# and `packets/a` out; a backtick before the dot does not, because a backticked code value is the shape that leaked.
DOT_VALUE = re.compile(r'(?<![\w./-])\.[a-z][A-Za-z0-9]{1,}')
BACKTICKED = re.compile(r'`([^`\s]+)`')
# 2026-12-24: a product-file hit is exempt when the same basename is a file this repository carries - `promotable.py`
# and `verify-croupier.py` are the desk's own tools, and counting them made the queue look dirtier than it is. The test is
# the same one the hex tokens use: does this name take a reader into the private tree, or into this one? A bare file name
# in prose is deliberately NOT counted either way: a name without a path does not take a reader to a location.
BRIDGE_FILES = {p.name for p in ROOT.rglob('*') if p.is_file() and '.git' not in p.parts}

BRIDGE_NAMES = {'run.sh', 'check.py', 'mutate.py', 'pins.tsv', 'arms.tsv', 'claim-fields.txt', 'dependencies.txt',
                'receipt.txt', 'SECRET-SCAN.txt', 'capture-shape.txt', 'SPEC.md', 'README.md', 'MANIFEST.tsv'}
BARE_IDENT = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')
SOURCES_PATH = re.compile(r'\bSources/[\w./-]+')
PACKET = re.compile(r'packets/[\w./-]+')
PACKET_STAMP = re.compile(r'dia-\d{8}-\d{4}')
# Files the bridge itself carries: a `TASK.md:3` is a pointer into a packet, not a coordinate of the private tree.
BRIDGE_FILE = re.compile(r'\b(?:TASK|MANIFEST|README|DESK-CHECK|SPEC|DESK-RULES)\.(?:md|tsv)\s*:\d+(?:-\d+)?')
# Columns of docs/DISPATCH.tsv that are bridge bookkeeping (commits, stamps, owners) rather than a written claim.
TSV_PROSE = {5, 6, 7}  # status, verdict_source, return_kind


def masked(line):
    """The line with every `packets/...` path and packet stamp blanked, so bridge pointers are not counted here.

    2026-12-28 (main, 10:15): this mask is a scope for THIS gate's classes - a packet path is not a product coordinate -
    and it was never a statement that any packet path is fine. The statement that was missing is now made, by the gate
    that owns the class: tools/check-public-locators.py reads every `packets/` path in its surface and refuses one this
    tree does not carry, because that path points at a place the reader cannot open. The row that leaked on 2026-12-28
    went through exactly that gap, and the mask here was read as if it had closed it.
    """
    line = BRIDGE_FILE.sub(lambda m: ' ' * len(m.group(0)), line)
    return PACKET_STAMP.sub(lambda m: ' ' * len(m.group(0)), PACKET.sub(lambda m: ' ' * len(m.group(0)), line))


def scan_text(name, line):
    """A .tsv row is bookkeeping; only its prose columns can carry a coordinate. A .md line is prose throughout."""
    if not name.endswith('.tsv'):
        return line
    cells = line.split('\t')
    return ' '.join(c for n, c in enumerate(cells) if n in TSV_PROSE)


_OBJECT = {}


def is_bridge_object(token):
    """True when the token names an object in this repo - the bridge's own packet pins and commits are not coordinates."""
    if token not in _OBJECT:
        _OBJECT[token] = subprocess.run(['git', 'cat-file', '-t', token], cwd=str(ROOT),
                                        capture_output=True).returncode == 0
    return _OBJECT[token]


def hits(line):
    m = masked(line)
    shas = [s for s in HEX.findall(m) if not DATE.match(s) and not is_bridge_object(s)]
    return {
        'product_sha': shas,
        'product_file': [f for f in PRODUCT_FILE.findall(m) if f not in BRIDGE_FILES],
        'file_line': FILE_LINE.findall(m),
        'symbol_line': SYMBOL_LINE.findall(m),
        'sources_path': SOURCES_PATH.findall(m),
        'code_case': [c for c in CODE_CASE.findall(m) if c not in PLATFORMS],
    }


def packets():
    """The cards' public half: `packets/*/SPEC.md` and `packets/*/README.md` carry a claim, not a coordinate.

    Only `code_case` is counted here. The five coordinate patterns above predate rule 196 in the older packets, and
    counting them here would add a migration's worth of noise to a number that is about names (see the docstring).
    """
    files = sorted(ROOT.glob('packets/*/SPEC.md')) + sorted(ROOT.glob('packets/*/README.md'))
    total = sym_total = 0
    for path in files:
        for n, line in enumerate(path.read_text(encoding='utf-8').split('\n'), 1):
            m = masked(line)
            found = CODE_CASE.findall(m)
            values = DOT_VALUE.findall(m)
            idents = [t for t in BACKTICKED.findall(m)
                      if t not in BRIDGE_NAMES and not t.endswith(tuple(BRIDGE_NAMES)) and BARE_IDENT.fullmatch(t)]
            symbols = len(found) + len(values) + len(idents)
            if not symbols:
                continue
            total += len(found)
            sym_total += symbols
            print('PUBLIC_COORDINATES_PACKET %s:%d code_case=%d code_value=%d backticked_ident=%d %s'
                  % (path.relative_to(ROOT), n, len(found), len(values), len(idents),
                     ','.join((found + values + idents)[:4])))
    print('PUBLIC_COORDINATES_PACKETS files=%d code_case=%d symbol_lines=%d' % (len(files), total, sym_total))
    return 0


def docs_files():
    """Every tracked file under docs/bridge/, by definition. A file added tomorrow is in this list without an edit."""
    p = subprocess.run(['git', 'ls-files'], cwd=str(ROOT), capture_output=True, text=True)
    if p.returncode != 0:
        print('PUBLIC_COORDINATES_NOT_RUN git could not list the tracked files, so nothing was read')
        raise SystemExit(2)
    files = []
    for f in p.stdout.split('\n'):
        if not f.strip():
            continue
        if f.startswith(DOCS_SURFACE + '/'):
            files.append(f)
        elif '/' not in f and ROOT_RECORD.match(f):
            files.append(f)
        elif f == 'docs/DISPATCH.tsv':
            files.append(f)
    return files


def route_hits(files):
    """A ref name other than the default branch: a fetchable route, and the class this surface is red for."""
    out = []
    for name in files:
        try:
            lines = (ROOT / name).read_text(encoding='utf-8', errors='replace').split('\n')
        except OSError:
            continue
        for n, line in enumerate(lines, 1):
            for m in REF_NAME.finditer(line):
                ref = m.group(0).rstrip('.,`)')
                branch = ref.split('/')[-1]
                if branch.split('...')[0] == DEFAULT_REF or '...' in ref and ref.split('...')[0].endswith(DEFAULT_REF):
                    continue
                out.append((name, n, ref))
    return out


def object_ids(files):
    """Object ids framed as an object. Split by whether this repository can show the object."""
    here, gone = [], []
    for name in files:
        try:
            lines = (ROOT / name).read_text(encoding='utf-8', errors='replace').split('\n')
        except OSError:
            continue
        for n, line in enumerate(lines, 1):
            for m in OBJECT_ID.finditer(line):
                tok = m.group(1)
                (here if is_bridge_object(tok) else gone).append((name, n, tok))
    return here, gone


def gate_input(name):
    d = os.environ.get(GATE_INPUT_ENV)
    if not d:
        return None, 'NOT_RUN: %s is not set, so the private gate input was not read' % GATE_INPUT_ENV
    path = Path(d) / name
    if not path.is_file():
        return None, 'NOT_RUN: %s is not a file, so the private gate input was not read' % path
    return path, ''


def repo_relative(path):
    """The file's path from its repository root, because `git show REV:path` reads from the root, not the directory."""
    p = subprocess.run(['git', '-C', str(Path(path).parent), 'rev-parse', '--show-toplevel'],
                       capture_output=True, text=True)
    if p.returncode != 0:
        return None
    root = Path(p.stdout.strip())
    try:
        return str(Path(path).resolve().relative_to(root))
    except ValueError:
        return None


def gate_input_history(path, rev='HEAD'):
    """The same file at a revision of the private repository, or None when that history cannot be read."""
    rel = repo_relative(path)
    if rel is None:
        return None
    p = subprocess.run(['git', '-C', str(Path(path).parent), 'show', '%s:%s' % (rev, rel)],
                       capture_output=True, text=True)
    if p.returncode != 0:
        return None
    return [l.strip() for l in p.stdout.split('\n') if l.strip() and not l.startswith('#')]


def read_object_baseline():
    path, why = gate_input(OBJECT_IDS_FILE)
    if path is None:
        return None
    ids = []
    for line in path.read_text(encoding='utf-8').split('\n'):
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        ids.append(line.split('\t')[0])
    return ids


def token_digest(kind, token):
    return hashlib.sha1(('%s\t%s' % (kind, token)).encode('utf-8')).hexdigest()[:16]


def surface_tokens():
    """class -> {digest: (token, first location)} over the discovered surface, and class -> occurrence count."""
    seen = {k: {} for k in COUNTING}
    occurrences = {k: 0 for k in COUNTING}
    for name in docs_files():
        try:
            lines = (ROOT / name).read_text(encoding='utf-8', errors='replace').split('\n')
        except OSError:
            continue
        for n, line in enumerate(lines, 1):
            h = hits(scan_text(name, line))
            for k in COUNTING:
                for tok in h.get(k, []):
                    occurrences[k] += 1
                    seen[k].setdefault(token_digest(k, tok), (tok, '%s:%d' % (name, n)))
    return seen, occurrences


def read_coord_baseline():
    path, _why = gate_input(COORD_DIGESTS_FILE)
    if path is None:
        return None
    out = set()
    for line in path.read_text(encoding='utf-8').split('\n'):
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        parts = line.split('\t')
        if len(parts) == 2:
            out.add((parts[0], parts[1]))
    return out


def write_coord_baseline(pairs, occurrences=None):
    """The digests go to the private input; this file keeps the per-class numbers, so the debt stays visible."""
    path = ROOT / COORD_BASELINE
    body = ['# The coordinate baseline is held in the private gate input; the gate reads it from there',
            '# (%s, %s). No digest, no prefix and no token is written here: a digest of a short'
            % (GATE_INPUT_ENV, COORD_DIGESTS_FILE),
            '# token does not hide the token, it delays it.',
            '# This baseline is a measured backlog to migrate, not an allowance to keep, and it may only go down.',
            '# Per class, as measured on the run that wrote this file: pattern occurrences / distinct tokens.']
    if occurrences:
        for k in COUNTING:
            body.append('# %-12s %5d / %5d' % (k, occurrences[k], len([1 for (kk, _d) in pairs if kk == k])))
    body.append('# Regenerate with: python3 tools/check-public-coordinates.py --write-baseline')
    path.write_text('\n'.join(body) + '\n')
    return len(pairs)


def coord_baseline_at(rev):
    path, _why = gate_input(COORD_DIGESTS_FILE)
    if path is None:
        return None
    ids = gate_input_history(path, rev)
    if ids is None:
        return None
    out = set()
    for line in ids:
        parts = line.split('\t')
        if len(parts) == 2:
            out.add((parts[0], parts[1]))
    return out


def coord_baseline_classes(write=False):
    seen, occurrences = surface_tokens()
    current = {(k, d) for k in COUNTING for d in seen[k]}
    baseline = read_coord_baseline()
    if write:
        path, why = gate_input(COORD_DIGESTS_FILE)
        if path is None:
            print('PUBLIC_COORDINATES_%s' % why)
            return 2
        body = ['# Digests of the flagged tokens, one per line as class<TAB>digest.',
                '# This baseline is a measured backlog to migrate, not an allowance to keep, and it may only go down.']
        body += ['%s\t%s' % (k, d) for k, d in sorted(current)]
        path.write_text('\n'.join(body) + '\n')
        n = write_coord_baseline(current, occurrences)
        print('PUBLIC_COORDINATES_COORD_BASELINE written=%d private=%s public=%s' % (n, path, COORD_BASELINE))
        baseline = current
    if baseline is None:
        path, why = gate_input(COORD_DIGESTS_FILE)
        print('PUBLIC_COORDINATES_%s' % why)
        return 2
    head = coord_baseline_at('HEAD')
    prev = coord_baseline_at('HEAD~1')
    if head is None:
        print('PUBLIC_COORDINATES_NOT_RUN the private coordinate input has no readable history, so a line added to it '
              'could not be told from a line already there')
        return 2
    added = []
    if head is not None:
        added += [(k, d, 'this change') for (k, d) in baseline if (k, d) not in head]
    if head is not None and prev is not None:
        added += [(k, d, 'HEAD') for (k, d) in head if (k, d) not in prev]
    new = sorted((k, d) for (k, d) in current if (k, d) not in baseline)
    paid = sorted((k, d) for (k, d) in baseline if (k, d) not in current)
    for k, d in new:
        tok, loc = seen[k][d]
        print('PUBLIC_COORDINATES_NEW %s %s at %s' % (k, tok, loc))
    for k, d, where in added:
        print('PUBLIC_COORDINATES_COORD_BASELINE_GREW %s %s (%s) - the baseline may only shrink' % (k, d, where))
    for k, d in paid:
        print('PUBLIC_COORDINATES_COORD_BASELINE_PAID %s %s - gone from the surface; delete the line' % (k, d))
    for k in COUNTING:
        total = len(seen[k])
        kept = len([1 for d in seen[k] if (k, d) in baseline])
        print('PUBLIC_COORDINATES_CLASS %s tokens=%d baselined=%d new=%d' % (k, total, kept, total - kept))
    print('PUBLIC_COORDINATES_COORD_SUMMARY tokens=%d baselined=%d new=%d baseline=%d grew=%d paid=%d'
          % (len(current), len(current) - len(new), len(new), len(baseline), len(added), len(paid)))
    return 1 if (new or added) else 0


def baseline_at(rev):
    """The baseline as a revision of this repository carries it, or None when that revision has no such file."""
    p = subprocess.run(['git', 'show', '%s:%s' % (rev, OBJECT_BASELINE)], cwd=str(ROOT),
                       capture_output=True, text=True)
    if p.returncode != 0:
        return None
    return [l.strip().split('\t')[0] for l in p.stdout.split('\n') if l.strip() and not l.startswith('#')]


def write_object_baseline(ids):
    """Write the count here and the ids to the private input. A baseline is not a place to publish what it withholds."""
    path = ROOT / OBJECT_BASELINE
    body = ['# %d object ids the repository cannot show are held in the private gate input; the gate reads them from'
            % len(set(ids)),
            '# there (%s). No id, no prefix and no partial value is written here.' % GATE_INPUT_ENV,
            '# This baseline is a measured backlog to migrate, not an allowance to keep, and it may only go down.',
            '# The gor tree the desk measures is fetched from the instinct remote: gor and instinct are one remote',
            '# here, so an id found in either is one resolution, not two.',
            '# Regenerate with: python3 tools/check-public-coordinates.py --write-baseline']
    path.write_text('\n'.join(body) + '\n')
    return len(set(ids))


def docs_surface_classes(write_baseline=False):
    files = docs_files()
    routes = route_hits(files)
    here, gone = object_ids(files)
    gone_ids = sorted({t for _, _, t in gone})
    baseline = read_object_baseline()
    if baseline is None and not write_baseline:
        path, why = gate_input(OBJECT_IDS_FILE)
        print('PUBLIC_COORDINATES_%s' % why)
        return 2
    if write_baseline:
        n = write_object_baseline(gone_ids)
        print('PUBLIC_COORDINATES_OBJECT_BASELINE written=%d path=%s' % (n, OBJECT_BASELINE))
        baseline = gone_ids
    if baseline is None:
        print('PUBLIC_COORDINATES_OBJECT_BASELINE missing=%s - every id below is new by construction' % OBJECT_BASELINE)
        baseline = []
    new_ids = [t for t in gone_ids if t not in baseline]
    # A baseline line whose id has left the surface is a paid debt, not a finding: the surface got better. It is
    # reported so the line comes out in the same commit, and it does not stop the run.
    stale = [t for t in baseline if t not in set(gone_ids)]
    # The hole this closes: writing a new id into the baseline in the same commit that publishes it. The baseline may
    # only shrink, so it is compared with ITS OWN HISTORY - the version at HEAD (a change being prepared) and the
    # version HEAD inherited (a change already landed). A line that appears in either comparison is named.
    path, _why = gate_input(OBJECT_IDS_FILE)
    head_ids = gate_input_history(path, 'HEAD') if path else None
    prev_ids = gate_input_history(path, 'HEAD~1') if path else None
    if head_ids is None:
        print('PUBLIC_COORDINATES_NOT_RUN the private gate input has no readable history at %s, so a line added to it '
              'could not be told from a line already there' % path)
        return 2
    added = []
    if head_ids is not None:
        added += [(t, 'this change') for t in baseline if t not in set(head_ids)]
    if head_ids is not None and prev_ids is not None:
        added += [(t, 'HEAD') for t in head_ids if t not in set(prev_ids)]
    if head_ids is None:
        print('PUBLIC_COORDINATES_OBJECT_BASELINE no history: %s is not in HEAD, so no line can be a growth' % OBJECT_BASELINE)
    for name, n, ref in routes:
        print('PUBLIC_COORDINATES_ROUTE %s:%d %s - a ref name that is not the default branch is a fetch a reader can run'
              % (name, n, ref))
    for name, n, tok in gone:
        if tok in new_ids:
            print('PUBLIC_COORDINATES_OBJECT_NEW %s:%d %s - an object id this repository cannot show' % (name, n, tok))
    for tok, where in added:
        print('PUBLIC_COORDINATES_OBJECT_BASELINE_GREW %s (%s) - the baseline may only shrink; a new id is a finding, '
              'not an exemption' % (tok, where))
    for tok in stale:
        print('PUBLIC_COORDINATES_OBJECT_BASELINE_PAID %s - no longer named in %s; delete the line in this commit'
              % (tok, DOCS_SURFACE))
    print('PUBLIC_COORDINATES_SURFACE files=%d (every tracked file under %s plus the root desk records, both by '
          'definition) route=%d object_here=%d object_gone=%d object_new=%d baseline=%d baseline_grew=%d baseline_paid=%d'
          % (len(files), DOCS_SURFACE, len(routes), len(here), len(gone_ids), len(new_ids), len(baseline),
             len(added), len(stale)))
    # Three rules, and the third is what tells a paid debt from a widened list: a new id is red; a baseline line whose
    # id has left the surface is green and must be deleted in the same commit; and a line added to the baseline is red
    # by name, compared with the baseline's own history rather than with the surface it is meant to bound.
    return 1 if (routes or new_ids or added) else 0


def main():
    _refused = git_depth.refuse_if_shallow("check-public-coordinates")
    if _refused:
        return _refused
    ap = argparse.ArgumentParser()
    ap.add_argument('--lines', action='store_true',
                    help='one line per flagged row (1288 of them on 2026-12-25); off by default so a run is readable')
    ap.add_argument('--write-baseline', action='store_true',
                    help='rewrite docs/bridge/OBJECT-ID-BASELINE.tsv from this run, after a cleanup')
    args = ap.parse_args()
    totals = {'product_sha': 0, 'product_file': 0, 'file_line': 0, 'symbol_line': 0, 'sources_path': 0,
              'code_case': 0}
    red_lines = 0
    for name in FILES:
        path = ROOT / name
        if not path.is_file():
            continue
        for n, line in enumerate(path.read_text(encoding='utf-8').split('\n'), 1):
            h = hits(scan_text(name, line))
            if not any(h.values()):
                continue
            red_lines += 1
            for k, v in h.items():
                totals[k] += len(v)
            if args.lines:
                found = ', '.join('%s=%d' % (k, len(v)) for k, v in h.items() if v)
                print('PUBLIC_COORDINATES %s:%d %s' % (name, n, found))
    # Two lines, never one (main, 2026-12-26 19:46): a coordinate is a pointer into the private tree, and a camelCase
    # symbol name is a name, not a pointer. The migration's finish line is about coordinates only; mixing the symbol
    # count into it makes "nothing left" unreachable and turns the gate into noise. The symbol class keeps its own line
    # and its own card, so it is neither closed nor dropped.
    coords = (totals['product_sha'] + totals['product_file'] + totals['file_line']
              + totals['symbol_line'] + totals['sources_path'])
    print('PUBLIC_COORDINATES_TOTALS lines=%d coordinate_hits=%d product_sha=%d product_file=%d file_line=%d '
          'symbol_line=%d sources_path=%d files=%d'
          % (red_lines, coords, totals['product_sha'], totals['product_file'], totals['file_line'],
             totals['symbol_line'], totals['sources_path'], len(FILES)))
    print('PUBLIC_COORDINATES_SYMBOLS hits=%d code_case=%d - a symbol name is a name, not a coordinate: its own class, '
          'its own card, not part of the coordinate totals above' % (totals['code_case'], totals['code_case']))
    coord_rc = coord_baseline_classes(args.write_baseline)
    surface_rc = docs_surface_classes(args.write_baseline)
    packets_rc = packets()
    # The counting classes above stay green on purpose: they measure a legacy surface whose size is the point. The
    # two classes below are the ones that may not be present at all, and they are the only reason this exits 1.
    # 2 is "could not read its input" and it outranks a finding: a run that did not measure must not read as a pass.
    if 2 in (surface_rc, coord_rc, packets_rc):
        return 2
    return 1 if (surface_rc or packets_rc or coord_rc) else 0



if __name__ == '__main__':
    sys.exit(main())
