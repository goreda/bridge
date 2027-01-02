#!/usr/bin/env python3
"""The status cell is a closed vocabulary; anything else is a finding.

Why: a cell that holds free text cannot be filtered. Twice on 2026-12-25 a published status cell carried
something that should not have been published (a private return note, a seat's internal detail, an application
quote, a shortened digest, a peer timestamp). Cleaning the eight rows does not stop the ninth; a closed
vocabulary with a gate does.

Rules:
  - status must be one of CLOSED, or empty (read as `unrecorded`)
  - `superseded` is a closure and has to carry one: the reason cell quotes the commit's SUBJECT LINE (the identity:
    `git log --grep` resolves it, so no id and no side record is needed) and names a lever path - something that
    measures the card's acceptance. Missing either is SUPERSEDED_WITHOUT_LEVER. `superseded-unlevered` is the word for
    code in the tree with no lever: it passes and it is counted, because an open item must not wear a closure's word
  - a hex token in a published cell is a finding, with one narrow exemption: the rule exists to stop COMMIT IDS, and a
    token of eight digits is a date - `packets/dia-20261225-0801/x` is a path, not an id. The regex already requires a
    letter a-f, which is what separates `20261225` from `6d35bfefb`; the selftest pins both arms so a later edit
    cannot widen or narrow it by accident
  - `landed` requires a filled landing_commit; a landed verdict with an empty column is a finding, because the
    verdict is read from the column and the sentence is only a claim
  - the rows written before this contract are listed in tools/dispatch-verdict-baseline.txt; the list may only
    shrink. A row that still needs the exception is fine; a row that no longer needs it must leave the list, and
    a baseline left larger than the tree's need is its own finding.
  - `card_file` is not text (main, 2027-01-01 15:56). A cell that opens with a path and states a byte size and a
    line count makes a MEASURABLE claim, and it carries the queue ` @ <40-hex commit>` at its end: the gate reads
    the blob at that commit, computes its sha256, and compares its size and line count with the cell's. The first
    size/lines pair in the cell is the claim. Every queued row prints `card_file recomputed=... cell=...
    match=yes|no`, and a disagreement is a finding - a summary is never written into a cell, it is recomputed from
    the commit. A claim with no queue is CARD_FILE_NO_QUEUE, because numbers about bytes that nothing measures are
    a sentence. The one thing this gate will not do is pretend: when the path is not in this repository at all, the
    line says `match=n/a reason=path-not-in-this-repository` and the run counts it, so a fact this object set cannot
    read is named rather than assumed.
  - the object set is named on every summary line because a resolution is only a measurement when its scope is
    printed. 2027-01-02: goreda/instinct joined the default set. The four gorav card rows (G-063, G-065, G-066,
    G-067) state a size and a line count for a card filed in goreda/instinct, so without that clone in the set the
    only honest line they could get was `match=n/a`, which is what they printed as `card_file_na=4`.
  - a queued cell can fail to open for two different reasons, and they are not the same fact. If some tree in the
    object set carries the path at HEAD and the blob is still not at the queued commit, the QUEUE is wrong and the
    row is a finding (CARD_FILE_QUEUE_NO_BLOB). If no tree in the set carries the path at all, this object set
    cannot read the cell: the row prints `match=n/a reason=path-not-in-this-object-set` and is counted, not refused.
    A criterion that turns red on whichever clones a machine happens to have is a criterion about the machine.

Exit 0 clean, 1 findings, 2 could not read its input.
"""
import argparse, hashlib, os, pathlib, re, subprocess, sys
import verdict_source as vresolve  # noqa: E402  (tools/ is the script directory)
import row_width  # noqa: E402
import gate_line

# The day `superseded` started having to prove itself. A row closed before this is a population with a date on it.
SUPERSEDED_CUTOFF = '2026-12-29T11:14:00+03:00'

# 2026-12-30 (main): a returned row may carry ONE optional suffix, ` partial(<n>)`, immediately after the status
# word, so the count of open items sits where the reader is already looking. One form and no variants: the base
# word, a single space, `partial(`, digits, `)`. `returned` passes, `returned partial(5)` passes,
# `returned partial(abc)` and `returned partial(5) extra` do not - they are not a status, and a cell that is not a
# status must fail as one rather than be read for the word it starts with.
PARTIAL_SUFFIX = re.compile(r'^(\S+) partial\((\d+|unknown)\)$')


def split_status(cell):
    """(base word, partial count, 'unknown' or None). Only the one suffix form is recognised."""
    m = PARTIAL_SUFFIX.match(cell.strip())
    if m:
        return m.group(1), (m.group(2) if m.group(2) == 'unknown' else int(m.group(2)))
    return cell.strip(), None


# 2027-01-01 (main, 15:56): the card_file cell was TEXT - at 52b9e4603 its 8 non-empty cells were 4 carrying a path,
# a byte size and a line count TOGETHER, 1 carrying a path and a byte count, and 3 carrying only a path - and nothing
# read any of them. 8 is the count of non-empty cells; 4 is the count of cells making the measurable claim, and the
# two numbers are not the same number. The ledger looked structural and had no gate behind that column. The queue is the form
# that makes it structural: a path, the size and line count, and ` @ <40-hex commit>` at the end, so the gate can
# open the bytes at that commit and compare instead of trusting the sentence.
CARD_FILE_QUEUE = re.compile(r'\s+@\s+(\S+)\s*$')
CARD_FILE_PATH = re.compile(r'^([^\s,]+)')
CARD_FILE_PAIR = re.compile(r'([\d,]+)\s*B\b,\s*([\d,]+)\s*lines?\b')


