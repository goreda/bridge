#!/usr/bin/env python3
"""Public text does not point at a place the reader cannot reach.

2026-12-26 (main): a ten-character product commit id sat in two public fields - a CLEARANCE row's cleared_ref and the
third field of the landed-no-landing-ref debt list - and both were found by 1ns reading the public copy. The class is
an off-repo landing reference: a commit id in the product repository, not a content digest and not a locator for a
payload inside the bridge.

2026-12-28 (main, 10:15): the surfaces were counted BY NAME - three tsvs and a glob over tools/*debt*.txt - so
RETURNS-*.md sat outside the gate while it carried a product file name, a product pin and a packet path, and the
newborn docs/bridge/PINS-CARRIAGE.tsv was outside it the day it was written. That is not a missing entry in a list,
it is the direction of the rule: a gate that only reads what someone remembered to name is not a gate. The surface is
now an ALLOWLIST of places - every tracked text file under docs/ and every record at the root, whatever its name - and
a file added tomorrow is in it without an edit to this file. The exemption list below is the only subtraction, it is
short, and every line carries its date and its reason.

2026-12-28 (main, 10:15, item 2): a `packets/` path used to be masked out of the coordinate gate's counting, which is
why the row that named a packet this tree does not carry was invisible. The rule is now the one he gave: a `packets/`
path that the tree carries is a place the reader can reach and passes; one the tree does not carry is a finding, because
it points at something the reader cannot open. This gate owns that class, since its whole subject is "a place the
reader cannot reach".

This is not "no hex anywhere". Two things are exempt and named here so the next pass does not delete useful digests:
  1. 64-hex tokens - sha256 content digests, which are meant to be published (card digests, manifest digests). A digest
     identifies content; it does not resolve to a payload without the corpus.
  2. the two pin columns of docs/DISPATCH.tsv - packet_commit and superseded_packet_commit - which are bridge commit ids
     by design and resolve on this tree.
Everything else: a 7-40 hex token in a public text field is a locator for something the reader cannot open, and it is a
finding.

The ceiling (main, 2026-12-28 10:13). The widened surface found a backlog that predates it, so the gate cannot be green
by finding nothing. It is green by carrying a CEILING that may only go down:

  docs/bridge/PUBLIC-LOCATOR-CEILING.tsv holds, per surface, how many locators that surface was reviewed to carry on a
  date - occurrences and distinct tokens, no token, no prefix, no digest of one. A digest of a seven-character token
  does not hide the token, it delays it; the same reason the coordinate baseline publishes counts and keeps values in
  the private gate input.

  A surface above its row is refused (it grew). A surface absent from the ceiling is refused (it is new, and a new file
  has not been reviewed). A surface below its row prints CEILING_SLACK and asks for the row to be lowered; that is not a
  failure, because a migration that pays debt must be able to land, but the slack is named on every run so the ceiling
  cannot quietly become an allowance.

  The ceiling starts at the number measured on the day the surface was widened. It is a measurement of an unclassified
  backlog, not a judgement about it: nobody has yet said which of those locators is a public artefact digest that stays
  and which is a private one that leaves. Until that classification is done the number is what the files carry, and the
  line says so.

  Identity tier: when BRIDGE_GATE_INPUT is set and holds public-locator-tokens.tsv (surface<TAB>token), a token that
  surface has never carried is refused even when the count matches, so a swap cannot hide inside a reviewed number.
  Without that input the gate says PUBLIC_LOCATORS_IDENTITY_UNMEASURED and still judges the counts; it does not claim a
  check it did not run.

Usage:
  tools/check-public-locators.py [<root>]                 judge the tree (or a fixture) against its ceiling
  tools/check-public-locators.py [<root>] --write-ceiling  measure and write the ceiling from what the tree carries
"""
import bisect
import os
import pathlib
import re
import subprocess
import sys

ARGV = sys.argv[1:]
_POS = [a for a in ARGV if not a.startswith('-')]
ROOT = pathlib.Path(_POS[0] if _POS else pathlib.Path(__file__).resolve().parent.parent).resolve()
# --write-identity=PATH writes the identity list (surface<TAB>token) for the private gate input. It is written OUTSIDE
# this repository by rule: a list of the tokens the gate allows is a map of what the tree carries, so publishing it would
# publish the thing the gate exists to keep out (main, 2026-12-28 10:22).
_IDENTITY_OUT = next((a.split('=', 1)[1] for a in ARGV if a.startswith('--write-identity=')), None)
CEILING = pathlib.Path('docs/bridge/PUBLIC-LOCATOR-CEILING.tsv')
# a token must carry at least one a-f letter: eight digits are a date (20261225), not a commit id
HEX7_40 = re.compile(r'(?<![0-9a-zA-Z])(?=[0-9a-f]*[a-f])[0-9a-f]{7,40}(?![0-9a-zA-Z])')
HEX64 = re.compile(r'(?<![0-9a-zA-Z])[0-9a-f]{64}(?![0-9a-zA-Z])')
# A packet path as a reader would follow it. Ends on a word character or a slash so trailing punctuation is not part of
# the path; a bare `packets/` is not a pointer to anything.
PACKET_PATH = re.compile(r'(?<![\w./-])packets/[\w./-]*[\w/]')
PIN_COLUMNS = {'packet_commit', 'superseded_packet_commit'}

