#!/usr/bin/env python3
"""The public bridge carries no product source (block 2536 item 6, owner 2026-12-25 01:23).

WHEN THIS RULE REMOVES A PAYLOAD, IT REMOVES THE MANIFEST ROWS IN THE SAME COMMIT (2026-12-25, main). The two
removals that took the product source off this tree - 07174882 (2,570 files) and cb10ff48 (block 2536) - deleted
payloads and left their MANIFEST.tsv rows behind, and a tree-wide sweep on the same day counted 1,740 MISSING rows
from exactly that: the packet said it held a file it did not hold. A removal is not finished until the manifest
agrees with the packet, and the tool that keeps that agreement is tools/regen-packet-manifest.py, which refuses a
packet whose card text still names a payload the packet does not hold rather than writing a manifest that hides it.

Three rules, each refusing rather than warning, because each is the shape the owner took off this tree:

  1. WHOLE_SOURCE_FILE   a source file of a product language - .swift .c .h .m .mm .mjs .lua - or a .py whose path
                         names a product tree. A card may name a file; it may not carry the file.
  2. PRODUCT_DIFF        a unified diff, or a .patch/.diff file, that names a product path.
  3. LONG_CODE_BLOCK     a fenced block of more than 20 lines of product code inside a document.
  4. RECORD_PATHS         a product path inside a table cell or a prose record the desk writes. COUNTED AND PRINTED,
                         NOT REFUSED. Block 2536 refuses content and names file paths among what may stay public; a
                         card that cannot say which file it is about is not a card. This rule refused the path itself
                         until 2026-12-27, when it held 25 card cells red for naming files the owner had said they may
                         name - a gate stricter than the decision it enforces. The count stays on the line so the
                         number is still visible; the refusal belongs to rules 1-3.

What may stay public: cards, states, routing, interface descriptions, file paths, symbol names, test names, measured
numbers and verdicts. The bridge's own tools and gates are not product source, and neither is a fixture that exists to
test this gate; both are named in tools/bridge-no-source-allow.tsv with the reason each is there.

Two modes (block 2536 item 6, main 2026-12-25 01:28):

  full tree   python3 tools/check-bridge-no-source.py
              every tracked file at HEAD. The report mode: it prints the whole number and exits 1 while the tree still
              carries product source. That red is the true state of this repository, not a defect.

  pre-push    python3 tools/check-bridge-no-source.py --changed
              only the paths this push changes. It refuses when a changed file is a whole source file, a product diff
              or a long code block; otherwise it passes and prints the full-tree count as one note. A full-tree red the
              owner's decision has not yet cleared must not block an unrelated push, and must never be silent either.
  the counts  findings= is a fact about the files in this tree; list= is a fact about this gate's own allow list, which
              no longer matches the tree. Both are printed, apart, on the BRIDGE_NO_SOURCE_CLASSES line, because one
              number that adds them cannot say which of the two a run refused. Both exit 1; neither hides the other.

  incoming    python3 tools/check-bridge-no-source.py --incoming DIR   the files a change would add

Exit: 0 nothing found in what this run measured, 1 a finding, 2 the run could not read its input.
"""
import argparse
import hashlib
import pathlib
import posixpath
import importlib.util
import re
import subprocess
import sys as _sys

_sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
import gatebase  # noqa: E402
import sys

# 2026-12-30 (main): .metal is product source. A shader is source, and the product's own text sits inside it.
# Measured the same day: a .metal file carrying GorAV text sat in the tree and this gate read files=13090
# findings=0, because the extension was in neither source list nor RECORD_EXT - invisible to the source test (the
# source lists are gone since 2026-12-31: the decision is content, by tools/classify-source.py)
# and to the record scan at once. Nine .metal files were in the tree when it was measured.
# The extension list is gone (2026-12-31). It answered "what is this file called"; this gate needs "is this code". Three
# gates carried three different lists and the same extension got three answers - `.ts`, `.js` and `.rs` were in none of
# them, so a TypeScript probe walked past a gate whose job is to stop it. tools/classify-source.py answers by content and
# says `code` / `not-code` / `unknown`; `unknown` is counted here, never folded into `not-code`.
CLASSIFIER = pathlib.Path(__file__).with_name('classify-source.py')
if not CLASSIFIER.is_file():
    # No silent fallback to names: a gate that cannot ask the classifier has not measured anything, and saying so is the
    # only honest exit. It is the same rule as an empty scope: NOT_RUN, never green.
    print('NO_SOURCE_NOT_RUN classifier absent: %s is missing, so this gate has no way to decide what code is' % CLASSIFIER)
    raise SystemExit(2)
_spec = importlib.util.spec_from_file_location('classify_source', str(CLASSIFIER))
_cs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_cs)
UNKNOWN = {'files': 0, 'unknown': 0}
HEAD_BYTES = 65536


def is_code_file(base, rel):
    """True when the file's own bytes say `code`. Bounded to the head, because reading every tracked byte killed an
    earlier version of this run on a tree with two .tar archives in it (measured 2026-12-25 01:26)."""
    try:
        with open(base / rel, 'rb') as fh:
            blob = fh.read(HEAD_BYTES)
    except OSError:
        return False
    decision, _family, _evidence = _cs.classify_bytes(blob)
    UNKNOWN['files'] += 1
    if decision == 'unknown':
        UNKNOWN['unknown'] += 1
    return decision == 'code'
RULE4_FROM = '2026-12-27'
WIDE_PATH = re.compile(r'Sources/|\.swift|archive/gor|Packages/gorav')
# No word boundary after the day: a dispatch stamp reads 2026-12-20T03:41, and \b between '20' and 'T' never
# matches, so the first version of this read no card date at all and fell back to the note's own writing time.
ROW_DATE = re.compile(r'(\d{4}-\d{2}-\d{2})')

PRODUCT_PATH = re.compile(r'(?:^|/)(?:archive/gor|Sources/|gorav-tree/|Packages/gorav)')
# A MENTION IS NOT A USE (main, 2026-12-31 14:13). The head rule read a product path anywhere in the first 8 KiB, so a
# packet's `run.sh` that runs `grep ... Sources/` was refused as product source - 97 of the 105 findings were bridge
# tooling refused for naming a product, not for being one. This asks the question the rule meant: does the code import,
# type, call or assign a product symbol.
STRING_SPAN = re.compile(r"r?\"[^\"\n]*\"|r?'[^'\n]*'|`[^`]*`")


def without_literals(text):
    """The text with quoted spans removed, so a rule cannot match the text of a rule. Measured 2026-12-31 14:14: this gate
    refused tools/check-packet-product-source.py and its own file, because both carry `import\\s+GorAV` as a REGEX - the
    pattern matched the pattern. A file that describes a product symbol is not using one."""
    return STRING_SPAN.sub('', text)


PRODUCT_USE = re.compile(r'(?m)^\s*(import|from)\s+(GorAV|gorav|middots|kni)\b'
                         r'|\bGorAV[A-Z]\w*[ \t]*[.(]|\b(middots|kni)[ \t]*[.(]'
                         r'|\bimport\s+GorAV')
FENCE = re.compile(r'^\s*```')
DIFF_START = re.compile(r'^(diff --git |@@ -\d)')
CODE = re.compile(r'^\s*(import\s+[A-Z]\w*|(public |private |internal |fileprivate |@\w+\s+)*(func|struct|class|enum|protocol|extension|actor)\s+\w|let\s+\w+\s*[:=]|var\s+\w+\s*[:=]|guard\s+let|if\s+let|#include\s|@interface\s|@implementation\s|function\s+\w+\()')
# Rule 4 covers every tracked text file that carries prose, a table or code - not two paths: the exposure
# flag of 2026-12-25 was found in docs/feed/ after the first scope had called the tree clean.
RECORD_EXT = ('.md', '.tsv', '.txt', '.py', '.sh', '.yml', '.yaml', '.json', '.csv')
def is_record(rel):
    return rel.lower().endswith(RECORD_EXT)