def parse_card_file(cell):
    """What the cell claims, and what the gate is asked to open. One parser, four states:

    empty      nothing written; no claim and no queue.
    text       prose with no size-and-lines pair: a locator or a note, judged by the locator gate, not here.
    claim      a path, a size and a line count with NO queue: the numbers are a claim nothing measures.
    queued     the claim plus ` @ <commit>`: the gate recomputes it from the blob at that commit.
    queue-shape / queue-no-claim  a queue that cannot be opened (not a 40-hex id) or that has nothing to compare.
    """
    text = cell.strip()
    if not text:
        return {'state': 'empty', 'path': '', 'size': None, 'lines': None, 'commit': ''}
    m = CARD_FILE_PATH.match(text)
    path = m.group(1) if m else ''
    q = CARD_FILE_QUEUE.search(text)
    commit = q.group(1) if q else ''
    body = text[:q.start()] if q else text
    pair = CARD_FILE_PAIR.search(body)
    size = int(pair.group(1).replace(',', '')) if pair else None
    lines = int(pair.group(2).replace(',', '')) if pair else None
    if commit:
        if not re.fullmatch(r'[0-9a-f]{40}', commit):
            return {'state': 'queue-shape', 'path': path, 'size': size, 'lines': lines, 'commit': commit}
        if size is None or lines is None:
            return {'state': 'queue-no-claim', 'path': path, 'size': size, 'lines': lines, 'commit': commit}
        return {'state': 'queued', 'path': path, 'size': size, 'lines': lines, 'commit': commit}
    if size is not None and lines is not None:
        return {'state': 'claim', 'path': path, 'size': size, 'lines': lines, 'commit': ''}
    return {'state': 'text', 'path': path, 'size': None, 'lines': None, 'commit': ''}

# 2026-12-30 (main, 11:33): `cut` was a missing WORD, not a made-up value - a card that is cut and has no return yet
# had no state to stand in, so `unlanded` was used for it, which reads as "tried and did not land" and contradicted the
# row. `cut` says what is true: the packet exists and nothing has come back. `unlanded` narrows to "a return came back
# and did not land", and a row carrying it must be able to show the return it means.
NOT_SCANNED = (
    ("whether-a-verdict-source-sentence-is-true", "gap:opened:2027-01-02"),
    ("whether-an-acceptance-was-earned", "gap:opened:2027-01-02"),
    ("the-product-tree", "gap:opened:2027-01-02"),
    ("a-named-landing-commit-in-the-product-repository", "gap:opened:2027-01-02"),
)
# 2027-01-02 (main): a class this gate does not read carries an owner or a date, never neither.
NOT_SCANNED_OK = re.compile(r"^(owned-by:[A-Za-z0-9._-]+|gap:opened:\d{4}-\d{2}-\d{2})$")


def not_scanned_cells(items):
    """Render each unread class as name(owner-or-date), and name the ones that carry neither."""
    bad = [name for name, why in items if not NOT_SCANNED_OK.match(why)]
    return ["%s(%s)" % (name, why) for name, why in items], bad


CLOSED = {'cut', 'landed', 'not-landed', 'returned', 'unlanded', 'held', 'refused', 'blocked', 'parked', 'cleared',
          'unrecorded', 'withdrawn', 'superseded', 'not-a-card', 'retired', 'void',
          # 2026-12-29 (main): a dispatched packet that never became runnable is a state, not silence.
          'invalid-packet',
          # 2026-12-29 (main 11:14): `superseded` may only be used when the reason names the commit by its subject line
          # AND a lever - something that measures the card's acceptance. Code in the tree with no lever is not a
          # closure, it is an open item wearing a closure's word, so it gets its own word and its own count.
          'superseded-unlevered',
          # 2026-12-26 (main, 21:23): these are STATES, not findings. The acceptance column gained
          # accepted-pending-landing and derived-not-verified today, and a gate that reads a new state as an open
          # verdict turns today's correction into twenty false reds tomorrow - and a gate nobody reads.
          'accepted-pending-landing', 'derived-not-verified',
          # 2026-12-27 (the desk, main's proposal): a defect measured ABSENT at the tip, with no landing to
          # point at. It is a closed state and it is NOT a landing: the row carries the reading (tree, date,
          # file:line) and landing_verified stays unmeasured. Without this word such a row had to choose
          # between `landed`, which claims a landing nobody can name, and `not-landed`, which says work is
          # outstanding when nothing is.
          # 2027-01-02 (main, 03:54): a read-only review is a STATE, and none of the words available was true of it.
          # `not-landed` says work is still pending when nothing is pending; `measurement-only` was the desk's first try
          # and it was wrong, because a review that ran nothing is not a measurement of a run; and closing the row loses
          # what came back. `review-only` says the one true thing: the lab read, it returned no patch, and there is no
          # landing to wait for.
          'review-only',
          'absent-at-tip',
          # 2026-12-28 (the desk): a lab took the card and DECLINED it on the pinned base, with a measurement. Not
          # `refused` (a gate or reviewer), not `not-landed` (work outstanding when the work was shown not to be
          # needed), not `withdrawn` (nobody withdrew it). The desk counts this state every night.
          'declined-at-base',
          # 2026-12-28 (main's proposal, the desk's decision): the work is in the target tree and its landing is
          # witnessed, and NO build verdict exists for its bytes. Not `landed` (which must not read as "it works"),
          # not `unlanded` (the work is there). It owes a build, so dispatch-status.py must not treat it as terminal.
          'pushed-unbuilt',
          # 2026-12-28 (pushed by the croupier in 8d115226): a return arrived, was verified, and its bytes survive
          # nowhere. It is a state of the RETURN, not a reason attached to a retirement: the card is not retired for
          # being obsolete, it is unverifiable because the evidence is gone.
          'returned-bytes-lost-after-delivery',
          # 2027-01-02 (main's order, the desk's word): a return arrived, its sha was measured against the return's
          # own tested replay, and the card's acceptance line was met on the desk's own run - and it is not in the
          # product. `returned` alone reads as "something came back"; `not-landed` says work is outstanding when the
          # work is done. The word is `accepted-files-pending-landing`, born 2026-12-30 in
          # check-accepted-has-a-writer.py with three refusals: no landing_commit, a measurement in verdict_source,
          # and a dispatched_at. These four rows are its first use.
          'accepted-files-pending-landing',
          # 2027-01-02 (main, 04:12): the behaviour a return adds is already in the delivery tree, so there is nothing
          # to land. Not `landed` (nothing landed tonight), not `not-landed` (no work is outstanding), not
          # `already-present-at-tip` (that word is about a defect measured absent, this is about work measured done).
          # Third card tonight in this shape, which is why it is a word and not a note.
          'already-present-in-delivery-tree'}