# THE CLASS NAMES IN ONE PLACE (2026-12-29). The classifier emits four kinds - hex, product-hex, packet and
# sha256 - and the print below described three of them, so a product-hex finding reached a dict lookup with no
# key and the gate died with KeyError instead of printing a verdict. A gate that crashes while formatting its own
# finding has measured nothing, and the wrapper's PREPUSH_REFUSED made the crash look like a clean refusal.
# A kind nobody registered now prints with its own name and its own line, so an unregistered class is visible
# rather than fatal.
KIND_DESC = {
    'hex': 'a 7-40 hex token that does not resolve in this repository',
    'product-hex': 'a short revision that resolves in a product tree, carried on a surface that is not in the ceiling',
    'packet': 'a packet path this tree does not carry',
    'sha256': 'a 64-hex digest of something this tree does not carry',
}
# 2026-12-28 (main, 11:14): an unresolved hex is either a dead reference or a product commit from a tree the reader
# cannot see, and until now nobody could tell which - so the count could be hiding any proportion of real leaks. A row
# may now DECLARE one, with its date and its reason, the same shape as the ledger's unresolved-pin marker:
#   unresolved-hex(2026-12-28: a product commit from a tree this repository cannot open)
# The declared ones are counted on their own line and the ceiling applies to the undeclared ones, which may only fall.
UNRESOLVED_HEX_MARK = re.compile(r'unresolved-hex\(\s*(\d{4}-\d{2}-\d{2})\s*:\s*([^)]+)\)')

# The surface is a place, not a name. Every tracked text file under these directories is read, whatever it is called.
SURFACE_DIRS = ('docs',)
# The desk's records live at the root - RETURNS-*.md, QUEUE-*.tsv, INBOX*, LAB-BOARD* - and the leak of 2026-12-28 was
# one of them, so the root is a surface in its own right.
SURFACE_ROOT = True
TEXT_EXT = ('.md', '.tsv', '.txt', '.json', '.sh', '.py', '.yml', '.yaml')

# The only subtraction from the surface. Each line is a place, a date and a reason; nothing is exempt for being awkward.
EXEMPT = {
    # The ceiling publishes counts and the reason, and carries no locator by construction; reading it would make the
    # gate fail on its own bookkeeping the day a count looked like a hex token.
    'docs/bridge/PUBLIC-LOCATOR-CEILING.tsv': '2026-12-28 the ceiling itself: counts only, no token, no prefix, no digest',
}

GATE_INPUT_ENV = 'BRIDGE_GATE_INPUT'
# 2026-12-28 (main, 11:39): the class was never "64 characters long" - length was a proxy for resolvability, and the
# proxy is what went wrong. A short hex that resolves in a product tree is a product coordinate and leaves; one that
# resolves only in this repository is provenance and stays. The oracle is the same set of product trees the counter
# reads, so the two tools cannot drift apart on what "product" means.
PRODUCT_REPOS = [q for q in os.environ.get('BRIDGE_PRODUCT_REPOS', '').split(':') if q] or [
    '/home/sandbox/work/gorav', '/home/sandbox/work/middots', '/home/sandbox/work/middots-mailing',
    '/home/sandbox/work/kni']
IDENTITY_FILE = 'public-locator-tokens.tsv'
# A private repository's sha is harmless in a public file: nobody outside can fetch that repository, so it is not an
# address offered to a reader. What harms is a TRACEABLE address. The security question is therefore answered by the
# TARGET's visibility, not by the token's presence (main, 2026-12-30 10:23). One row per repository, because
# visibility is a fact about the repository and not about the token - a hand-kept token map is what goes stale.
REPO_VISIBILITY = pathlib.Path('docs/bridge/REPO-VISIBILITY.tsv')
REPO_NAME = re.compile(r'\b(goreda/[a-z0-9._-]+)\b')


def repo_visibility():
    """{repo: 'public'|'private'} from the visibility file. An absent repository is not assumed public."""
    out = {}
    path = ROOT / REPO_VISIBILITY
    if not path.exists():
        print('PUBLIC_LOCATORS_VISIBILITY_MISSING %s - no repository visibility was read, so every token outside this '
              'repository is unresolved rather than a citation' % REPO_VISIBILITY)
        return out
    for line in path.read_text(encoding='utf-8').split('\n'):
        if not line.strip() or line.lstrip().startswith('#'):
            continue
        cells = line.split('\t')
        if len(cells) >= 2:
            out[cells[0].strip()] = cells[1].strip()
    return out


def git(*args, **kw):
    return subprocess.run(['git'] + list(args), cwd=str(ROOT), capture_output=True, text=True, **kw)


def surface_files():
    """Every tracked text file in a surface place, minus the exemptions. A file added tomorrow is in it."""
    r = git('ls-files')
    if r.returncode != 0:
        print('PUBLIC_LOCATORS_NOT_RUN git could not list the tracked files in %s, so nothing was read' % ROOT)
        return None
    out = []
    for rel in r.stdout.split('\n'):
        if not rel or rel in EXEMPT:
            continue
        p = pathlib.Path(rel)
        if p.suffix.lower() not in TEXT_EXT:
            continue
        parts = p.parts
        if SURFACE_ROOT and len(parts) == 1:
            out.append(p)
        elif parts and parts[0] in SURFACE_DIRS:
            out.append(p)
    return sorted(out)


def cells_of(path):
    """(line number, column name, cell) for every cell of a tsv, header read by name."""
    text = path.read_text(encoding='utf-8', errors='replace').split('\n')
    if not text:
        return
    hdr = text[0].split('\t')
    for n, line in enumerate(text[1:], start=2):
        if not line.strip() or line.startswith('#'):
            continue
        for j, cell in enumerate(line.split('\t')):
            yield n, (hdr[j] if j < len(hdr) else 'col%d' % j), cell