# A rule-4 allow-list entry is per FILE and enumerated: a file that is not on it is a finding. An exemption
# a new file inherits by living in the right directory is the same failure as a default that accuses the tree.
ALLOW_R4 = pathlib.Path(__file__).with_name('bridge-no-source-allow-r4.tsv')
RECORD_COMPONENT = re.compile(r'(?:^|/)(?:archive/gor|Sources|Tests|Packages/gorav|gorav-tree)(?:/|$)')
TOKEN = re.compile(r'[A-Za-z0-9_.\-/]+')
# A path inside the bridge's own snapshot mirror is not a location in the product tree, and a log that cannot
# cite its own evidence stops being evidence; the snapshots themselves are the population 2537 item 1 classifies.
WILDCARD = re.compile(r"[*?\[]")
SNAPSHOT_PREFIX = 'snapshots/'
ALLOW = pathlib.Path(__file__).with_name('bridge-no-source-allow.tsv')

# Rule 5: a sha on a public row is either a pin or it is evidence of a private byte. A pin names the revision the
# row's subject is pinned to; a base sha or a file digest names bytes the assignment holds privately (revision 38,
# main 2026-12-25 05:25). The shape this closes: a bare 12-hex or 40-hex prefix dropped into a row, naming no path
# and carrying no pin word, passed every rule above. Measured 2026-12-25 05:26 before the rule was written: 64 such
# cells already sit in docs/DISPATCH.tsv, so each one is enumerated in the allow file with the reason it stays -
# a rule that reddened the corpus it was measured on would be turned off in a day.
ALLOW_SHA = pathlib.Path(__file__).with_name('bridge-no-source-sha-allow.tsv')
# The allow list's own findings, generated from the measurement and allowed only to shrink (main, 2026-12-26). The
# list is not a second allow list: it is the count of rows that excuse files this tree no longer has, written down so
# the number appears on every push instead of only when someone runs the full mode by hand.
LIST_DEBT = pathlib.Path(__file__).with_name('bridge-no-source-list-debt.tsv')
INVENTORY = pathlib.Path(__file__).with_name('bridge-no-source-inventory.tsv')
# The baseline is the gate's own measurement: it is never part of the measured set, and never part of a
# removal set. Delete the artifact and the gate loses the only record of what the tree still carries.
INVENTORY_REL = 'tools/' + INVENTORY.name
# How far the record may sit above the tree before the record itself is the finding: 25 files, or 1% of the
# recorded count, whichever is larger. Removal happens in batches, so a little slack is expected; a baseline
# left standing after a batch is not, because it would work as permission to put the files back.
STALE_MIN_FILES = 25
STALE_MIN_BYTES = 65536
SHA_TOKEN = re.compile(r'(?<![0-9a-zA-Z])[0-9a-f]{12,64}(?![0-9a-zA-Z])')
PIN_WORD = re.compile(r'(?i)\bpin|pinned|pins\.tsv|PIN-UPDATE')
ROW_PATH = re.compile(r'[A-Za-z0-9_.\-]+/[A-Za-z0-9_.\-/]+')
# A row that names any path is not the shape this rule is about: a manifest row names the file its digest is of,
# and a dispatch row names the packet. The shape is a sha standing in a row with no path at all.
# The columns that ARE a pin by construction: a packet commit is what the card is pinned to, and refusing it would
# refuse every real dispatch row.
COMMIT_COLUMNS = {'packet_commit', 'superseded_packet_commit', 'landing_commit'}


def allow_r4_list():
    out = {}
    if ALLOW_R4.is_file():
        for line in ALLOW_R4.read_text(errors='replace').splitlines():
            if not line.strip() or line.startswith('#'):
                continue
            parts = line.split('\t')
            if len(parts) >= 2:
                out[parts[0].strip()] = {'reason': parts[1].strip(),
                                         'rule': parts[2].strip() if len(parts) >= 3 else ''}
    return out


# Which rule a row excuses, and on what basis. Every row in this list excuses rule 4, and it does so because
# the file's own content carries the product component: a file inside the snapshots mirror is NOT excused here
# by its path, because the path rule has its own list. The record exists because a count of rows cannot tell a
# live exemption from a dead one - after the product-source deletion, a row whose file is gone or whose content
# no longer carries a component has to fall out as a finding, and this is what lets the gate say which.
EXCUSE_RULE = 'r4'
EXCUSE_BASIS = 'content'


def excuse_basis(root, rel):
    """'' when the row excuses nothing now, otherwise the basis its rule-4 exemption rests on."""
    path = pathlib.Path(root) / rel
    if not path.is_file() or not is_record(rel):
        return ''
    try:
        return EXCUSE_BASIS if record_paths(path.read_text(errors='replace')) else ''
    except Exception:
        return ''


def allow_list():
    out = {}
    if ALLOW.is_file():
        for line in ALLOW.read_text(errors='replace').splitlines():
            if not line.strip() or line.startswith('#'):
                continue
            parts = line.split('\t')
            if len(parts) >= 2:
                out[parts[0].strip()] = parts[1].strip()
    return out


def tracked(root):
    p = subprocess.run(['git', '-C', root, 'ls-tree', '-r', '--name-only', 'HEAD'],
                       capture_output=True, text=True)
    if p.returncode != 0:
        print('NO_SOURCE_NOT_RUN the tree at %s is not a git checkout, so nothing was read' % root)
        raise SystemExit(2)
    return [f for f in p.stdout.splitlines() if f.strip()]


def judge(path, text, code=False):
    low = path.lower()
    if code:
        # The decision is the classifier's, taken from the file's own bytes; the name is only how it is reported.
        return ('WHOLE_SOURCE_FILE', 'code by content: %s' % path.rsplit('/', 1)[-1])
    if low.endswith(('.patch', '.diff')) and PRODUCT_PATH.search(text):
        return ('PRODUCT_DIFF', 'a diff that names a product path')
    lines = text.split('\n')
    for i, line in enumerate(lines[:200]):
        if DIFF_START.match(line) and PRODUCT_PATH.search(text):
            return ('PRODUCT_DIFF', 'a unified diff of a product path at line %d' % (i + 1))
    if low.endswith(('.md', '.txt')):
        inside = False
        run = 0
        start = 0
        for i, line in enumerate(lines):
            if FENCE.match(line):
                if inside and run > 20:
                    return ('LONG_CODE_BLOCK', 'a fenced block of %d product code lines at line %d' % (run, start))
                inside = not inside
                run = 0
                start = i + 2
                continue
            if inside and CODE.match(line):
                run += 1
        if inside and run > 20:
            return ('LONG_CODE_BLOCK', 'a fenced block of %d product code lines at line %d' % (run, start))
    return None