# ONE MACHINE, TWO GATES (main, 2026-12-30 10:32). The locator gate decided the question and this gate applies the
# same answer: a sha in a PUBLIC repository is an address a reader can fetch, a sha in a PRIVATE repository is a
# citation a reader cannot - and what answers the security question is the TARGET's visibility, not the token's
# presence. The visibility file is the locator gate's, read here rather than copied, and the wording is that gate's.
VISIBILITY_FILE = pathlib.Path('docs/bridge/REPO-VISIBILITY.tsv')
REPO_NAME = re.compile(r'\b(goreda/[a-z0-9._-]+)\b')


def repo_visibility():
    out = {}
    if not VISIBILITY_FILE.exists():
        print('DISPATCH_VISIBILITY_MISSING %s - no repository visibility was read, so a sha outside this repository is '
              'unresolved rather than a citation' % VISIBILITY_FILE)
        return out
    for line in VISIBILITY_FILE.read_text(encoding='utf-8').split('\n'):
        if not line.strip() or line.lstrip().startswith('#'):
            continue
        cells = line.split('\t')
        if len(cells) >= 2:
            out[cells[0].strip()] = cells[1].strip()
    return out


def reachable_ids():
    r = subprocess.run(['git', 'rev-list', '--objects', 'HEAD'], capture_output=True, text=True)
    return {ln.split(' ')[0] for ln in r.stdout.split('\n') if ln} if r.returncode == 0 else set()

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dispatch', default='docs/DISPATCH.tsv')
    ap.add_argument('--baseline', default='tools/dispatch-verdict-baseline.txt')
    ap.add_argument('--prune-debt', action='store_true',
                    help='drop debt entries whose finding is gone, and print what was dropped')
    ap.add_argument('--tree-path', action='append', default=None,
                    help='a clone to resolve landing commits against; repeatable. Defaults to this repository '
                         'and $HOME/work/{middots,gorav,gor,instinct}. The object set is printed with the summary, because '
                         'a resolution is only a measurement when its object set is named.')
    a = ap.parse_args()
    try:
        lines = pathlib.Path(a.dispatch).read_text(encoding='utf-8').splitlines()
    except OSError as e:
        print('DISPATCH_VERDICT_NOTHING cannot read %s: %s' % (a.dispatch, e))
        return 2
    if not lines:
        print('DISPATCH_VERDICT_NOTHING %s is empty' % a.dispatch)
        return 2
    hdr = lines[0].split('\t')
    superseded_seen = {'superseded': 0, 'superseded-unlevered': 0, 'grandfathered': 0}
    try:
        ci, li = hdr.index('status'), hdr.index('landing_commit')
        vi = hdr.index('landing_verified') if 'landing_verified' in hdr else None
    except ValueError as e:
        print('DISPATCH_VERDICT_NOTHING the header has no such column (%s): %s' % (e, hdr))
        return 2
    # The baseline records each grandfathered row WITH the exact status text it carried when the contract was
    # written (card<TAB>sha256 of that text). A card alone would let any text at all pass, which is how a gate
    # stays green while the column is red: the positive control (plant a value, watch it go red) is what caught
    # that here on 2026-12-25, so the digest is part of the record, not an optimisation.
    base_path = pathlib.Path(a.baseline)
    baseline = {}
    if base_path.exists():
        for ln in base_path.read_text(encoding='utf-8').splitlines():
            if not ln.strip():
                continue
            card, _, digest = ln.partition('\t')
            baseline.setdefault(card, set()).add(digest.strip())
    # 2027-01-02: 'instinct' joins the default set. The four gorav cards live in goreda/instinct, so a card_file
    # queue that names one of their commits cannot be opened without that clone - and the only other line those
    # rows could print was match=n/a, which says the object set could not read them rather than measuring them.
    trees = a.tree_path or ['.'] + [os.path.join(os.path.expanduser('~'), 'work', d) for d in ('middots', 'gorav', 'gor', 'instinct')]
    def is_tree(d):
        # A clone carries .git/ as a directory; a linked worktree (git worktree add) carries .git as a FILE
        # that points at the main clone's gitdir. Dropping the worktree from the object set made the same
        # commit green in one tree and red in the other (2026-12-27: object_set=NONE inside a worktree, and
        # two rows reported unresolvable while their commits sat in the object store the whole time).
        if os.path.isdir(os.path.join(d, '.git')) or os.path.isdir(os.path.join(d, 'objects')):
            return True
        r = subprocess.run(['git', '-C', d, 'rev-parse', '--git-dir'], capture_output=True, text=True)
        return r.returncode == 0
    trees = [d for d in trees if is_tree(d)]
    def resolves(sha):
        if len(sha) != 40 or any(c not in '0123456789abcdef' for c in sha.lower()):
            return False
        for d in trees:
            r = subprocess.run(['git', '-C', d, 'cat-file', '-e', sha + '^{commit}'], capture_output=True, text=True)
            if r.returncode == 0:
                return True
        return False
    def blob_at(sha, path):
        """The bytes the queue names: the blob of `path` at `sha`, read out of the same object set `resolves` uses.

        None means this object set cannot show those bytes at that commit - either the commit is not here or the path
        is not in it. The caller decides which of the two is the row's fault, and says so in words on its line.
        """
        if len(sha) != 40 or any(c not in '0123456789abcdef' for c in sha.lower()):
            return None
        for d in trees:
            r = subprocess.run(['git', '-C', d, 'cat-file', '-p', '%s:%s' % (sha, path)], capture_output=True)
            if r.returncode == 0:
                return r.stdout
        return None

    def path_known(path):
        """Whether any tree in the object set carries this path at its HEAD.

        The question `blob_at` cannot answer on its own: a None means either the commit is not here or the path is
        not in it, and only the second is the row's fault. A path no tree carries is a fact this object set cannot
        read, so the row is counted as not measured rather than refused - a verdict that depends on which clones a
        machine has is a verdict about the machine.
        """
        for d in trees:
            r = subprocess.run(['git', '-C', d, 'cat-file', '-e', 'HEAD:%s' % path], capture_output=True)
            if r.returncode == 0:
                return True
        return False
    no_commit_debt, no_commit_seen = {}, set()
    debt_path = pathlib.Path('tools/landed-no-landing-ref-debt.txt')
    if debt_path.exists():
        for ln in debt_path.read_text(encoding='utf-8').split('\n'):
            if not ln.strip() or ln.startswith('#'):
                continue
            f = ln.split('\t')
            if len(f) < 2:
                continue
            no_commit_debt.setdefault(f[0].strip(), set()).add(f[1].strip())
    # CELL_DEBT: two classes cannot be fixed from inside this repository - a pin cell that carries a sentence
    # instead of a commit id (PIN_SHAPE) and a cell that carries a hex fragment in prose (CELL_HEX). They are
    # carried as debt, one line each: card, class, sha256 of the exact cell text, and the reason in words. The
    # digest is the record, not an optimisation: a card alone would let any text at all pass, and a reason alone
    # would let the same card pass with different text. Shrink-only - an entry whose finding is gone is printed as
    # stale and dropped with --prune-debt, and a finding that is not listed is a finding (main, 2026-12-30).
    cell_debt, cell_debt_seen = {}, set()
    cell_debt_path = pathlib.Path('tools/dispatch-cell-debt.txt')
    if cell_debt_path.exists():
        for ln in cell_debt_path.read_text(encoding='utf-8').split('\n'):
            if not ln.strip() or ln.startswith('#'):
                continue
            f = ln.split('\t')
            if len(f) < 3:
                continue
            cell_debt.setdefault((f[0].strip(), f[1].strip()), set()).add(f[2].strip())
    def debt_or_finding(path, n, card, cls, text, msg):
        dg = hashlib.sha256(text.encode()).hexdigest()
        if dg in cell_debt.get((card, cls), set()):
            cell_debt_seen.add((card, cls, dg))
            print('%s:%d %s_DEBT %s [debt] %s' % (path, n, cls, card, msg))
            return
        findings.append('%s:%d %s %s %s' % (path, n, cls, card, msg))
    landing_refs = {}
    clear_path = pathlib.Path('docs/bridge/CLEARANCE.tsv')
    if clear_path.exists():
        for ln in clear_path.read_text(encoding='utf-8').split('\n'):
            if not ln.strip() or ln.startswith('#') or ln.startswith('card\t'):
                continue
            c = ln.split('\t')
            if len(c) >= 2 and c[0].strip() and c[1].strip():
                landing_refs.setdefault(c[0].strip(), []).append(c[1].strip())
    # 2026-12-27 (main's red on in2-220/in2-221): a `yes` row means "the landing is visible in THIS repository", and
    # the check for it resolves a commit out of the local object store. A shallow clone (--depth) or an export without
    # .git cannot see those commits, so the same rows go red in one tree and green in another. That is the object set
    # failing, not the row: a gate that cannot see the object may not report the row as wrong. It says it could not
    # measure and leaves the verdict to a clone that can - the same contract the product's provider-link-gate uses
    # (exit 3 = could not measure, never green, never a red against the row).
    try:
        shallow = subprocess.run(['git', 'rev-parse', '--is-shallow-repository'], capture_output=True, text=True,
                                 timeout=20).stdout.strip() == 'true'
    except Exception:
        shallow = False
    # 2026-12-31: the paragraph above names two causes - a shallow clone and an export without .git - but only the
    # shallow one was measured. In an export `git rev-parse --is-shallow-repository` fails, so `shallow` stayed False
    # and every `yes` row whose ref lives in this repository fell through to LANDING_VERIFIED_UNRESOLVABLE: the same
    # dispatch file read findings=0 in a clone and DISPATCH_VERDICT_RED findings=3 from `git archive` (in2-220,
    # in2-221, implement-a-ledger-pin-that-does-not-resolve-is-red). The object set was the thing that could not
    # answer, so the run carries the reason word and exits 3 instead of reddening rows it never measured.
    own_history = True
    try:
        own_history = subprocess.run(['git', 'rev-parse', '--verify', '--quiet', 'HEAD'], capture_output=True,
                                     text=True, timeout=20).returncode == 0
    except Exception:
        own_history = False
    # blind names WHY this tree cannot answer: 'no-git-history' (an export, a tarball, a directory with no .git) or
    # 'shallow' (a --depth clone). Empty means the object set can answer and an unresolvable ref is the row's.
    blind = 'no-git-history' if not own_history else ('shallow' if shallow else '')
    findings, need, closed, unrecorded, short_rows = [], set(), 0, 0, 0
    cf_queued, cf_ok, cf_na = 0, 0, 0
    _cf_i = hdr.index('card_file') if 'card_file' in hdr else None
    VIS = repo_visibility()
    REACHABLE = sorted(reachable_ids())
    citations = 0
    unmeasured = []
    witnessed = 0
    unverified = 0
    for n, ln in enumerate(lines[1:], start=2):
        if not ln.strip():
            continue
        cells = ln.split('\t')
        short = row_width.check(a.dispatch, n, hdr, cells)
        if short:
            # 2026-12-31 (main): the width test moved into tools/row_width.py, because check-landed-claims.py reads the
            # same table and was silent on the same row. Two callers, one implementation: a structural invariant
            # checked in two places is caught earlier, where a fact written in two places only goes stale twice.
            findings.append(short)
            short_rows += 1
            continue
        card, landing = cells[0], cells[li].strip()
        status, _ = split_status(cells[ci])  # the count is read by tools/check-partial-return-is-counted.py
        verified = cells[vi].strip() if vi is not None and len(cells) > vi else ''
        # card_file (main, 2027-01-01 15:56): the column is judged by the bytes, not by the sentence. The queue is read
        # first, because the hex scan below must know that the token it is about to see is a PIN POSITION - the same
        # narrow mask the build cell's `run=` got - and a mask is only safe when the thing it hides is judged here.
        _cfq = {'state': 'empty', 'path': '', 'size': None, 'lines': None, 'commit': '', 'mask_at': None}
        if _cf_i is not None and len(cells) > _cf_i:
            _cfq = parse_card_file(cells[_cf_i])
            _q = CARD_FILE_QUEUE.search(cells[_cf_i].strip())
            if _q is not None and _cfq['state'] in ('queued', 'queue-shape', 'queue-no-claim'):
                _cfq['mask_at'] = _q.start()
            if _cfq['state'] == 'queue-shape':
                findings.append('%s:%d CARD_FILE_QUEUE_SHAPE %s card_file ends with @ %r, which is not a 40-hex commit '
                                'id: a queue is an address the gate opens, and a short id or a word cannot be opened'
                                % (a.dispatch, n, card, _cfq['commit'][:40]))
            elif _cfq['state'] == 'queue-no-claim':
                findings.append('%s:%d CARD_FILE_QUEUE_NO_CLAIM %s card_file queues %s and states no size and line '
                                'count to compare it with: the queue is a comparison, and a queue with nothing to '
                                'compare measures nothing'
                                % (a.dispatch, n, card, _cfq['commit'][:12]))
            elif _cfq['state'] == 'queued':
                cf_queued += 1
                _blob = blob_at(_cfq['commit'], _cfq['path'])
                if _blob is None and not path_known(_cfq['path']):
                    # 2027-01-02: the path is in no tree this gate was given. The row is not measured here, and the
                    # line says which scope could not read it, because the same row is measured on a machine that
                    # carries the clone (the four gorav cards in goreda/instinct are exactly this case).
                    cf_na += 1
                    print('card_file row=%d card=%s path=%s commit=%s recomputed=- cell=size=%d,lines=%d match=n/a '
                          'reason=path-not-in-this-object-set' % (n, card, _cfq['path'], _cfq['commit'],
                                                                  _cfq['size'], _cfq['lines']))
                elif _blob is None:
                    findings.append('%s:%d CARD_FILE_QUEUE_NO_BLOB %s card_file queues %s and %s is not in it: this '
                                    'object set carries that path at HEAD and not at that commit, so the queue names '
                                    'the wrong commit for the bytes the cell claims'
                                    % (a.dispatch, n, card, _cfq['commit'][:12], _cfq['path']))
                    print('card_file row=%d card=%s path=%s commit=%s recomputed=- cell=size=%d,lines=%d match=no '
                          'reason=no-blob-at-that-commit' % (n, card, _cfq['path'], _cfq['commit'], _cfq['size'],
                                                             _cfq['lines']))
                else:
                    _sha = hashlib.sha256(_blob).hexdigest()
                    _size, _lines = len(_blob), _blob.count(b'\n')
                    _match = (_size == _cfq['size'] and _lines == _cfq['lines'])
                    print('card_file row=%d card=%s path=%s commit=%s recomputed=size=%d,lines=%d,sha256=%s '
                          'cell=size=%d,lines=%d match=%s' % (n, card, _cfq['path'], _cfq['commit'], _size, _lines,
                                                              _sha, _cfq['size'], _cfq['lines'],
                                                              'yes' if _match else 'no'))
                    if _match:
                        cf_ok += 1
                    else:
                        findings.append('%s:%d CARD_FILE_QUEUE_MISMATCH %s card_file recomputed size=%d lines=%d at '
                                        '%s and the cell says size=%d lines=%d'
                                        % (a.dispatch, n, card, _size, _lines, _cfq['commit'][:12], _cfq['size'],
                                           _cfq['lines']))
            elif _cfq['state'] == 'claim':
                if pathlib.Path(_cfq['path']).exists():
                    findings.append('%s:%d CARD_FILE_NO_QUEUE %s card_file states %d B and %d lines for %s and carries '
                                    'no @ <commit>: numbers about bytes that nothing measures are a sentence'
                                    % (a.dispatch, n, card, _cfq['size'], _cfq['lines'], _cfq['path']))
                else:
                    cf_na += 1
                    print('card_file row=%d card=%s path=%s commit=- recomputed=- cell=size=%d,lines=%d match=n/a '
                          'reason=path-not-in-this-repository' % (n, card, _cfq['path'], _cfq['size'], _cfq['lines']))
        # every published cell except the Bridge pin columns is scanned for a hex fragment: twice tonight a
        # column was closed while another still carried one, and a check that watches one field watches nothing.
        pin_cols = {hdr.index(c) for c in ('card', 'packet_commit', 'superseded_packet_commit') if c in hdr}
        # 2027-01-01 (the desk, after main landed check-landed-built's coordinate rule): the `build` cell now carries a
        # run coordinate, because the sibling gate refuses a `green` that does not name the run it measured. Two gates
        # asking one cell for opposite things is not a wording problem: a `run=<ref>` is a PIN POSITION, the same way
        # packet_commit is, and it is masked here rather than the cell being rewritten to hide the coordinate. Prose
        # hex in the same cell is still refused - only the token immediately after `run=` is exempt.
        _build_i = hdr.index('build') if 'build' in hdr else None
        for j, cell in enumerate(cells):
            if j in pin_cols or j == li:
                # the landing column is judged below, where its repository visibility is known: a hex there is a
                # citation or an address, and a loop that refuses it first answers before the question is asked
                continue
            _scan = cell
            # 2027-01-01 (main's probe, after the exemption landed): the mask is a PIN POSITION and nothing wider.
            # Two ways it could hide a hex, and both are refused here: a hex anywhere else in the same cell is still
            # scanned, and a cell that does not make a green claim gets no mask at all - otherwise a row could put
            # `run=<hex>` in a build cell that asserts nothing and smuggle prose hex past the rule.
            if j == _build_i and cell.strip().startswith('green'):
                _scan = re.sub(r'(?<![0-9a-z])run=([0-9a-f]{7,40}|refs/\S+)', 'run=<pin>', _scan, count=1)
            # the card_file queue is the second PIN POSITION and no wider: only the queued token is masked, and only
            # when the parser above judged it. A hex anywhere else in the same cell is still scanned.
            if j == _cf_i and _cfq.get('mask_at') is not None:
                _scan = cell.strip()[:_cfq['mask_at']] + ' @ <pin>'
            if re.search(r'(?<![0-9a-f])(?=[0-9a-f]*[a-f])[0-9a-f]{8,}(?![0-9a-f])', _scan):
                debt_or_finding(a.dispatch, n, card, 'CELL_HEX', cell, '%s carries %r' % (hdr[j], cell[:50]))
                break
        # PIN_SHAPE: the two pin columns are exempt from CELL_HEX because a pin is meant to be a 40-hex commit id.
        # Exempt from one check is not exempt from every check: a cell there must be a full 40 or empty, because a
        # shortened id or a sentence in that column looks like a pin and proves nothing.
        for pk in ('packet_commit', 'superseded_packet_commit'):
            if pk in hdr:
                pv = cells[hdr.index(pk)].strip()
                if pv and not re.fullmatch(r'[0-9a-f]{40}', pv):
                    # A CELL MAY DECLARE WHAT ITS MESSAGE DOES NOT SAY (main, 2026-12-31 11:29): `packet=<40 hex>
                    # unnamed` keeps the full sha and records that the commit carries the packet while its message
                    # does not name the card. Two facts, one cell. Anything else here - a short id, a sentence, a
                    # sha with no word - stays a PIN_SHAPE finding, so the form is an addition and not a loosening.
                    # `no-packet:<reason>` is the same family for a card that has no directory under packets/ at
                    # all: a declared absence with a reason, not a malformed pin. A bare `no-packet:` with no reason
                    # is still a finding, because that is the blank cell wearing a word.
                    if pv.startswith('no-packet:') and pv[len('no-packet:'):].strip():
                        pass
                    elif not re.fullmatch(r'packet=[0-9a-f]{40} unnamed', pv):
                        debt_or_finding(a.dispatch, n, card, 'PIN_SHAPE', pv,
                                        '%s %r is not a 40-hex commit id' % (pk, pv[:60]))
        if re.search(r'[0-9a-f]{7,}', status):
            # a commit id pasted into the prose cell is the same leak as one in landing_commit, and the status
            # column is where the eight rows kept theirs after the landing column was cleaned
            findings.append('%s:%d STATUS_HEX %s the status cell carries a hex token %r'
                            % (a.dispatch, n, card, cells[ci][:50]))
        if landing:
            # A sha in a PUBLIC repository is an address: the table publishes addresses, and this one would be a
            # duplicate of the pin columns. A sha in a PRIVATE repository the row names by name is a CITATION and is
            # printed as one - the gate did not resolve it and does not claim it did.
            _row_repos = {r for cell in cells for r in REPO_NAME.findall(cell)}
            # the table keeps the owner and the repository in two columns, so the pair names one repository
            _by_name = {k.split('/')[1]: k for k in VIS if '/' in k}
            for _cell in cells:
                if _cell.strip() in _by_name:
                    _row_repos.add(_by_name[_cell.strip()])
            if 'integrator' in hdr and 'target_tree' in hdr:
                _o = cells[hdr.index('integrator')].strip()
                _t = cells[hdr.index('target_tree')].strip()
                if _o and _t:
                    _row_repos.add('%s/%s' % (_o, _t))
            _priv = sorted(r for r in _row_repos if VIS.get(r) == 'private')
            if _priv and not any(i.startswith(landing) for i in REACHABLE):
                citations += 1
                print('%s:%d CITATION %s landing_commit=%r citation_repo=%s verified=unverified-by-gate'
                      % (a.dispatch, n, card, landing[:12], _priv[0]))
            else:
                findings.append('%s:%d LANDING_SHA_PUBLISHED %s landing_commit carries %r'
                                % (a.dispatch, n, card, landing[:12]))
        if status == '':
            status = 'unrecorded'
        if status == 'unrecorded':
            # 2026-12-29 (main 14:02): count the WORD as well as the empty cell. Counting only empty cells made
            # this line print unrecorded=0 while 730 rows carried the word: `unrecorded` is in CLOSED, so such a
            # row falls through to `closed += 1` below and never reached the empty-cell counter. `unrecorded` is
            # a SUBSET of `closed`; rows = closed + open still holds.
            unrecorded += 1
        # 2026-12-26 (main, second pass): the check asks the CLAIM, not the status vocabulary. Keying it on which
        # status words are closed opens a new hole with every word added to the vocabulary - in2-222 was 'landed',
        # closed, and its verified-but-trace-less landing walked through green.
        # Three values, and the value says where the landing can be seen:
        #   yes        the landing is visible in THIS repository, so its ref must resolve here;
        #   recorded   the landing record is elsewhere (a clearance row's cleared_ref) and does not resolve here - a
        #              legitimate value, carried as debt with the ref NAMED so a reader sees "cannot be checked here"
        #              instead of reading "verified";
        #   unmeasured no record at all.
        if verified == 'yes':
            refs = [r for r in landing_refs.get(card, []) if resolves(r)]
            if not refs:
                if blind:
                    unmeasured.append('%s:%d LANDING_VERIFIED_NOT_MEASURABLE %s landing_verified=yes and no clearance '
                                      'ref resolves here, but this tree cannot answer (reason=%s): the commit is not in '
                                      'this object set, which is not the row being wrong' % (a.dispatch, n, card, blind))
                else:
                    findings.append('%s:%d LANDING_VERIFIED_UNRESOLVABLE %s landing_verified=yes but no clearance ref '
                                    'for this card resolves in this repository' % (a.dispatch, n, card))
        elif verified == 'recorded':
            refs = landing_refs.get(card, [])
            dg = hashlib.sha256(cells[ci].encode()).hexdigest()
            named = refs[-1] if refs else '-'
            if card in no_commit_debt and dg in no_commit_debt[card]:
                no_commit_seen.add(card)
                print('%s:%d LANDING_RECORDED_ELSEWHERE %s [debt] landing_verified=recorded, ref %s does not resolve '
                      'in this repository' % (a.dispatch, n, card, named))
            else:
                findings.append('%s:%d LANDING_RECORDED_UNLISTED %s landing_verified=recorded with ref %s and no debt '
                                'row naming it' % (a.dispatch, n, card, named))
        elif verified == 'witnessed':
            # 2026-12-27 (the desk, main's assignment): the THIRD record type. `yes` means a ref resolves here;
            # `recorded` means there is a record elsewhere and the debt file names it; `witnessed` means there is no
            # record to point at - a named lane measured the landing at a named time and the row carries that. It is
            # weaker than `recorded` on purpose and the count is printed apart from the landed count, so a reader can
            # see how many landings rest on someone's word rather than on a record.
            vs = cells[hdr.index('verdict_source')].strip() if 'verdict_source' in hdr else ''
            va = cells[hdr.index('verified_at')].strip() if 'verified_at' in hdr else ''
            witnessed += 1
            if not vs or not va:
                findings.append('%s:%d LANDING_WITNESS_UNNAMED %s landing_verified=witnessed requires the witness in '
                                'column verdict_source and its date in column verified_at, and this row has '
                                'verdict_source=%s verified_at=%s' % (a.dispatch, n, card, 'empty' if not vs else 'set',
                                                                      'empty' if not va else 'set'))
            if vs and va and not vresolve.resolve(vs, card, pathlib.Path('.'))[0]:
                # The witness cell is read by the one resolver the desk shares (tools/verdict_source.py): a witnessed
                # landing rests on a named lane and a named time, and the citation that names them has to resolve.
                findings.append('%s:%d LANDING_WITNESS_UNRESOLVED %s the witness cell does not resolve: %s'
                                % (a.dispatch, n, card, vresolve.resolve(vs, card, pathlib.Path('.'))[1]))
            if card in no_commit_debt:
                findings.append('%s:%d LANDING_WITNESS_HAS_DEBT %s landing_verified=witnessed and a debt row names a '
                                'ref: a witnessed landing has no ref to name' % (a.dispatch, n, card))
        elif verified == 'unmeasured':
            # No record at all. This is the counted state, not a finding: the summary prints the count so a reader
            # sees how many rows carry it, and flooding the findings with one line per row would make the gate red
            # about the majority of the table instead of about the claim that lies (2026-12-26).
            unverified += 1
        if status in ('superseded', 'superseded-unlevered'):
            superseded_seen[status] += 1
            cleared = cells[hdr.index('cleared_at')].strip() if 'cleared_at' in hdr else ''
            # The rule starts now (main, 2026-12-29 11:14). A row closed before it is counted and printed, not failed:
            # punishing rows written under the old contract is how a gate teaches people to ignore it.
            if status == 'superseded' and (not cleared or cleared < SUPERSEDED_CUTOFF):
                superseded_seen['grandfathered'] += 1
            elif status == 'superseded':
                reason = cells[hdr.index('verdict_source')].strip() if 'verdict_source' in hdr else ''
                subject = re.search(r"['\"]([^'\"]{12,})['\"]", reason)
                lever = re.search(r"[\w./-]+\.(py|sh|md|tsv|txt)\b", reason)
                if not (subject and lever):
                    findings.append('%s:%d SUPERSEDED_WITHOUT_LEVER %s status=superseded and its reason names %s: '
                                    'superseded says the code is in the tree AND something measures the card, so the '
                                    'reason carries the commit SUBJECT LINE in quotes and a lever path. The subject is '
                                    'the identity - git log --grep finds it - so no id and no side record is needed. '
                                    'Without a lever say superseded-unlevered and leave the row open'
                                    % (a.dispatch, n, card,
                                       'no quoted subject' if not subject else 'no lever path'))
        if status not in CLOSED:
            need.add(card)
            digest = hashlib.sha256(cells[ci].encode()).hexdigest()
            if card not in baseline:
                findings.append('%s:%d VERDICT_OPEN %s status=%r' % (a.dispatch, n, card, cells[ci][:60]))
            elif digest not in baseline[card]:
                findings.append('%s:%d STATUS_CHANGED %s the grandfathered text is not the text it carried (%r)'
                                % (a.dispatch, n, card, cells[ci][:60]))
            continue
        closed += 1
        if status == 'landed' and verified == 'unmeasured':
            # 2026-12-25: a landed row whose landing no authorized check recorded keeps its status and says so.
            # It is printed on every run and counted, and it is not a finding: the alternative is a `yes` nobody
            # measured, which is the defect the landing column exists to prevent.
            unverified += 1
            print('%s:%d LANDED_UNVERIFIED %s verdict landed, landing_verified=unmeasured'
                  % (a.dispatch, n, card))
        # 2027-01-02 (main, 04:02 +03): a filled landing_state with an empty landing_commit is a row that
        # contradicts itself. DISPATCH-COLUMNS.md:352 defines the cell as a STATE - `landed-main` means "the commit
        # exists and origin/main carries it" - so with no commit the cell asserts something nobody named. Two
        # illnesses look identical here and only a product scan tells them apart: a card that never landed (empty
        # the cell) and a card that landed with its commit cell lost (the state is true, the commit is missing).
        # The scan of 2027-01-02 04:06 +03 answered `landed_main=0` over 28 open rows, so the 22 rows that carried
        # the state were cleared and this rule keeps it from coming back.
        _lstate = cells[hdr.index('landing_state')].strip() if 'landing_state' in hdr else ''
        _lcommit = cells[hdr.index('landing_commit')].strip() if 'landing_commit' in hdr else ''
        if _lstate and not _lcommit:
            debt_or_finding(a.dispatch, n, card, 'LANDING_STATE_NO_COMMIT', _lstate,
                            '%s carries landing_state=%r with an empty landing_commit' % (card, _lstate))
        elif status == 'landed' and verified not in ('yes', 'recorded', 'witnessed'):
            findings.append('%s:%d LANDED_NOT_VERIFIED %s verdict landed but landing_verified=%r'
                            % (a.dispatch, n, card, verified))
        # 2026-12-26 (main): landing_verified=yes and an empty landing_commit may not share a row. A verified cell
        # with nothing to verify reads green on the return path and sends the next reader looking for a landing that
        # the row never named; the row is written when the commit is known, and until then it is not written.
        # The rule starts today, so the rows written before it are carried in a shrink-only debt list, keyed by card
        # and the digest of the status text it carried: a card alone would let the same card's text change and stay
        # covered. A row not in the list is a finding; a list row whose finding is gone is reported so the list has
        # to shrink rather than quietly outlive its need.
        # resolution is not asked of the published cell any more: the sha is not published, so this gate cannot
        # resolve it. It asks landing_verified, which the seat fills from its own resolution in the product
        # repository, and it refuses a published sha outright (LANDING_SHA_PUBLISHED above).
    # The notes file is published next to the table and carries the reasons the vocabulary removed. It is the same
    # surface as the table, so the same CELL_HEX question is asked of it: a file that is published but not scanned is
    # the blind spot that blinded check-public-surface earlier tonight.
    notes = pathlib.Path(a.dispatch).parent / 'DISPATCH-NOTES.tsv'
    if notes.exists():
        for ln_no, ln in enumerate(notes.read_text(encoding='utf-8').split('\n'), start=1):
            if not ln.strip() or ln.startswith('#'):
                continue
            # The first three lines are the header, and the header is where the notes say which commit they were read
            # from. That is the one place in this file where a commit id is the point of the line, so the exemption is
            # narrow and named: three lines, not the file.
            if ln_no <= 3:
                continue
            for cell in ln.split('\t'):
                if re.search(r'(?<![0-9a-f])(?=[0-9a-f]*[a-f])[0-9a-f]{8,}(?![0-9a-f])', cell):
                    debt_or_finding(notes.name, ln_no, notes.name, 'CELL_HEX', cell, 'notes cell carries %r' % cell[:60])
                    break
    stale = sorted(set(no_commit_debt) - no_commit_seen)
    for card in stale:
        print('LANDED_NO_LANDING_REF_DEBT_STALE %s the row now points at a landing record, so the debt entry has to '
              'leave the file' % card)
    if stale and a.prune_debt:
        # A list that only prints its stale rows grows by reading: the entry is still there on the next run and the
        # next reader counts it. --prune-debt is the step that drops them, and it prints each drop so the removal is
        # as visible as the addition was (main, 2026-12-26 11:41).
        kept = [ln for ln in debt_path.read_text(encoding='utf-8').split('\n')
                if ln.startswith('#') or not ln.strip() or ln.partition('\t')[0].strip() not in stale]
        debt_path.write_text("\n".join(kept).rstrip("\n") + "\n", encoding='utf-8')
        for card in stale:
            print('LANDED_NO_LANDING_REF_DEBT_DROPPED %s' % card)
    cell_stale = sorted({(c, cl) for (c, cl) in cell_debt if not any(
        (c, cl, dg) in cell_debt_seen for dg in cell_debt[(c, cl)])})
    for card, cl in cell_stale:
        print('DISPATCH_CELL_DEBT_STALE %s %s the finding is gone, so the entry has to leave the file' % (card, cl))
    if cell_stale and a.prune_debt:
        drop = set(cell_stale)
        kept = [ln for ln in cell_debt_path.read_text(encoding='utf-8').split('\n')
                if ln.startswith('#') or not ln.strip()
                or (ln.split('\t')[0].strip(), ln.split('\t')[1].strip()) not in drop]
        cell_debt_path.write_text("\n".join(kept).rstrip("\n") + "\n", encoding='utf-8')
        for card, cl in cell_stale:
            print('DISPATCH_CELL_DEBT_DROPPED %s %s' % (card, cl))
    for card in sorted(set(baseline) - need):
        findings.append('%s BASELINE_STALE %s the row no longer needs the exception' % (a.baseline, card))
    for m in unmeasured:
        print(m)
    for f in findings:
        print(f)
    print('DISPATCH_VERDICT rows=%d closed=%d unrecorded=%d open=%d grandfathered=%d baseline=%d findings=%d row_short=%d witnessed=%d superseded=%d superseded_unlevered=%d superseded_grandfathered=%d cell_debt=%d card_file_queued=%d card_file_ok=%d card_file_na=%d object_set=%s'
          % (len([l for l in lines[1:] if l.strip()]), closed, unrecorded, len(need), len(need & set(baseline)), len(baseline), len(findings), short_rows, witnessed,
             superseded_seen['superseded'], superseded_seen['superseded-unlevered'], superseded_seen['grandfathered'], len(cell_debt_seen),
             cf_queued, cf_ok, cf_na,
             ','.join(os.path.basename(os.path.abspath(d)) or d for d in trees) or 'NONE') + ' own_history=%s' % ('yes' if own_history else 'no'))
    # 2026-12-25 (main): bare pass token; the row count and the finding count go on the verdict line.
    # 2026-12-27: one verdict token per run. A run that could not measure may not also print OK - the two would be
    # read as the same result by whoever greps the last line.
    nrows = len([l for l in lines[1:] if l.strip()])
    if findings:
        print('DISPATCH_VERDICT_RED rows=%d findings=%d row_short=%d' % (nrows, len(findings), short_rows))
        return 1
    if unmeasured:
        # The hint has to name the repair for the reason that fired: --unshallow does nothing for a tree with no .git.
        hint = ('run this in a clone that carries the history: an export without .git cannot answer the question'
                if blind == 'no-git-history' else
                'fetch the history (git fetch --unshallow) and run again; this object set cannot answer the question')
        print('DISPATCH_VERDICT_NOT_MEASURABLE rows=%d findings=0 unmeasured=%d reason=%s - %s'
              % (nrows, len(unmeasured), blind or 'mixed', hint))
        return 3
    # 2026-12-31 (main): `measured=` reads as rows JUDGED, and on this file most rows carry no status claim for the
    # gate to check - 646 of 1093 read `unrecorded`. So the line says both numbers with their own names: rows read,
    # and the ones that carried a claim to judge. A green over 1093 with 447 judged is a correct green; the old word
    # invited the reading that all 1093 had been judged.
    if nrows:
        # 2027-01-02 (main): `judged=` says rows were looked at, not that they were clean, and the difference cost us four
        # times in one night. So the verdict line names the classes this gate read and the classes it does not - and an
        # unread class carries either the gate that reads it or the date its gap was opened, because an ownerless,
        # undated 'not scanned' is exactly what we paid for four times tonight.
        _cells, _bad = not_scanned_cells(NOT_SCANNED)
        if _bad:
            print('DISPATCH_VERDICT_RED rows=%d findings=%d row_short=%d unowned_not_scanned=%s - a class this gate does '
                  'not read must name the gate that reads it (owned-by:<gate>) or the date its gap was opened '
                  '(gap:opened:<date>)' % (nrows, len(findings), short_rows, ','.join(_bad)))
            return 1
        print('DISPATCH_VERDICT_OK rows=%d judged=%d findings=0 ref=%s scanned=%s not_scanned=%s'
              % (nrows, nrows - unrecorded, gate_line.ref(),
                 'status-vocabulary,acceptance-vocabulary,cell-hex,citations,card-file,landing-claim,row-width',
                 ','.join(_cells)))
    else:
        print(gate_line.nothing('DISPATCH_VERDICT', 'no dispatch rows in scope'))
    return 0

if __name__ == '__main__':
    sys.exit(main())