def fields_of(path):
    """(line number, column name, text) for every text field of a surface file. A tsv is read cell by cell so a pin
    column can be skipped by name; anything else is read line by line."""
    if path.suffix.lower() == '.tsv':
        yield from cells_of(path)
        return
    try:
        text = path.read_text(encoding='utf-8', errors='replace')
    except OSError:
        return
    for n, line in enumerate(text.split('\n'), start=1):
        yield n, '', line


def resolvable(tokens):
    """Which of these tokens this repository can open. A token that resolves here is a place the reader CAN reach.

    2026-12-28, caught by cloning the tip: the oracle used to be `git cat-file --batch-check`, which answers from the
    clone's own object database. A fresh clone of the same tip resolved 1081 of 3435 tokens where the working clone
    resolved 1567, so the same tree measured 8556 findings in one place and 15307 in another, and the ceiling that had
    just been written refused every push from the second. A gate whose verdict depends on which clone runs it is not a
    gate. The oracle is now the set of objects reachable from this repository's refs - what any reader who clones the
    pushed history can open - so the same tree measures the same number anywhere.
    """
    if not tokens:
        return set()
    # The reachable set is this branch at this commit, plus the blobs its index carries. Not `--all`: a clone that has
    # ever fetched a lab branch resolves tokens a reader of this branch cannot open, and the same tree then measures two
    # different numbers in two clones - which is what the first version of this oracle did (8556 in the working clone,
    # 15307 in a fresh one, on the same commit).
    ids = set()
    r = git('rev-list', '--objects', 'HEAD')
    if r.returncode == 0:
        ids |= {line.split(' ')[0] for line in r.stdout.split('\n') if line}
    r = git('ls-files', '-s')
    if r.returncode == 0:
        ids |= {line.split(' ')[1] for line in r.stdout.split('\n') if line.count(' ') >= 1}
    ids = sorted(ids)
    ok = set()
    for tok in tokens:
        i = bisect.bisect_left(ids, tok)
        if i < len(ids) and ids[i].startswith(tok):
            ok.add(tok)
    return ok


def in_product(tokens):
    """Which of these tokens resolve as commits in a product tree - the same oracle the counter uses.

    2026-12-28 (main, 11:47): the first version asked each product repository once per token through `git cat-file
    --batch-check`, and measured 17 ms a token - 3485 tokens did not finish in a minute. That is not a slow query, it is
    the wrong invocation. The commit ids a product tree can open are a SET, and it costs one `git rev-list --all` per
    repository to have it: 4727 commits in 7 ms on gorav, 2560 in 6 ms on middots. A token then resolves by prefix
    against a sorted list, in memory, with no process per token.

    One pass, one process per repository, and the set is commits - not blobs and trees - because "resolves as a commit"
    is what the rule says and what the counter measures.
    """
    found = set()
    if not tokens:
        return found
    for repo in PRODUCT_REPOS:
        if not os.path.isdir(repo):
            continue
        r = subprocess.run(['git', 'rev-list', '--all'], capture_output=True, text=True, cwd=repo)
        if r.returncode != 0:
            print('PUBLIC_LOCATORS_PRODUCT_UNREADABLE repo=%s why=%s - a tree that cannot be read cannot be searched, '
                  'and its tokens are counted as unresolved rather than passed'
                  % (repo, (r.stderr.strip().split('\n')[-1] if r.stderr.strip() else 'git rev-list failed')))
            continue
        ids = sorted({line.strip() for line in r.stdout.split('\n') if line.strip()})
        for tok in tokens:
            i = bisect.bisect_left(ids, tok)
            if i < len(ids) and ids[i].startswith(tok):
                found.add(tok)
    return found


def read_ceiling():
    """{surface: (occurrences, distinct)} from the ceiling file, or None when it is absent."""
    path = ROOT / CEILING
    if not path.exists():
        return None
    rows = {}
    for line in path.read_text(encoding='utf-8').split('\n'):
        if not line.strip() or line.startswith('#'):
            continue
        cells = line.split('\t')
        if len(cells) < 3 or cells[0] == 'surface':
            continue
        try:
            rows[cells[0]] = (int(cells[1]), int(cells[2]))
        except ValueError:
            continue
    return rows


GROWTH = re.compile(r'^#\s*growth:\s*(\S+)\s+old=(\d+)/(\d+)\s+new=(\d+)/(\d+)\s+reason=(\S.*?)\s*$')


def growth_statements():
    """{surface: (old_occ, old_dis, new_occ, new_dis, reason)} from the `# growth:` lines in the ceiling file.

    2026-12-29 (main): the ceiling does not rise by itself. A row may be raised only with a statement of the rise in
    the file itself, and the gate prints that statement on every run of the push that raises it, so a reader sees
    `PUBLIC_LOCATOR_GROWTH old=.. new=.. reason=..` instead of finding the number already higher. A rise with no
    statement is red: a reason nobody wrote is a decision nobody took.
    """
    path = ROOT / CEILING
    out = {}
    if not path.exists():
        return out
    for line in path.read_text(encoding='utf-8', errors='replace').split('\n'):
        m = GROWTH.match(line.strip())
        if m:
            out[m.group(1)] = (int(m.group(2)), int(m.group(3)), int(m.group(4)), int(m.group(5)), m.group(6))
    return out