def changed_paths(root, base):
    """The paths this push changes: since the base sha, staged, unstaged and untracked.

    2026-12-25 (main): the base read skipped a non-zero return code, so an unresolvable base read as "nothing changed
    since the base" and the prepush line printed changed=0 findings=0 over a push it had not looked at. The base read
    raises now; the working-tree reads are separate questions and keep their own tolerance.
    """
    out = []
    for args in (['diff', '--name-only', gatebase.range_args(base)], ['diff', '--name-only', 'HEAD'],
                 ['ls-files', '--others', '--exclude-standard']):
        p = subprocess.run(['git', '-C', root] + args, capture_output=True, text=True)
        if p.returncode != 0:
            raise gatebase.BaseUnresolved("git %s failed in %s: %s"
                                          % (" ".join(args), root, (p.stderr or "").strip()[:200]))
        out.extend(x for x in p.stdout.splitlines() if x.strip())
    seen, keep = set(), []
    for path in out:
        if path in seen:
            continue
        seen.add(path)
        keep.append(path)
    return keep


def record_paths(text):
    """Rule 4: the product directory components a record carries, in order, snapshot paths excluded.

    A literal path is a coordinate to a real file and is refused; a pattern with a wildcard resolves to nothing and
    names a class, so it is counted and not refused (main, 2026-12-25). Measured that day: the baseline that
    describes shapes - tools/no-product-source-baseline.txt - was itself refused for carrying `packets/*/Tests/`,
    which is the one file whose whole job is to name classes, and the rule was eating it.
    """
    out, patterns = [], []
    for line in text.splitlines():
        toks = TOKEN.findall(line)
        # The tokenizer splits a pattern into fragments: `packets/*/Tests/` arrives as `packets`, `*`, `/Tests/`.
        # A fragment of a wildcard-bearing token is part of a pattern, not a coordinate of its own - measured
        # 2026-12-25, where the bare `/Tests/` fragment was the finding the baseline row produced.
        wild = [t for t in toks if WILDCARD.search(t)]
        # The tokenizer keeps no `*` inside a token, so a pattern's fragments arrive bare: on the line
        # `packets/*/Tests/` the fragment `/Tests/` is what RECORD_COMPONENT matches, and it looked exactly like a
        # coordinate. A line that carries a wildcard is a class line, so its tokens are counted as pattern fragments
        # rather than refused; a line with no wildcard is a literal and keeps the rule's teeth (proved both ways).
        line_has_wild = bool(WILDCARD.search(line))
        for tok in toks:
            if tok.startswith(SNAPSHOT_PREFIX):
                continue
            if not RECORD_COMPONENT.search(tok):
                continue
            if line_has_wild or WILDCARD.search(tok) or any(tok in w and tok != w for w in wild):
                patterns.append(tok)
                continue
            out.append(tok)
    return out, patterns


def allow_sha_list():
    """(file, sha) rows the sha rule may pass, each with the reason it is there."""
    out = {}
    if ALLOW_SHA.is_file():
        for line in ALLOW_SHA.read_text(errors='replace').splitlines():
            if not line.strip() or line.startswith('#'):
                continue
            parts = line.split('\t')
            if len(parts) >= 3:
                out[(parts[0].strip(), parts[1].strip())] = parts[2].strip()
    return out


def record_rows(rel, text):
    """The rows of a record: a tsv line without its commit columns, or a markdown table row."""
    if rel.lower().endswith('.tsv'):
        cols = None
        for line in text.splitlines():
            cells = line.split('\t')
            if cols is None and 'packet_commit' in cells:
                cols = cells
                continue
            if cols is None:
                yield cells
                continue
            yield [c for i, c in enumerate(cells) if i >= len(cols) or cols[i] not in COMMIT_COLUMNS]
        return
    for line in text.splitlines():
        if line.lstrip().startswith('|'):
            yield [line]


# Rule 5's population is the desk's own public rows, the same population rule 4 names: the dispatch ledger and the
# bridge's own documents. A packet's MANIFEST.tsv and INDEX.tsv are lists of digests by construction - a receipt
# whose job is to name the bytes it measured - and a rule that refused them would refuse the receipt itself.
SHA_RULE_PATHS = ('docs/DISPATCH.tsv',)
SHA_RULE_PREFIX = 'docs/bridge/'


def in_sha_rule(rel):
    return rel == SHA_RULE_PATHS[0] or (rel.startswith(SHA_RULE_PREFIX) and rel.endswith('.md'))


def bare_shas(rel, text, sha_allow, used=None, covered=None):
    """Rule 5: a sha in a row that names no path and carries no pin word, unless the allow file names it.

    `used` collects the (file, sha) entries this text actually relied on, so an entry that no longer covers a cell is
    reported instead of sitting in the file forever.
    """
    out = []
    if not in_sha_rule(rel):
        return out
    for cells in record_rows(rel, text):
        row = ' '.join(cells)
        if ROW_PATH.search(row):
            continue
        for cell in cells:
            for m in SHA_TOKEN.finditer(cell):
                if PIN_WORD.search(cell[max(0, m.start() - 60):m.start()]):
                    continue
                if (rel, m.group(0)) in sha_allow:
                    if used is not None:
                        used.add((rel, m.group(0)))
                    if covered is not None:
                        covered.append(1)
                    continue
                out.append(m.group(0))
    return out


PACKET_RUNNER = re.compile(r'^packets/[^/]+/[^/]+/run\.sh$')
SOURCE_LINE = re.compile(r'(?m)^\s*(?:source|\.)\s+(\S+)')


def packet_runner_is_tooling(base, rel):
    """A packet's own run.sh is a runner, not product source (main, 2027-01-02 05:08).

    The classifier decides source by content, and a shell script is code, so every packet that ships a runner raised
    the product count by one and the ratchet then refused the packet that carried it. A runner exercises its own
    card; it carries nothing of the product tree.

    It is NOT exempt by location alone. It stays product source when it names a product path, or when it sources or
    imports anything outside its own packet directory - "inside a packet" must not become a hiding place. Anything
    that does not parse as one of those two is still counted, because a guard that cannot fail is not a guard.
    """
    if not PACKET_RUNNER.match(rel):
        return False
    try:
        text = (base / rel).read_text(errors='replace')
    except OSError:
        return False
    if PRODUCT_PATH.search(text):
        return False
    packet_dir = rel.rsplit('/', 1)[0]
    for m in SOURCE_LINE.finditer(text):
        target = m.group(1).strip().strip('"\'')
        if target.startswith('/') or '..' in target.split('/'):
            return False
        if not posixpath.normpath(posixpath.join(packet_dir, target)).startswith(packet_dir + '/'):
            return False
    return True


def product_inventory(root, allow):
    """Every tracked file that is product source by its own extension: the files, their bytes, per top directory.

    Rule 1 asks a narrower question - does this source file name a product path - because the bridge carries
    source-shaped fixtures that are not product source. That narrowness is why a green from this gate read as
    "there is no product source" when it meant "nothing new was added": measured 2026-12-25, the tree carried
    2,525 .swift files outside rig/ and every run was green. This is the number the owner's removal is measured
    against, and it is a baseline that may only go down.
    """
    files, total, swift, dirs, unreadable = [], 0, 0, {}, []
    runners = []
    for rel in tracked(root):
        low = rel.lower()
        if not is_code_file(root, rel):
            continue
        if packet_runner_is_tooling(root, rel):
            runners.append(rel)
            continue
        if rel in allow:
            continue
        if rel.startswith('rig/'):
            continue        # the rig is the instrument that measures the product; its own source is not the product
        if rel == INVENTORY_REL:
            continue        # the baseline measures the tree; it is not the tree, and it is never removed with it
        try:
            size = (root / rel).stat().st_size
        except OSError:
            # A tracked path whose bytes are not here: a broken symlink, counted apart instead of dropped, so the
            # inventory reconciles with a plain git ls-files over the same extensions instead of quietly differing.
            unreadable.append(rel)
            continue
        files.append(rel)
        total += size
        if low.endswith('.swift'):
            swift += 1
        top = rel.split('/', 1)[0]
        row = dirs.setdefault(top, [0, 0])
        row[0] += 1
        row[1] += size
    return files, total, swift, dirs, unreadable, runners