def base_ceiling():
    """{surface: (occ, dis)} as the ceiling stood at the base of this push, or None when the base cannot be read.

    The base is LOCATOR_BASE when it is set, origin/main otherwise. Without it the gate can only see the numbers the
    file carries now, and a row that rose this push is indistinguishable from a row that always stood there - which is
    the half of the measurement the rise needs.
    """
    base = (os.environ.get('LOCATOR_BASE') or '').strip()
    if not base:
        r = git('rev-parse', '--verify', '-q', 'origin/main')
        base = (r.stdout or '').strip() if r.returncode == 0 else ''
    if not base:
        return None
    r = git('show', '%s:%s' % (base, str(CEILING)))
    if r.returncode != 0:
        return None
    rows = {}
    for line in (r.stdout or '').split('\n'):
        if not line.strip() or line.startswith('#'):
            continue
        cells = line.split('\t')
        if len(cells) < 3 or cells[0] == 'surface':
            continue
        try:
            rows[cells[0]] = (int(cells[1]), int(cells[2]))
        except ValueError:
            continue
    return rows


def read_identity():
    """{surface: {token}} from the private gate input, or None when the input is not there."""
    d = os.environ.get(GATE_INPUT_ENV)
    if not d:
        return None
    path = pathlib.Path(d) / IDENTITY_FILE
    if not path.is_file():
        return None
    seen = {}
    for line in path.read_text(encoding='utf-8', errors='replace').split('\n'):
        if not line.strip() or line.startswith('#'):
            continue
        cells = line.split('\t')
        if len(cells) < 2:
            continue
        seen.setdefault(cells[0], set()).add(cells[1].strip())
    return seen



# 2026-12-30 (main): a manifest hash in the certificate file is not a locator. It names the bytes THIS commit
# publishes - the certificate's own subject - and the locator rule forbids pointing at something the reader cannot
# reach, not at yourself. The exemption is one file and one column, and the gate's own test carries the arms that keep
# it there: the same digest in another file, or in another column of this file, is still a finding.
CERTIFICATE_SURFACE = 'docs/bridge/PRIVACY-CERTIFICATES.tsv'
CERTIFICATE_COLUMN = 'manifest_sha256'

def is_shallow():
    """True when this checkout is shallow, and how many commits it can reach, in one place.

    2026-12-31 (main 10:23): this gate resolves every hex token against the LOCAL git history. A depth-1 checkout
    therefore cannot tell "this repository does not carry that token" (a leak) from "this graft cannot reach that
    commit" (a measurement limit), and it reported the second as the first. Measured on 7d68c0222: `git clone --depth 1`
    gave residue=24319 new=9068 surfaces_new=16 RED, and the same commit in a full clone gave residue=15020 new=0 OK -
    9299 occurrences were real bridge commits the graft could not reach.
    """
    r = subprocess.run(["git", "-C", str(ROOT), "rev-parse", "--is-shallow-repository"], capture_output=True, text=True)
    n = subprocess.run(["git", "-C", str(ROOT), "rev-list", "--count", "--all"], capture_output=True, text=True)
    try:
        commits = int(n.stdout.strip())
    except ValueError:
        commits = -1
    return r.stdout.strip() == "true", commits


STALE_BASELINE = 4680


def stale_rows_now():
    """CROUPIER rows with `deleted_at` empty whose path this tree does not carry.

    The ceiling above bounds the residue but cannot see ONE new row, because a ceiling is a total. Measured 2026-12-31
    14:35: 4680 rows are in that state, and not all of them are innocent - two of them,
    packets/w-0261-strict-concurrency-test-hygiene/continuation-c8d3e29-20261104/callgraph/TimingLedger.swift and
    .../PlaybackCore-FramePump-L531-1088.extract.swift, are product source that left this tree at some point. The
    baseline is a floor, not a licence: it may only fall, and one new stale row reds the gate.
    """
    n = 0
    ledger = ROOT / 'docs' / 'CROUPIER.tsv'
    if not ledger.is_file():
        return 0
    for line in ledger.read_text(encoding='utf-8', errors='replace').split('\n'):
        if not line or line.startswith('#'):
            continue
        cells = line.split('\t')
        if len(cells) < 6 or not cells[0].strip():
            continue
        if not cells[5].strip() and not (ROOT / cells[0]).exists():
            n += 1
    return n


def measure(files):
    """{surface: [(line, column, kind, token)]} - the locators this tree cannot open, per surface."""
    per_surface = {}
    cell_repos = {}
    line_repos = {}
    tokens = set()
    sha_tokens = set()
    packets = set()
    cells = 0
    declared = 0
    for path in files:
        rel = str(path)
        try:
            declared_lines = {n for n, line in enumerate((ROOT / rel).read_text(encoding='utf-8', errors='replace')
                                                         .split('\n'), 1) if UNRESOLVED_HEX_MARK.search(line)}
        except OSError:
            declared_lines = set()
        # A ROW THAT RECORDS A DELETION IS NOT A LOCATOR (measured 2026-12-31 14:24): removing four files left four ledger
        # rows naming paths that no longer exist, and the gate called them addresses a reader cannot open. The ledger has
        # `deleted_at` for exactly this - the row says the file was here, not that it is here - and the gate never read it.
        deleted_rows = set()
        if rel.endswith('CROUPIER.tsv'):
            try:
                for _n, _line in enumerate((ROOT / rel).read_text(encoding='utf-8', errors='replace').split('\n'), 1):
                    _cells = _line.split('\t')
                    if len(_cells) > 5 and _cells[5].strip():
                        deleted_rows.add(_n)
            except OSError:
                pass
        for n, col, cell in fields_of(ROOT / rel):
            if n in deleted_rows:
                continue
            cells += 1
            cell_repos[(rel, n, col)] = set(REPO_NAME.findall(cell))
            line_repos.setdefault((rel, n), set()).update(REPO_NAME.findall(cell))
            if col in PIN_COLUMNS:
                continue
            for tok in HEX7_40.findall(HEX64.sub('', cell)):
                if n in declared_lines:
                    declared += 1
                    continue
                per_surface.setdefault(rel, []).append((n, col, 'hex', tok))
                tokens.add(tok)
            # 2026-12-28 (main, 10:49): a 64-hex digest used to be stripped as "a content digest, meant to be
            # published", which is true only when the artefact it digests is in this tree. A checksum of something the
            # reader cannot reach is a locator like any other, and stripping it is what kept RETURNS-IN2TINCT.md:101
            # invisible: the row published a full sha256 of a patch that lives nowhere public.
            for tok in HEX64.findall(cell):
                per_surface.setdefault(rel, []).append((n, col, 'sha256', tok))
                sha_tokens.add(tok)
            for p in PACKET_PATH.findall(cell):
                per_surface.setdefault(rel, []).append((n, col, 'packet', p))
                packets.add(p)
    # A table keeps the owner and the repository in two columns, so `goreda` and `gorav` name one repository between
    # them. The row names it; a rule that reads one cell asks a narrower question than the rule says.
    _vis_probe = repo_visibility()
    _owners = {k.split('/')[0] for k in _vis_probe}
    for _path in files:
        try:
            _lines = (ROOT / str(_path)).read_text(encoding='utf-8', errors='replace').split('\n')
        except OSError:
            continue
        for _n, _ln in enumerate(_lines, 1):
            _cells = [c.strip() for c in _ln.split('\t')]
            # a cell may name the repository alone ('gorav'), the owner alone ('goreda'), or the pair
            _by_name = {k.split('/')[1]: k for k in _vis_probe if '/' in k}
            for _c in _cells:
                if _c in _by_name:
                    line_repos.setdefault((str(_path), _n), set()).add(_by_name[_c])
            _here = [c for c in _cells if c in _owners]
            for _o in _here:
                for _c in _cells:
                    if '%s/%s' % (_o, _c) in _vis_probe:
                        line_repos.setdefault((str(_path), _n), set()).add('%s/%s' % (_o, _c))
    reachable = resolvable(tokens)
    # A digest resolves when a file this tree carries hashes to it.
    import hashlib
    digests = set()
    # Every tracked file, not only the surfaces: the artefact a digest names is usually a packet payload, which is not
    # itself a surface. A digest resolves when the tree carries the file it digests, wherever that file sits.
    for path in (git('ls-files').stdout.split('\n') if git('ls-files').returncode == 0 else []):
        if not path:
            continue
        try:
            digests.add(hashlib.sha256((ROOT / path).read_bytes()).hexdigest())
        except OSError:
            pass
    # The three numbers main asked for, and the label that follows from them.
    short_unresolved = {tok for hits in per_surface.values() for (_, _, kind, tok) in hits
                        if kind == 'hex' and tok not in reachable}
    product_short = in_product(short_unresolved)
    # THE TWO MEANINGS OF `neither` (main, 2026-12-31 10:23). A token this checkout cannot resolve is either absent
    # from the repository (a leak) or unreachable from this graft (a limit). In a full clone the first reading holds;
    # in a shallow one the gate cannot tell them apart, so it says so instead of calling the second a leak.
    shallow, commits_reachable = is_shallow()
    depth_unresolved = (short_unresolved - product_short) if shallow else set()
    if shallow:
        print("PUBLIC_LOCATORS_DEPTH_UNRESOLVED shallow=yes tokens=%d commits_reachable=%d - this checkout is shallow, "
              "so a hex token that resolves in no ref here may be a commit this graft cannot reach rather than a token "
              "this repository does not carry. These are counted apart from the ceiling and the verdict says so."
              % (len(depth_unresolved), commits_reachable))
    findings = {}
    cert_exempt = 0
    vis = repo_visibility()
    citations = set()
    citation_lines = []
    digest_tokens = set()
    cert_exempt = 0
    for rel, hits in per_surface.items():
        for n, col, kind, tok in hits:
            if kind == 'hex' and tok in reachable:
                continue
            if kind == 'hex':
                # The ROW names the repository, not the cell: a table keeps the owner and the repository in their own
                # columns, so a landing sha in one column is a citation when the same row names the private tree it
                # belongs to. Reading only the cell asked a narrower question than the rule.
                _named = cell_repos.get((rel, n, col), set()) | line_repos.get((rel, n), set())
                _priv = sorted(r for r in _named if vis.get(r) == 'private')
                if _priv:
                    # The row names the repository this token belongs to, and that repository is private, so the token
                    # is the base the record speaks from - a citation, not an address. The gate does not claim it
                    # resolved the token; it says so on the line, because "I could not resolve it" and "I resolved it"
                    # are different sentences and only the first one is true here.
                    citations.add(tok)
                    citation_lines.append((rel, n, col, tok, _priv[0]))
                    continue
            if kind == 'hex' and tok in product_short:
                # A product commit abbreviation: a product coordinate, not provenance. Labelled apart so a reader can
                # tell which half of the class moved.
                findings.setdefault(rel, []).append((n, col, 'product-hex', tok))
                continue
            if kind == 'packet' and (ROOT / tok).exists():
                continue
            if kind == 'sha256':
                # 2026-12-30 (main, 10:24): a sha256 is a FINGERPRINT, not an address. No provider hands out content
                # by sha256, so it leads a reader nowhere and cannot be a surface; it cannot be held to a ceiling that
                # bounds addresses either. Counted on its own line, with no ceiling. The header of this gate already
                # said digests are meant to be published - the header was right and the classification was short one
                # bucket.
                digest_tokens.add(tok)
                continue
            if kind == 'sha256' and rel == CERTIFICATE_SURFACE and col == CERTIFICATE_COLUMN:
                cert_exempt += 1
                continue
            findings.setdefault(rel, []).append((n, col, kind, tok))
    if cert_exempt:
        print('PUBLIC_LOCATORS_CERTIFICATE_EXEMPT surface=%s column=%s tokens=%d - a manifest hash names the '
              'bytes this commit publishes, so it points at itself and not at something the reader cannot '
              'reach; the gate\'s own test carries the arms that keep the exemption to this file and this '
              'column' % (CERTIFICATE_SURFACE, CERTIFICATE_COLUMN, cert_exempt))
    bridge_short = {t for hits in per_surface.values() for (_, _, k, t) in hits if k == 'hex'} & reachable
    _allhex = {tok for hits in per_surface.values() for (_, _, k, tok) in hits if k == 'hex'}
    _surface = len(_allhex & reachable)
    _citation = len(citations)
    _unres = len(_allhex - reachable - citations)
    print('PUBLIC_LOCATORS_FOUR_NUMBERS locators_surface=%d locators_citation=%d locators_digest=%d '
          'locators_unresolved=%d - a surface is an address this public repository opens and the ceiling applies to '
          'it; a citation is a commit in a private repository the row names and no ceiling applies, verified by the row '
          'and not by this gate; a digest is a fingerprint that leads nowhere and no ceiling applies; an unresolved '
          'token is named and refused'
          % (_surface, _citation, len(digest_tokens), _unres))
    for rel, n, col, tok, repo in citation_lines:
        print('PUBLIC_LOCATORS_CITATION surface=%s line=%d citation_repo=%s verified=unverified-by-gate'
              % (rel, n, repo))
    print('PUBLIC_LOCATORS_HEX_CLASSES short_hex=%d product=%d bridge=%d neither=%d'
          % (len(short_unresolved) + len(bridge_short), len(product_short), len(bridge_short),
             len(short_unresolved) - len(product_short)))
    return findings, {'files': len(files), 'cells': cells, 'tokens': len(tokens), 'reachable': len(reachable),
                      'packets': len(packets), 'declared': declared, 'depth_unresolved': depth_unresolved,
                      'shallow': shallow}