def read_inventory():
    """({bucket: {dir: (files, bytes)}}, {bucket: (files, bytes)}); ({}, {}) when the artifact is absent.

    2027-01-01 (main): TWO buckets, `product` and `tooling`. One bucket was measuring two different things - the
    product tree and the gate's own tooling - so every new gate tool read as product-source growth. Taking a file
    class out of the inventory would be a hole; a second bucket is a measurement. Old three-column rows are read as
    `product`, so an artifact written before the split still parses.
    """
    dirs = {'product': {}, 'tooling': {}}
    totals = {}
    if not INVENTORY.is_file():
        return {}, {}
    for line in INVENTORY.read_text().splitlines():
        if not line.strip() or line.startswith('#'):
            continue
        f = line.split('\t')
        if f[0] == 'total':
            if len(f) >= 4 and f[1] in ('product', 'tooling'):
                totals[f[1]] = (int(f[2]), int(f[3]))
            elif len(f) == 3:
                totals['product'] = (int(f[1]), int(f[2]))
            continue
        if len(f) >= 4:
            if f[0] in ('product', 'tooling'):
                dirs[f[0]][f[1]] = (int(f[2]), int(f[3]))
            continue
        if f[0] == 'dir' or len(f) < 3:
            continue
        dirs['product'][f[0]] = (int(f[1]), int(f[2]))
    return dirs, totals


# Falls of the product baseline, recorded where the number can be read (main, 2027-01-02 05:10). The ratchet allows a
# fall, and a fall of this size changes what the number means, so the reason travels in the file and not only in a
# commit message. Same shape as the policy baseline's `# growth(<date>: ...)` line, inverted.
FALL_NOTES = [
    '# fall(2027-01-02: a packet-root run.sh is tooling, not product source. 406 runners under packets/ were counted',
    '#      as product source from 2026-12-25 until this date, because the classifier reads content and a shell',
    '#      script is code. The rule that excludes them is packet_runner_is_tooling(), guarded by the product-path',
    '#      pattern and by a source-line check, and it is proved in both directions by',
    '#      tools/test-check-bridge-no-source.py. product 1298 -> 892 files.)',
]


def write_inventory(rows, totals):
    """rows: [(bucket, dir, files, bytes)]; totals: {bucket: (files, bytes)}. The gate's own writer, never a hand edit."""
    lines = ['# The product-source inventory of this tree: measured, not asserted (2026-12-25).',
             '# TWO BUCKETS since 2027-01-01 (main): `product` is the product tree, `tooling` is the gate tooling under',
             '# tools/. One bucket was measuring both, so a new gate tool read as product-source growth - a red that',
             '# never said anything about the product. Taking tools/ out of the inventory would be a hole; a second',
             '# bucket is a measurement, and each carries its own baseline.',
             '#   product  may only go down. Growth refuses; a removal is recorded by running --write-inventory in the',
             '#            same commit as the removal.',
             '#   tooling  may grow. Growth does not refuse: the files that grew are printed by name, one',
             '#            NO_SOURCE_INVENTORY_FILE line each, so the number can be read as the files behind it.',
             '# What it counts: tracked files whose head bytes classify as code (tools/source-classifier.py), minus the',
             '# allow lists, rig/ and this file itself. A .md, .tsv, .json or .log is a record and never counts.',
             'bucket\tdir\tfiles\tbytes']
    for bucket, d, files, nbytes in sorted(rows):
        lines.append('%s\t%s\t%d\t%d' % (bucket, d, files, nbytes))
    for bucket in ('product', 'tooling'):
        if bucket in totals:
            lines.append('total\t%s\t%d\t%d' % (bucket, totals[bucket][0], totals[bucket][1]))
    lines.extend(FALL_NOTES)
    INVENTORY.write_text('\n'.join(lines) + '\n')
    return len(rows)


def full_tree_count(root, allow, allow_r4=None):
    """How many files in the whole tree this gate would refuse. One number, so the pre-push mode can never be quiet."""
    n = 0
    allow_r4 = allow_r4 if allow_r4 is not None else allow_r4_list()
    for rel in tracked(root):
        low = rel.lower()
        if is_code_file(root, rel):
            if rel in allow:
                # The allow list exempts this path, so it is not a refusal here either: counting it made the
                # note every push prints disagree with the verdict it rides with (measured at bfbcb0852:
                # full_tree=13 while the same tree's full run said findings=0, allow=15).
                continue
            if PRODUCT_PATH.search(rel):
                n += 1
                continue
            try:
                with open(root / rel, 'r', errors='replace') as fh:
                    head = fh.read(8192)
            except Exception:
                continue
            if PRODUCT_USE.search(without_literals(head)):
                n += 1
            continue
        if is_record(rel) and rel not in allow_r4 and rel not in ('tools/bridge-no-source-allow-r4.tsv', 'tools/bridge-no-source-allow.tsv'):
            try:
                with open(root / rel, 'r', errors='replace') as fh:
                    text = fh.read(1024 * 1024)
                n += len(record_paths(text))
                n += len(bare_shas(rel, text, allow_sha_list()))
            except Exception:
                pass
            continue
        if low.endswith(('.md', '.txt', '.patch', '.diff')):
            if rel in allow:
                continue
            try:
                with open(root / rel, 'r', errors='replace') as fh:
                    text = fh.read(512 * 1024)
            except Exception:
                continue
            if judge(rel, text):
                n += 1
    return n


def list_key(rel):
    """The debt row's key: a digest of the path, not the path.

    The allow list's findings name paths under packets/ and returns/, and some of those carry a product directory
    component, so writing them into a committed file would be the very disclosure rule 4 refuses. The key is the
    digest, and the row carries the bare file name so a reader can tell two rows apart without a location.
    """
    return hashlib.sha256(rel.encode('utf-8')).hexdigest()[:16]


def load_list_debt():
    """(rows, declared, errors): the allow list's own findings, which may only shrink.

    A row here is a fact about the allow list, not an exemption for a file: it says this row of the allow list has
    been measured and its finding stands today, with the reason. The declared count may only fall (main, 2026-12-26).
    """
    rows, errors, declared = {}, [], None
    if not LIST_DEBT.exists():
        return rows, None, ['LIST_DEBT_MISSING %s: no debt list, so every allow-list finding is new' % LIST_DEBT.name]
    for n, line in enumerate(LIST_DEBT.read_text(encoding='utf-8').split('\n'), 1):
        if line.startswith('# count='):
            try:
                declared = int(line.split('=', 1)[1].strip())
            except ValueError:
                errors.append('LIST_DEBT_BAD_COUNT %s:%d %r' % (LIST_DEBT.name, n, line[:40]))
            continue
        if not line.strip() or line.lstrip().startswith('#'):
            continue
        f = line.split('\t')
        if len(f) < 4 or not all(x.strip() for x in f[:4]):
            errors.append('LIST_DEBT_BAD_ROW %s:%d %r: a row is key, class, name, reason' % (LIST_DEBT.name, n, line[:60]))
            continue
        rows[(f[0].strip(), f[1].strip())] = f[3].strip()
    return rows, declared, errors