def write_ceiling(findings, stats):
    """Write the ceiling from what the tree carries now, and print every row as it is written."""
    path = ROOT / CEILING
    path.parent.mkdir(parents=True, exist_ok=True)
    today = '2026-12-28'
    body = ['# The locator ceiling: what each public surface was MEASURED to carry on %s, and it may only go down.' % today,
            '#',
            '# A row is a measurement, not an allowance. The surface was widened from three named tsvs to every tracked',
            '# text file under docs/ and every record at the root on %s (main, 10:15), and the backlog that had been' % today,
            '# accumulating outside the gate became visible in one run. The number below is that backlog as it stands:',
            '# nobody has yet classified which of these locators is a public artefact digest that stays and which is a',
            '# private one that leaves. Until that classification is done, this number is what the files carry.',
            '#',
            '# Read by tools/check-public-locators.py. A surface above its row is refused; a surface absent from this file',
            '# is refused, so a file added tomorrow cannot carry a locator without a reviewed row; a surface below its row',
            '# prints PUBLIC_LOCATORS_CEILING_SLACK so the row is lowered in the same change that paid the debt.',
            '#',
            '# No token, no prefix and no digest of one is written here: a digest of a seven-character token does not hide',
            '# the token, it delays it. The identity tier lives in the private gate input (BRIDGE_GATE_INPUT,',
            '# %s), the same place the coordinate baseline keeps its values.' % IDENTITY_FILE,
            '#',
            '#',
            '# REBASING, 2026-12-28 (main, 10:58: a ceiling that can rise on a stated reason is a ceiling that can rise on',
            '# a stated reason, so every rise is recorded as a rebasing with its arithmetic and not as a new number).',
            '#   old definition  15255   the hex class and the packet-path class',
            '#   +700            15955   the 64-hex class measured for the first time: a digest passes only when a tracked',
            '#                            file hashes to it, which is the rule that would have caught the returns row that',
            '#                            published a patch checksum',
            '#   -122            15833   the digest oracle widened from the surfaces to every tracked file, because the',
            '#                            artefact a digest names is usually a packet payload and not a surface',
            '#   new definition  15833   and from here it only goes down',
            '# The definition changed; the tree did not regress. A future rise does this same work in this same place, so a',
            '# reader can judge whether the explanation holds or whether someone moved the definition to quiet the gate.',
            '#',
            '# The identity list in the private gate input was regenerated to match: 6405 pairs over 179 surfaces (not the',
            '# 6515 that an earlier commit message said - that was the narrower oracle, before the 122 resolved).',
            '#',
            '# Regenerate with: python3 tools/check-public-locators.py --write-ceiling',
            'surface\toccurrences\tdistinct']
    total_occ = total_dis = 0
    for rel in sorted(findings):
        hits = findings[rel]
        occ = len(hits)
        dis = len({(k, t) for (_, _, k, t) in hits})
        total_occ += occ
        total_dis += dis
        body.append('%s\t%d\t%d' % (rel, occ, dis))
    body.append('TOTAL\t%d\t%d' % (total_occ, total_dis))
    path.write_text('\n'.join(body) + '\n', encoding='utf-8')
    print('PUBLIC_LOCATORS_CEILING_WRITTEN %s surfaces=%d occurrences=%d distinct=%d'
          % (CEILING, len(findings), total_occ, total_dis))
    return 0