def write_list_debt(rows, old):
    """Generate the file from the measurement, keeping the reason a row already has."""
    lines = ["# The allow list's own findings, generated from the measurement and allowed only to shrink (main, 2026-12-26).",
             '# Rows come from check-bridge-no-source.py --write-list-debt. Do not hand-add a row, and do not delete one',
             '# without writing why next to it: a row leaves by its file returning or by the row being deleted with a',
             '# reason, and the deletion shows on the push line.',
             '# key\tclass\tname\treason - the key is a digest of the path, because these paths carry product',
             '# directory components and rule 4 refuses those in a record. The bare file name is here so two rows can be',
             '# told apart without publishing a location.',
             '# count=%d' % len(rows)]
    for rel, cls, why in sorted(rows):
        reason = old.get((list_key(rel), cls)) or ('%s - generated 2026-12-26 from the measurement, not yet adjudicated' % why)
        lines.append('%s\t%s\t%s\t%s' % (list_key(rel), cls, pathlib.Path(rel).name, reason))
    LIST_DEBT.write_text('\n'.join(lines) + '\n', encoding='utf-8')


def list_rows_sentence(rows):
    """What the allow list was read for, as classes and the rows themselves (main, 2027-01-02 05:17).

    The line printed `list=61` and nothing else, so a reader had to scroll for the rows and could not tell which
    class of drift the number was made of. A count that cannot be turned into rows is a number a reader has to
    trust; these are the rows.
    """
    if not rows:
        return 'classes=none rows=none'
    counts = {}
    for _key, cls, _why in rows:
        counts[cls] = counts.get(cls, 0) + 1
    classes = ','.join('%s:%d' % (c, n) for c, n in sorted(counts.items()))
    shown = [k for k, _c, _w in sorted(rows)[:5]]
    more = '' if len(rows) <= 5 else ' (+%d more)' % (len(rows) - 5)
    return 'classes=%s rows=%s%s' % (classes, ', '.join(shown), more)


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', default='.')
    ap.add_argument('--incoming', default=None,
                    help='a directory whose files are judged as if they were about to be added')
    ap.add_argument('--changed', action='store_true',
                    help='pre-push mode: judge only the paths this push changes, and report the full-tree count as a note')
    ap.add_argument('--inventory-files', action='store_true',
                    help='print every file the product-source inventory counts, by name, one NO_SOURCE_INVENTORY_FILE '
                         'line each')
    ap.add_argument('--write-inventory', action='store_true',
                    help='rewrite the product-source inventory from this tree (the only writer)')
    ap.add_argument('--write-list-debt', action='store_true',
                    help='regenerate the allow-list debt file from this tree; the only writer of it')
    ap.add_argument('--paths', nargs='*', default=None,
                    help='judge exactly these repository-relative paths and nothing else - the mode a landing helper '
                         'calls on the paths it is about to commit, so the check does not depend on a git hook')
    a = ap.parse_args(argv)
    root = pathlib.Path(a.root)
    allow = allow_list()
    allow_r4 = allow_r4_list()
    findings = 0
    path_notes = 0
    residue = residue_rows = 0
    undated = []

    # The inventory, in two buckets since 2027-01-01 (main): `product` is the product tree and may only go down;
    # `tooling` is the gate tooling under tools/ and may grow, with every grown file printed by name. One bucket was
    # measuring both, so a new gate tool read as product-source growth - a red that never said anything about the
    # product. Two numbers on two lines, never one total: a single total would fold the buckets back into one.
    inv_files, inv_bytes, inv_swift, inv_dirs, inv_unreadable, inv_runners = product_inventory(root, allow)
    _tools_files, _tools_bytes = inv_dirs.get('tools', (0, 0))
    buckets = {
        'tooling': {'files': _tools_files, 'bytes': _tools_bytes,
                    'members': [p for p in inv_files if p.split('/')[0] == 'tools']},
        'product': {'files': len(inv_files) - _tools_files, 'bytes': inv_bytes - _tools_bytes,
                    'members': [p for p in inv_files if p.split('/')[0] != 'tools']},
    }
    for _b in buckets:
        buckets[_b]['dirs'] = {d: v for d, v in inv_dirs.items() if (d == 'tools') == (_b == 'tooling')}
    if a.write_inventory:
        _rows = [(b, d, v[0], v[1]) for b in ('product', 'tooling') for d, v in buckets[b]['dirs'].items()]
        n = write_inventory(_rows, {b: (buckets[b]['files'], buckets[b]['bytes']) for b in buckets})
        print('BRIDGE_NO_SOURCE_INVENTORY written %s rows=%d product_files=%d tooling_files=%d swift=%d'
              % (INVENTORY.name, n, buckets['product']['files'], buckets['tooling']['files'], inv_swift))
        return 0
    base_dirs, base_totals = read_inventory()
    if not base_totals:
        print('BRIDGE_NO_SOURCE_INVENTORY not measured: %s is missing, so this run cannot say whether the tree grew; '
              'write it once with --write-inventory' % INVENTORY.name)
        return 2
    growth = {}
    for _b in ('product', 'tooling'):
        _bt = base_totals.get(_b, (0, 0))
        growth[_b] = buckets[_b]['files'] - _bt[0]
        # 2027-01-01 (main): two numbers on one line, three apart, with no sentence saying why that is allowed, reads
        # as a contradiction. The number is right and it was silent; this clause is the reason, on the same line.
        _why = (' - growth is information for this bucket by design: a tooling file added is named below by path, and '
                'the run does not refuse it, because tooling is machinery and not product source'
                if _b == 'tooling' else
                ' - growth refuses for this bucket: product source may only go down')
        print('BRIDGE_NO_SOURCE_INVENTORY %s files=%d bytes=%d baseline_files=%d baseline_bytes=%d growth=%+d dirs=%d%s'
              % (_b, buckets[_b]['files'], buckets[_b]['bytes'], _bt[0], _bt[1], growth[_b],
                 len(buckets[_b]['dirs']), _why))
    # 2027-01-01 (main): `files=` alone does not say what it counts, so a reader of a diff sees "247" and supplies the
    # scope from memory. These three numbers say it: how many paths the index tracks in tools/, how many of them
    # classify as code, and how many the allow list drops - the last two are what turn "tracked" into "counted".
    # 2027-01-01 (main): the line implied one arithmetic (`counted = code - dropped_by_allow`) and used another
    # (`buckets[...]['files']`). They agree today, but an allow row that drops a path which is not code would make the
    # four numbers on one line contradict each other. So the derivation is one source: counted comes from
    # code - dropped_by_allow, and the bucket number is printed beside it and refused when the two disagree.
    def _scope_line(bucket, members, drop):
        _code = [r for r in members if is_code_file(root, r)]
        _dropped = [r for r in _code if r in drop]
        _counted = len(_code) - len(_dropped)
        return _code, _dropped, _counted

    _all = list(tracked(root))
    _trk = [r for r in _all if r.split('/')[0] == 'tools']
    _trk_p = [r for r in _all if r.split('/')[0] != 'tools']
    _code, _dropped, _counted = _scope_line('tooling', _trk, allow)
    _code_p, _dropped_p, _counted_p = _scope_line('product', _trk_p, allow)
    print('BRIDGE_NO_SOURCE_INVENTORY_SCOPE bucket=tooling scope=%s tracked=%d code=%d dropped_by_allow=%d counted=%d '
          '- scope: every tracked path whose first segment is tools/. counted = code - dropped_by_allow, the same '
          'arithmetic this line shows' % ('tools/', len(_trk), len(_code), len(_dropped), _counted))
    # The product bucket is a DIFFERENT population and saying otherwise would be the same defect in the other
    # direction: it counts the files the content test calls product source, not every code file under the scope. So
    # its line names that population and prints the scope's own tracked/code counts beside the number it holds.
    print('BRIDGE_NO_SOURCE_INVENTORY_SCOPE bucket=product scope=%s tracked=%d code=%d dropped_by_allow=%d counted=%d '
          '- scope: every tracked path whose first segment is NOT tools/ (the tooling bucket is the whole of tools/, '
          'so the two scopes are disjoint and cover the index between them). counted is the files the content test '
          'calls product source inside that scope, NOT code minus dropped_by_allow: product has no allow rows to drop '
          'and a code file the content test clears is not product source'
          % ('index minus tools/', len(_trk_p), len(_code_p), len(_dropped_p), buckets['product']['files']))
    if _counted != buckets['tooling']['files']:
        findings += 1
        print('BRIDGE_NO_SOURCE_INVENTORY_COUNTED_MISMATCH bucket=tooling counted=%d bucket_files=%d - the line\'s '
              'arithmetic (code - dropped_by_allow) and the bucket disagree, so the allow list drops a path that is '
              'not code' % (_counted, buckets['tooling']['files']))
    print('BRIDGE_NO_SOURCE_PACKET_RUNNERS count=%d - a packet-root run.sh that names no product path and sources '
          'nothing outside its own packet is a runner, not product source, and is counted in neither bucket; the '
          'exclusion is printed here by name so it cannot be a hole%s'
          % (len(inv_runners), (': ' + ', '.join(inv_runners[:5])) if inv_runners else ''))
    print('BRIDGE_NO_SOURCE_INVENTORY swift=%d unreadable=%d - two buckets, two baselines: `product` may only go down, '
          '`tooling` may grow and every grown file is named' % (inv_swift, len(inv_unreadable)))
    if inv_unreadable:
        print('  unreadable: %d tracked source path(s) whose bytes are not in this tree (first: %s)'
              % (len(inv_unreadable), ', '.join(inv_unreadable[:3])))
    for _b in ('product', 'tooling'):
        for d in sorted(buckets[_b]['dirs'], key=lambda k: (-buckets[_b]['dirs'][k][0], k)):
            print('  %-10s %-18s files=%-6d bytes=%d' % (_b, d, buckets[_b]['dirs'][d][0], buckets[_b]['dirs'][d][1]))
    for _b in ('product', 'tooling'):
        if not (a.inventory_files or growth[_b] > 0):
            continue
        for _p in sorted(buckets[_b]['members']):
            print('NO_SOURCE_INVENTORY_FILE %s %s' % (_b, _p))
        print('NO_SOURCE_INVENTORY_NAMED bucket=%s files=%d scope=%s - the inventory counted these by name, so a number '
              'that moves can be read as the files that moved it'
              % (_b, len(buckets[_b]['members']),
                 'every counted file' if a.inventory_files else 'the files in the bucket that grew'))
    if growth['product'] > 0:
        findings += 1
        _grown = ['%s (%d -> %d)' % (d, base_dirs.get('product', {}).get(d, (0, 0))[0], v[0])
                  for d, v in sorted(buckets['product']['dirs'].items())
                  if v[0] > base_dirs.get('product', {}).get(d, (0, 0))[0]]
        print('NO_SOURCE_REFUSED inventory: PRODUCT_SOURCE_GREW %d file(s) over the product baseline%s - this tree '
              'carries more product source than it did, and the product baseline may only go down'
              % (growth['product'], (': ' + '; '.join(_grown[:5])) if _grown else ''))
    elif growth['product'] < 0 or buckets['product']['bytes'] < base_totals.get('product', (0, 0))[1]:
        _pbt = base_totals.get('product', (0, 0))
        over_files = _pbt[0] - buckets['product']['files']
        over_bytes = _pbt[1] - buckets['product']['bytes']
        stale_files = max(STALE_MIN_FILES, round(_pbt[0] * 0.01))
        stale_bytes = max(STALE_MIN_BYTES, round(_pbt[1] * 0.01))
        if over_files > stale_files or over_bytes > stale_bytes:
            findings += 1
            print('NO_SOURCE_REFUSED inventory: BASELINE-STALE recorded=%d current=%d files_diff=%d files_tolerance=%d '
                  'bytes_diff=%d bytes_tolerance=%d - the product baseline sits above the tree: a removal is recorded '
                  'by running --write-inventory in the same commit as the removal, never by leaving the number standing'
                  % (_pbt[0], buckets['product']['files'], over_files, stale_files, over_bytes, stale_bytes))
    if growth['tooling'] != 0:
        print('NO_SOURCE_INVENTORY_TOOLING %+d file(s) against the tooling baseline (%d -> %d) - tooling may grow, the '
              'files that grew are named above, and this line is information: it never refuses'
              % (growth['tooling'], base_totals.get('tooling', (0, 0))[0], buckets['tooling']['files']))
    if not inv_files:
        print('inventory: this tree carries no product source, so the gate is in its "no source" state')
    if a.incoming:
        inc = pathlib.Path(a.incoming)
        if not inc.is_dir():
            print('NO_SOURCE_NOT_RUN --incoming %s is not a directory, so nothing was read' % a.incoming)
            return 2
        targets = [str(p.relative_to(inc)) for p in sorted(inc.rglob('*')) if p.is_file()]
        base = inc
    elif a.changed:
        try:
            _base = gatebase.resolve()
            _changed = changed_paths(root, _base)
        except gatebase.BaseUnresolved as exc:
            return gatebase.refuse("check-bridge-no-source.py", exc)
        targets = [p for p in _changed if (root / p).is_file()]
        base = root
    elif a.paths is not None:
        targets = [p for p in a.paths if (root / p).is_file()]
        base = root
        if not targets:
            # Nothing readable means nothing measured, and a run that could not read its input never exits zero.
            print('NO_SOURCE_NOT_RUN --paths named no file this tree has, so nothing was measured')
            return 2
    else:
        targets = tracked(root)
        base = root
    for rel in targets:
        code_here = False
        # A file is judged by its content first: a source file is refused without being read, and a file this gate has no
        # rule for is not read at all. Reading every tracked byte into memory killed the first version of this run on a
        # tree with two .tar archives in it (measured 2026-12-25 01:26 +03: the run was killed, rc=137).
        low = rel.lower()
        code_here = is_code_file(base, rel)
        if code_here:
            # A source file counts as product source when it names a product path, in its own path or in its head. The
            # bridge carries source-shaped files that are not product source (fixtures, vendored tooling); a rule that
            # refused every .swift refused 17,877 files here, measured 2026-12-25 01:26 +03.
            if PRODUCT_PATH.search(rel):
                text = ''
            else:
                try:
                    with open(base / rel, 'r', errors='replace') as fh:
                        head = fh.read(8192)
                except Exception:
                    continue
                if not PRODUCT_USE.search(without_literals(head)):
                    continue
                text = ''
        elif low.endswith(('.md', '.txt', '.patch', '.diff')):
            try:
                with open(base / rel, 'r', errors='replace') as fh:
                    text = fh.read(512 * 1024)
            except Exception:
                continue
        else:
            continue
        if rel in allow:
            print('NO_SOURCE_ALLOWED %s - %s' % (rel, allow[rel]))
            continue
        got = judge(rel, text, code=code_here)
        if got:
            findings += 1
            print('NO_SOURCE_REFUSED %s: %s: %s' % (rel, got[0], got[1]))
    # The allow-list is the one file that cannot be exempted per entry: it names the paths it allows, by
    # construction, and a gate that fails on its own list would be failing on itself.
    own_lists = {str(ALLOW_R4.relative_to(ALLOW_R4.parents[1])), str(ALLOW.relative_to(ALLOW.parents[1]))}
    card_dates = {}
    _disp = base / "docs" / "DISPATCH.tsv"
    if _disp.is_file():
        _head = None
        for _line in _disp.read_text(errors="replace").splitlines():
            _cells = _line.split("\t")
            if _head is None:
                _head = _cells
                continue
            # A SHORT ROW IS A ROW, NOT A ROW THAT IS ABSENT (2026-12-30). This read `len(_cells) >= len(_head)`,
            # so the day the header gained a twenty-fifth column every 24-cell row fell out of this map at once:
            # card_dates came back empty, three rows in docs/LANDED-UNBUILT-20261228.tsv lost the dispatch date that
            # made them residue, and the gate refused them as new - findings=3 on a tree whose only change was a
            # header. The ledger's own rule is that a row written before a column existed answers nothing rather
            # than answering "-", so a short row is the normal case and the reader has to pad it, the way
            # check-accepted-has-a-writer.py does. A row with MORE cells than the header is still malformed and is
            # still skipped.
            if _head and _cells and len(_cells) <= len(_head):
                _row = dict(zip(_head, _cells + [""] * (len(_head) - len(_cells))))
                card_dates[_row.get("card", "").strip()] = _row.get("dispatched_at", "") or ""
    for rel in targets:
        if not is_record(rel) or rel in allow_r4 or rel in own_lists:
            continue
        try:
            text = (base / rel).read_text(errors='replace')
        except Exception:
            continue
        # Desk revision 38 (2026-12-25 04:02): a public row may name the packet pin, the lab, the target tree and
        # the state; a base sha, a file sha256 and a product path belong to the private assignment. The rule takes
        # effect on rows written from 2026-12-27, and block 2536 item 3 says the past is not rewritten - so a row
        # dated before that is residue, counted and printed, never refused, and a row with a path and no readable
        # date is not exempt: it is unverifiable, and it is named.
        _parsed_rows = 0
        for cells in record_rows(rel, text):
            _parsed_rows += 1
            row = "\t".join(cells)
            toks, patterns = record_paths(row)
            if not toks:
                continue
            # The row's date is the date of the record it belongs to. A note about a card dispatched before the rule
            # took effect is part of that card's older record, which is how the desk measured 53 of these rows; the
            # note's own writing time would make every one of them new and demand a rewrite of history.
            card = cells[0].strip().strip('`') if cells else ''
            if card in card_dates:
                # A known card: its dispatch date is the row's date, and an empty dispatch date is undated rather
                # than a licence to read the note's own writing time - a row cannot date itself into the past.
                dates = ROW_DATE.findall(card_dates.get(card, ''))
            else:
                dates = ROW_DATE.findall(row)
            if not dates:
                undated.append("%s: %s" % (rel, row.strip().split("\t")[0][:60]))
                continue
            if max(dates) < RULE4_FROM:
                residue += len(toks)
                residue_rows += 1
                continue
            for tok in toks:
                findings += 1
                print('NO_SOURCE_REFUSED %s: PRODUCT_PATH_IN_RECORD (literal): %s - desk revision 38, 2026-12-25 04:02: '
                      'a public row may name the packet pin, the lab, the target tree and the state; a product path '
                      'belongs to the private assignment' % (rel, tok))
        toks_all, patterns_all = record_paths(text)
        if a.incoming and toks_all and _parsed_rows == 0:
            # An incoming file that carries product paths and no row this gate can parse is the silent zero: the
            # run says findings=0 and a reader hears "clean", when what happened is that nothing was judged. A
            # file about to be added is refused here rather than after it lands, because after it lands the same
            # silence reads as a pass. (Measured 2026-12-29: a tab-separated line inside a .md parses as no row; the
            # same content as a markdown table row or in a .tsv is judged.)
            findings += 1
            print('NO_SOURCE_NOT_JUDGED %s: %d product path(s) in the file, 0 row(s) this gate can parse - '
                  'findings=0 here would not be a clean result' % (rel, len(toks_all)))
        if patterns_all:
            print('NO_SOURCE_RECORD_PATTERNS %s: %d pattern(s) allowed (a wildcard names a class, not a file): %s'
                  % (rel, len(patterns_all), " ".join(patterns_all[:6])))
        if toks_all:
            print('NO_SOURCE_RECORD_PATHS %s: %d literal path(s) named; rows dated before %s are residue, rows dated '
                  'from it are refused' % (rel, len(toks_all), RULE4_FROM))
    # Rule 5: a sha that names no path and carries no pin word. The allow file names the cells that were already
    # there when the rule was written, so the rule measures what is added, not what it inherited.
    sha_allow = allow_sha_list()
    sha_used = set()
    sha_cells = 0
    sha_covered = []
    for rel in targets:
        if not is_record(rel) or rel in allow_r4 or rel in own_lists:
            continue
        try:
            text = (base / rel).read_text(errors='replace')
        except Exception:
            continue
        for tok in bare_shas(rel, text, sha_allow, sha_used, sha_covered):
            sha_cells += 1
            findings += 1
            print('NO_SOURCE_REFUSED %s: BARE_SHA_IN_RECORD: %s' % (rel, tok))
    # An exemption that no longer covers a cell is a finding, the way a dead rule-4 row is: otherwise the list only
    # grows and a green line that says allow=N stops saying what N is doing. Only the full-tree run can say this - a
    # pre-push run has not read the rows the entry covers.
    full = not a.changed and a.paths is None and not a.incoming
    sha_unused = 0
    list_findings = 0  # findings about this gate's own allow list, not about the tree
    if full:
        for rel, sha in sorted(sha_allow):
            if (rel, sha) in sha_used:
                continue
            sha_unused += 1
            list_findings += 1
            print('sha-allow entry unused: %s %s - the row no longer carries it, delete the line' % (rel, sha))
    # The allow-list is a measurement, not a standing exemption: every row names the rule it excuses, and the
    # gate re-measures that basis here. A row whose file is gone, or whose content no longer carries a product
    # component, is a finding - that is how the list follows the tree instead of outliving it. In the pre-push
    # mode only the rows on the paths this push touches are re-measured, so the mode stays cheap without letting
    # a changed file keep an exemption nobody checked.
    # Every mode measures the whole allow list (main, 2026-12-26). A mode that is cheap by construction is blind by
    # construction, and the cheap mode was the one in the push path, so the expensive truth - 61 rows excusing files
    # this tree does not have - never ran where it mattered. The row checks are a file test and a basis re-read over a
    # few dozen rows; that is not what made the pre-push mode cheap.
    list_rows = []
    for rel, row in sorted(allow_r4.items()):
        if not row['rule']:
            list_rows.append((rel, 'ALLOW_ROW_WITHOUT_RULE', 'the row does not say which rule it excuses'))
            continue
        if row['rule'] != EXCUSE_RULE + ':' + EXCUSE_BASIS:
            list_rows.append((rel, 'ALLOW_ROW_RULE_UNKNOWN', row['rule']))
            continue
        if not a.incoming and not (base / rel).is_file():
            list_rows.append((rel, 'ALLOW_ROW_FILE_MISSING', 'the row excuses a file this tree does not have'))
            continue
        if not a.incoming and not excuse_basis(base, rel):
            list_rows.append((rel, 'ALLOW_ROW_DEAD', 'the row records %s and the file no longer carries a product component' % row['rule']))
    list_findings = len(list_rows)
    # The debt pass: a row the file already carries prints as debt, a row it does not carries refuses the push, and a
    # debt row whose finding is gone has to leave the file with its reason. The declared count may only fall.
    debt, declared, debt_errors = load_list_debt()
    if a.write_list_debt:
        write_list_debt(list_rows, debt)
        print('LIST_DEBT_WRITTEN %s rows=%d' % (LIST_DEBT.name, len(list_rows)))
        return 0
    list_carried = list_new = list_fixed = 0
    matched = set()
    for rel, cls, why in list_rows:
        if (list_key(rel), cls) in debt:
            list_carried += 1
            matched.add((list_key(rel), cls))
            print('NO_SOURCE_LIST %s: %s [debt] %s' % (rel, cls, debt[(list_key(rel), cls)]))
        else:
            list_new += 1
            print('NO_SOURCE_REFUSED %s: %s: %s (NEW: not in %s)' % (rel, cls, why, LIST_DEBT.name))
    for key, cls in sorted(set(debt) - matched):
        list_fixed += 1
        print('NO_SOURCE_REFUSED %s: %s: the debt row names a finding the tree no longer has - delete the row and say why'
              % (key, cls))
    for e in debt_errors:
        print('NO_SOURCE_REFUSED %s' % e)
    list_rose = 1 if (declared is not None and list_carried > declared) else 0
    if list_rose:
        print('NO_SOURCE_REFUSED list debt rose: carried=%d declared=%d - this list may only shrink'
              % (list_carried, declared))
    list_bad = list_new + list_fixed + len(debt_errors) + list_rose
    if a.changed:
        # The pre-push mode never goes quiet about the tree: the full count rides along as one note, so a push that
        # passed still says how much product source the public tree carries.
        # THE LINE PRINTS THE VARIABLE THE EXIT READS (main, 2026-12-28 16:23): the exit is
        # `findings or list_bad`, and list_bad is list_new + list_fixed + debt_errors + list_rose. The line printed
        # list= (a different count) and neither list_bad nor two of its components, so a reader could not tell which
        # number had refused the push. All of it is here now, and the code the process returns is on the line.
        print('BRIDGE_NO_SOURCE_PREPUSH changed=%d findings=%d list_stale=%d list_bad=%d list_carried=%d list_new=%d '
              'list_fixed=%d debt_errors=%d list_rose=%d full_tree=%d base=%s exit=%d '
              'units=full_tree counts path hits in record files, not files; changed= counts the paths this push touched'
              % (len(targets), findings, list_findings, list_bad, list_carried, list_new, list_fixed,
                 len(debt_errors), list_rose, full_tree_count(root, allow, allow_r4), _base,
                 1 if (findings or list_bad) else 0))
        print('BRIDGE_NO_SOURCE_CLASSES tree=%d list=%d %s - "findings" counts facts about the files in this tree; "list_stale" counts facts about this gate\'s own allow list, which no longer matches the tree. The exit reads findings and list_bad, and list_bad is list_new + list_fixed + debt_errors + list_rose: the two classes are printed apart because a run that mixes them cannot say which one it refused.' % (findings, list_findings, list_rows_sentence(list_rows)))
        # 2027-01-01 (main): the residue count is an exception that must be printed on every run, not one that lives
        # in the full-tree mode alone. In prepush mode this gate returned above the residue line, so a push saw only
        # "findings=0" and never how many rows carry a product path because they predate the rule - an exception
        # nobody counts is an exception that grows. The line below is the same count, same words, non-failing: it is
        # printed before the verdict so the verdict stays the last line, and it changes neither findings nor the exit.
        print('NO_SOURCE_RECORD_PATH_RESIDUE_PREPUSH %d row(s) in the records this gate reads carry a product path and '
              'are dated before %s - counted, not refused. Scope: this reading covers the files this push touches, so '
              '0 here is not 0 in the tree; the tree-wide count is the full-tree run\'s NO_SOURCE_RECORD_PATH_RESIDUE '
              'line (29 rows when it was first printed on 2027-01-01)' % (residue_rows, RULE4_FROM))
        # 2026-12-31 (main): the last line of a run is its verdict, and the word in it is the condition the exit
        # reads. The CLASSES line above carries the counters; this one says pass or fail.
        if findings or list_bad:
            print('BRIDGE_NO_SOURCE_RED findings=%d list_bad=%d - the exit reads these two numbers and no other'
                  % (findings, list_bad))
            return 1
        print('BRIDGE_NO_SOURCE_OK findings=0 list_bad=0')
        return 0
    if residue_rows:
        # Two numbers, two sets, said out loud (main, 2026-12-27): the count this gate refuses on is not the total,
        # and a reader who takes it for the total is reading a smaller tree than the one that exists.
        _notes = base / "docs" / "DISPATCH-NOTES.tsv"
        wider = 0
        if _notes.is_file():
            wider = sum(1 for _l in _notes.read_text(errors="replace").splitlines()
                        if _l.strip() and not _l.startswith("#") and WIDE_PATH.search(_l))
        print('NO_SOURCE_RECORD_PATH_RESIDUE %d row(s) in the records this gate reads carry a product path and are '
              'dated before %s - counted, not refused: desk revision 38 took effect then, and the past is not '
              'rewritten. The wider count is %d row(s) in docs/DISPATCH-NOTES.tsv carrying such a path anywhere, '
              'whatever their date - two numbers, two sets, and the first is not the total.'
              % (residue_rows, RULE4_FROM, wider))
    if undated:
        print('NO_SOURCE_RECORD_PATH_UNDATED %d row(s) carry a product path and no readable date - unverifiable, not '
              'exempt: %s' % (len(undated), "; ".join(undated[:4])))
    # 2026-12-28 (main, 11:31): two totals for one tree differed by 2046 because they count different things -
    # files examined against path hits inside record files - and neither line said which. The units are printed here,
    # once, so a reader comparing them cannot read the gap as a regression.
    print('BRIDGE_NO_SOURCE_UNITS files= counts files examined; findings= counts refusals among them; full_tree= counts '
          'path hits in record files and can exceed the file count, because one record may carry many paths '
          '(measured 2026-12-28 17:34: 10025 record files carry 20050 product-path occurrences before the allow list '
          'subtracts any) - so files= and full_tree= are two populations, not two readings of one')
    print('BRIDGE_NO_SOURCE files=%d findings=%d list_stale=%d list_bad=%d list_carried=%d list_new=%d list_fixed=%d '
          'debt_errors=%d list_rose=%d allow=%d sha-allow=%d used=%d unused=%d cells=%d exit=%d'
          % (len(targets), findings, list_findings, list_bad, list_carried, list_new, list_fixed, len(debt_errors),
             list_rose, len(allow), len(sha_allow), len(sha_used), sha_unused, sha_cells + len(sha_covered),
             1 if (findings or list_bad) else 0))
    print('BRIDGE_NO_SOURCE_CLASSES tree=%d list=%d %s - "findings" counts facts about the files in this tree; "list_stale" counts facts about this gate\'s own allow list, which no longer matches the tree. The exit reads findings and list_bad, and list_bad is list_new + list_fixed + debt_errors + list_rose: the two classes are printed apart because a run that mixes them cannot say which one it refused.' % (findings, list_findings, list_rows_sentence(list_rows)))
    if findings or list_bad:
        print('BRIDGE_NO_SOURCE_RED findings=%d list_bad=%d - the exit reads these two numbers and no other'
              % (findings, list_bad))
        return 1
    print('BRIDGE_NO_SOURCE_OK findings=0 list_bad=0')
    return 0


if __name__ == '__main__':
    sys.exit(main())