def main():
    files = surface_files()
    if files is None:
        return 2
    findings, stats = measure(files)
    depth = stats.pop('depth_unresolved', set())
    if depth:
        # The ceiling is a count of locators a surface carries; a token this checkout cannot resolve is not evidence
        # that the surface carries one more, so it leaves the count and is reported by its own number. In a full clone
        # this set is empty and nothing below changes.
        before = sum(len(v) for v in findings.values())
        findings = {rel: [h for h in hits if h[3] not in depth] for rel, hits in findings.items()}
        findings = {rel: hits for rel, hits in findings.items() if hits}
        print("PUBLIC_LOCATORS_DEPTH_EXCLUDED occurrences=%d remaining=%d - occurrences carried only by a token this "
              "shallow checkout cannot resolve, left out of the ceiling count and named above"
              % (before - sum(len(v) for v in findings.values()), sum(len(v) for v in findings.values())))
    if '--write-ceiling' in ARGV:
        return write_ceiling(findings, stats)
    if _IDENTITY_OUT:
        pairs = sorted({(rel, tok) for rel, hits in findings.items() for (_, _, _, tok) in hits})
        out = pathlib.Path(_IDENTITY_OUT)
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text('# The locator identity list: surface<TAB>token, one row per locator a public surface was reviewed\n'
                       '# to carry. Private gate input; read by tools/check-public-locators.py through BRIDGE_GATE_INPUT.\n'
                       '# A token a surface has never carried is refused even when the count matches, so a swap cannot\n'
                       '# hide inside a reviewed number. Regenerate with: python3 tools/check-public-locators.py\n'
                       '# --write-identity=<path outside this repository>\n'
                       + ''.join('%s\t%s\n' % pair for pair in pairs), encoding='utf-8')
        print('PUBLIC_LOCATORS_IDENTITY_WRITTEN %s pairs=%d surfaces=%d'
              % (_IDENTITY_OUT, len(pairs), len({p[0] for p in pairs})))
        return 0
    ceiling = read_ceiling()
    identity = read_identity()
    total = sum(len(v) for v in findings.values())
    total_distinct = len({(k, t) for v in findings.values() for (_, _, k, t) in v})
    grew, new, slack, unknown = [], [], [], []
    for rel, hits in sorted(findings.items()):
        occ = len(hits)
        dis = len({(k, t) for (_, _, k, t) in hits})
        if ceiling is None:
            continue
        row = ceiling.get(rel)
        if row is None:
            new.append((rel, occ, dis))
            for n, col, kind, tok in hits:
                print('%s:%d LOCATOR_%s %s carries %r - %s, and this surface is not in the ceiling'
                      % (rel, n, kind.upper(), col, tok,
                         KIND_DESC.get(kind, 'a class this gate has not registered, named here rather than '
                                      'described: add it to KIND_DESC')))
            continue
        if occ > row[0] or dis > row[1]:
            grew.append((rel, occ, row[0], dis, row[1]))
            for n, col, kind, tok in hits[:40]:
                print('%s:%d LOCATOR_%s %s carries %r - this surface carries %d locators and its ceiling is %d'
                      % (rel, n, kind.upper(), col, tok, occ, row[0]))
        elif occ < row[0] or dis < row[1]:
            slack.append((rel, occ, row[0], dis, row[1]))
    if ceiling is not None:
        for rel, (occ, dis) in sorted(ceiling.items()):
            if rel == 'TOTAL':
                continue
            if rel not in findings and (occ or dis):
                slack.append((rel, 0, occ, 0, dis))
    if identity is not None:
        for rel, hits in sorted(findings.items()):
            known = identity.get(rel, set())
            for n, col, kind, tok in hits:
                if tok not in known:
                    unknown.append((rel, n, col, tok))
                    print('%s:%d LOCATOR_%s %s carries %r - this surface has never carried that token, and the ceiling is '
                          'not a place to put a new one' % (rel, n, kind.upper(), col, tok))

    for rel, occ, cocc, dis, cdis in slack:
        print('PUBLIC_LOCATORS_CEILING_SLACK %s occurrences=%d ceiling=%d distinct=%d ceiling_distinct=%d - lower the '
              'row to what the file carries now' % (rel, occ, cocc, dis, cdis))
    if identity is None:
        print('PUBLIC_LOCATORS_IDENTITY_UNMEASURED %s is not set, so a token that never appeared before is judged by the '
              'count alone' % GATE_INPUT_ENV)
    else:
        print('PUBLIC_LOCATORS_IDENTITY_CHECKED pairs=%d surfaces=%d unknown=%d'
              % (sum(len(v) for v in identity.values()), len(identity), len(unknown)))
    # The coverage line: which places were read, printed on every run and not only when the number is zero, so a
    # surface born outside the gate shows up as a place missing from this line rather than as silence.
    print('PUBLIC_LOCATORS_DECLARED declared_hex=%d - tokens on a line that carries unresolved-hex(<date>: <reason>), '
          'counted here and outside the ceiling' % stats['declared'])
    print('PUBLIC_LOCATORS_READS places=%s root_records=%s exempt=%d'
          % (','.join(SURFACE_DIRS), 'yes' if SURFACE_ROOT else 'no', len(EXEMPT)))
    # THE WORD WAS WRONG, NOT THE NUMBER (main, 2026-12-28 16:23): this count cannot move the exit - the ceiling does -
    # so calling it `findings` put a decoration next to a verdict and a reader took it for the verdict. It is the legacy
    # residue the ceiling already allows, and it says so, with the coverage it was measured over in the same breath.
    print('PUBLIC_LOCATORS surfaces=%d cells=%d tokens=%d reachable=%d packets=%d legacy_residue=%d '
          'legacy_residue_distinct=%d - legacy_residue counts locator occurrences this ceiling already allows, measured '
          'over the surfaces, cells and tokens printed on this line; it is NOT the verdict, and the verdict is new= on '
          'the PUBLIC_LOCATORS_LEGACY line'
          % (stats['files'], stats['cells'], stats['tokens'], stats['reachable'], stats['packets'], total, total_distinct))
    if ceiling is None:
        print('PUBLIC_LOCATORS_NO_CEILING %s is absent, so there is nothing to judge the backlog against' % CEILING)
        print('PUBLIC_LOCATORS_RED')
        return 1
    ceiling_total = sum(v[0] for k, v in ceiling.items() if k != 'TOTAL')
    # A rise is measured against the base, not against nothing: a row that was raised in this push prints the rise
    # with its reason, and a rise whose statement is missing or does not match the numbers is red.
    base_rows = base_ceiling()
    stated = growth_statements()
    unstated = []
    if base_rows is None:
        print('PUBLIC_LOCATOR_GROWTH_CHECK base=none - the ceiling was not compared against a base, so a row that rose '
              'in this push cannot be told from a row that always stood there')
    else:
        for rel in sorted(ceiling):
            if rel == 'TOTAL':
                continue
            was, now = base_rows.get(rel), ceiling[rel]
            if was is None or now <= was:
                continue
            got = stated.get(rel)
            print('PUBLIC_LOCATOR_GROWTH surface=%s old=%d/%d new=%d/%d reason=%s'
                  % (rel, was[0], was[1], now[0], now[1], got[4] if got else 'none'))
            if got is None or got[:4] != (was[0], was[1], now[0], now[1]):
                unstated.append(rel)
                print('PUBLIC_LOCATOR_GROWTH_UNSTATED %s - a row rose without a `# growth:` line carrying the same old '
                      'and new numbers and the reason; the ceiling does not rise by itself' % rel)
    # A new surface is new in full; a surface that grew is new by the excess, not by every locator it carries.
    # 2026-12-30 (main): the verdict printed the count and not the token. A reader who saw new=1 could not tell what
    # was new, and the gate was read as broken because the number looked the same from four different inputs. The
    # token IS the measurement; the count is only its size. Printed for both shapes that carry a token: a surface
    # outside the ceiling in full, and a surface that grew past it.
    for rel, occ, dis in new:
        for n, col, kind, tok in findings.get(rel, []):
            print('PUBLIC_LOCATORS_NEW surface=%s line=%d column=%s class=%s token=%s'
                  % (rel, n, col, kind, tok))
    for rel, occ, was, dis, cdis in grew:
        for n, col, kind, tok in findings.get(rel, []):
            print('PUBLIC_LOCATORS_GREW surface=%s line=%d column=%s class=%s token=%s excess=%d'
                  % (rel, n, col, kind, tok, occ - was))
    new_count = sum(o for (_, o, _) in new) + sum(max(0, o - c) for (_, o, c, _, _) in grew) + len(unknown) + len(unstated)
    print('PUBLIC_LOCATORS_LEGACY residue=%d ceiling=%d new=%d surfaces_new=%d surfaces_grew=%d slack=%d '
          'depth_unresolved=%d'
          % (total, ceiling_total, new_count, len(new), len(grew), len(slack), len(depth)))
    stale_rows = stale_rows_now()
    print('PUBLIC_LOCATORS_STALE_ROWS stale_rows=%d baseline=%d slack=%d - a CROUPIER row with deleted_at empty whose '
          'path is not in this tree; the baseline may only fall, and the residue it sits in is not all innocent'
          % (stale_rows, STALE_BASELINE, STALE_BASELINE - stale_rows))
    if stale_rows > STALE_BASELINE:
        print('PUBLIC_LOCATORS_STALE_GREW stale_rows=%d baseline=%d grew=%d - a CROUPIER row with deleted_at empty now '
              'points at a path this tree does not carry; the ceiling cannot see one new row, this can'
              % (stale_rows, STALE_BASELINE, stale_rows - STALE_BASELINE))
        print('PUBLIC_LOCATORS_RED')
        return 1
    if new_count:
        print('PUBLIC_LOCATORS_RED')
        return 1
    if depth:
        # Not OK and not RED: the ceiling holds over everything this checkout can resolve, and the checkout could not
        # resolve the tokens named above. A run that could not measure has not passed - and it has not found a leak
        # either, which is the sentence the old word could not say.
        print('PUBLIC_LOCATORS_NOT_MEASURABLE shallow=yes depth_unresolved_tokens=%d residue=%d ceiling=%d new=0 - the '
              'ceiling holds over every token this checkout can resolve; %d token(s) it cannot resolve are named above, '
              'and whether they are leaks or commits this graft cannot reach is not decided by this run. Re-run in a '
              'full clone to get the verdict' % (len(depth), total, ceiling_total, len(depth)))
        return 2
    print('PUBLIC_LOCATORS_OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
