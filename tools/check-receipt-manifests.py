#!/usr/bin/env python3
"""A receipt belongs to a byte image, not to a card name.

Usage: tools/check-receipt-manifests.py [--changed] [file ...]

A receipt line is any line that records an outcome for a card: a RETURNS-* row, a DISPATCH.tsv row whose status
cell claims a dispatch, a placement, an acceptance or a return, or a queue row whose state cell says the same.
This gate refuses a receipt that does not name the sha256 of the PACKET_MANIFEST.tsv of the image it measured,
and it refuses a receipt whose digest is not one that packet's own MANIFEST.tsv has actually had - at the tree,
or at an earlier commit that touched that MANIFEST.tsv.

Why it exists (acceptance side, 2026-12-21 14:23): 1355 interval-walk was re-cut inside the hour after its
acceptance, and the acceptance only holds against the new bytes; unreadable-status was re-cut too but its bytes
did not move, so its acceptance stood unchanged. A line that names only the card cannot tell those two apart.
With the digest in the line, a re-cut is readable from the receipt itself: the image changed, or it did not.

Two modes:
  --changed   only the lines this working tree adds or changes, read from one diff against origin/main. This is
              how docs/bridge/precut.sh runs it, and the baseline does not apply: a cut that rewrites an old
              row's state cell to claim a new outcome is making a new claim and must name the image.
A DIGEST HAS A ROLE (2026-12-21). The gate used to read every 64-hex value after `sha256` as a claim about
the packet MANIFEST, so a desk row that also recorded the sha256 of a file it hashed was refused as if it had
named the wrong manifest - and the desk dodged that by truncating the file digest to sixteen hex and an
ellipsis. That weakened the evidence instead of fixing the gate. Each digest is now classified by the label
before it: a `MANIFEST`/`PACKET_MANIFEST` label makes it a manifest claim, a file label (`file`, `dosya`,
`blob`, `archive`, `zip`, `bundle`, `tar`, `candidate`, `slice`, `patch`, `N B,`) makes it a file digest, and a
bare `sha256=` stays a candidate claim. A file digest is never counted as a manifest claim unless its value is
the packet's own MANIFEST digest, so no verdict moves: the same rows pass, and a row that named only a file
digest is refused for the reason that is actually true - it names no MANIFEST at all.

  (default)   every receipt on the tree. The corpus that predates this gate is listed in
              docs/bridge/receipt-manifest-baseline.txt and counted as `baselined`. The baseline is keyed on the
              receipt line's own text, so an edit to a baselined row is a new claim and is refused: a new row
              cannot hide in an old file, and an old row cannot be re-worded into a new claim without its image.
"""
import argparse
import hashlib
import pathlib
import re
import os
import subprocess
import sys as _sys

_sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
import gatebase  # noqa: E402
import sys

ROOT = pathlib.Path(os.environ.get("RECEIPT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
SURFACES = ['RETURNS-1NS.md', 'RETURNS-IN2TINCT.md', 'docs/DISPATCH.tsv']
RECEIPTS = ['RETURNS-1NS.md', 'RETURNS-IN2TINCT.md']
QUEUES = ['QUEUE-1NS.md', 'QUEUE-IN2TINCT.md']
BASELINE = 'docs/bridge/receipt-manifest-baseline.txt'
_HAD = {}
_LANDING_I = None
DIGEST = re.compile(r'sha256[= ]\s*`?([0-9a-f]{64})`?')
LABELLED = re.compile(r'(?:PACKET_)?MANIFEST[^`|\t]{0,40}?sha256[= ]\s*`?[0-9a-f]{64}', re.I)
CLAIM = re.compile(r'dispatch|accept|returned|landed|placed|refused', re.I)
PACKET_IN_ROW = re.compile(r'`(packets/[^`]+)`')
MANIFEST_LABEL = re.compile(r'(?:packet_)?manifest', re.I)
FILE_LABEL = re.compile(r'(?:file|dosya|blob|archive|zip|bundle|tar|candidate|slice|patch|\d+\s*B,)', re.I)
LABEL_WINDOW = 45


def git(*args, text=True):
    p = subprocess.run(['git'] + list(args), cwd=str(ROOT), capture_output=True)
    if p.returncode != 0:
        return None
    return p.stdout.decode('utf-8', 'replace') if text else p.stdout


def digest_of(path):
    f = ROOT / path
    return hashlib.sha256(f.read_bytes()).hexdigest() if f.is_file() else None


def digests_this_packet_has_had(packet):
    """The sha256 of the packet's MANIFEST.tsv at the tree, plus every earlier version of it in history."""
    if packet in _HAD:
        return _HAD[packet]
    seen = set()
    now = digest_of(packet + '/MANIFEST.tsv')
    if now:
        seen.add(now)
    log = git('log', '--all', '--format=%H', '-n', '20', '--', packet + '/MANIFEST.tsv')
    for sha in (log or '').split():
        blob = git('show', '%s:%s/MANIFEST.tsv' % (sha, packet), text=False)
        if blob:
            seen.add(hashlib.sha256(blob).hexdigest())
    # A packet that was moved to a new stamp directory keeps its old manifests under the old path, and a receipt
    # that measured the old image names the old digest. Follow the card's MANIFEST.tsv wherever it has lived.
    card = packet.rstrip('/').split('/')[-1]
    moved = git('log', '--all', '--format=%H', '-n', '20', '--', 'packets/*/%s/MANIFEST.tsv' % card)
    for sha in (moved or '').split():
        for path in (git('ls-tree', '-r', '--name-only', sha, 'packets/') or '').split('\n'):
            if path.endswith('/%s/MANIFEST.tsv' % card):
                blob = git('show', '%s:%s' % (sha, path), text=False)
                if blob:
                    seen.add(hashlib.sha256(blob).hexdigest())
    _HAD[packet] = seen
    return seen


_STATUS_I = None


def dispatch_status_index():
    """The status column's index, read from the header rather than counted.

    It was found at index 6 while `landed_at` sat at 5. That column was removed on 2026-12-21 (rule 181), and a
    counted index would then have read `verdict_source` as the status: every DISPATCH receipt would have quietly
    stopped being a receipt, which is a smaller number, not a clean one.
    """
    global _STATUS_I
    if _STATUS_I is None:
        head = (ROOT / 'docs' / 'DISPATCH.tsv').read_text(encoding='utf-8').splitlines()[0].split('\t')
        _STATUS_I = head.index('status') if 'status' in head else 6
    return _STATUS_I


def dispatch_landing_index():
    """Rule 188: an image claim is a row whose landing_commit is filled. Read from the header, not counted."""
    global _LANDING_I
    if _LANDING_I is None:
        head = (ROOT / 'docs' / 'DISPATCH.tsv').read_text(encoding='utf-8').splitlines()[0].split('\t')
        _LANDING_I = head.index('landing_commit') if 'landing_commit' in head else -1
    return _LANDING_I


def card_of(path, line):
    if path == 'docs/DISPATCH.tsv':
        return line.split('\t')[0].strip()
    if path in RECEIPTS:
        cells = line.split('|')
        return cells[1].strip().strip('`').strip() if len(cells) > 1 else ''
    if path in QUEUES:
        cells = line.split(' | ')
        return cells[0].strip().strip('|').strip().strip('`').strip()
    return ''


def packets_for_row(path, line):
    """The packet directories a receipt row is about: a path in the row, or the card name it names."""
    named = PACKET_IN_ROW.findall(line)
    if named:
        return [n for n in named if (ROOT / n).is_dir()]
    card = card_of(path, line)
    if not card:
        return []
    return sorted(str(p.relative_to(ROOT)) for p in ROOT.glob('packets/*/' + card) if p.is_dir())


def is_receipt(path, line):
    if path in RECEIPTS:
        cells = line.split('|')
        return line.startswith('|') and len(cells) > 2 and not re.match(r'^\|[\s|:-]+\|?\s*$', line)
    if path == 'docs/DISPATCH.tsv':
        cells = line.split('\t')
        i = dispatch_status_index()
        j = dispatch_landing_index()
        # Rule 188 (main, 2026-12-23 03:24): this gate audits rows that carry an image claim, and an image claim
        # is a row with a landing_commit. A row that never landed has no image to name; its proof is rules 186
        # and 187, not this one. Without this, every melt-round row was read as a fresh claim and refused for
        # not naming a MANIFEST that never existed in its packet.
        if j < 0 or len(cells) <= j or not cells[j].strip():
            return False
        return len(cells) > i and bool(CLAIM.search(cells[i]))
    if path in QUEUES:
        if not line.startswith('|'):
            return False
        cells = line.split(' | ')
        state = cells[6] if len(cells) >= 7 else cells[-1]
        return bool(CLAIM.search(state))
    return False


def digest_roles(line):
    """[(digest, role)] with role manifest|file|unlabelled, read from the text just before each digest.

    A row can name two things at once: the packet MANIFEST it measured and a file it hashed. The gate is about
    the first. Reading every 64-hex value as a manifest claim is what refused the desk for writing a file's
    own digest, and the workaround for that - truncating the digest to sixteen hex - is worse than the bug.
    """
    out = []
    for m in DIGEST.finditer(line):
        pre = line[max(0, m.start() - LABEL_WINDOW):m.start()]
        if MANIFEST_LABEL.search(pre):
            role = 'manifest'
        elif FILE_LABEL.search(pre):
            role = 'file'
        else:
            role = 'unlabelled'
        out.append((m.group(1), role))
    return out


PRIVATE_REF = re.compile(r'return-evidence=ledger-([a-z0-9-]+)#(\d+)')
# The owner's privacy order (2026-12-25 01:14) took a packet's MANIFEST digest out of the public tree, and this
# gate asks every receipt for that digest. The order and the gate contradict each other, so the row says which
# it is: a digest withheld by that order carries this marker, and the gate accepts it as a RECORDED withholding
# rather than a missing one. It is not a silent pass: the caller prints a WITHHELD line and counts it, and a row
# that carries neither a digest nor this marker stays red.
WITHHELD = re.compile(r'digest withheld \(private packet\)')
from verdict_source import PRIVATE_SRC  # noqa: E402  (one shape for one field, shared with the round gate)


def private_evidence(line):
    """None when this row's private reference is allowed, else the problem. Rule 184, main 2026-12-22 21:45.

    The shortcut is for evidence that was deliberately moved out of the public tree, not for a row that could not be
    resolved. So it is accepted only when the row says so in a form the gate can hold it to: `packet=private` in the
    row, or a verdict_source of `private ledger <id>#<n>` together with the same `return-evidence=ledger-<id>#<n>` in
    the status. A private-looking string alone is not enough - that was the first version, and it stopped asking
    whether the packet was public at all.
    """
    m = PRIVATE_REF.search(line)
    if not m:
        return None
    if 'packet=private' in line:
        return None
    cells = line.split('\t')
    i = dispatch_status_index()
    status = cells[i] if len(cells) > i else ''
    src = cells[i + 1] if len(cells) > i + 1 else ''
    sid, n = m.group(1), m.group(2)
    sm = PRIVATE_SRC.match(src.strip())
    if not sm:
        return ('a private reference in the status needs the same reference in verdict_source as '
                '`private ledger %s#%s`, or `packet=private` in the row' % (sid, n))
    if sm.group(1) != sid:
        return 'private ledger id disagrees: status cites %s, verdict_source cites %s' % (sid, sm.group(1))
    if sm.group(2) != n:
        return 'private ledger line disagrees: status cites #%s, verdict_source cites #%s' % (n, sm.group(2))
    return None


def check_line(path, line):
    """([problems], packet_resolved)."""
    packets = packets_for_row(path, line)
    if packets and PRIVATE_REF.search(line):
        problem = private_evidence(line)
        return ([problem] if problem else []), True
    roles = digest_roles(line)
    every = [d for d, _ in roles]
    claims = [d for d, r in roles if r != 'file']
    files = [d for d, r in roles if r == 'file']
    if packets:
        allowed = set()
        for p in packets:
            allowed |= digests_this_packet_has_had(p)
        if not every:
            if WITHHELD.search(line):
                return [], True
            return ['no sha256 of the packet MANIFEST of the image it measured'], True
        if set(claims) & allowed:
            return [], True
        # a digest labelled as a file is only a manifest claim when its value is that manifest's own digest
        if set(files) & allowed:
            return [], True
        if not claims:
            return ['no sha256 of the packet MANIFEST of the image it measured (file digest(s) %s are not '
                    'manifest claims)' % ', '.join(f[:12] for f in files)], True
        return ['digest(s) %s name no MANIFEST.tsv of %s (that packet has had: %s)'
                % (', '.join(f[:12] for f in claims), ' or '.join(packets),
                   ', '.join(sorted(a[:12] for a in allowed)) or 'none on the tree')], True
    if not LABELLED.search(line):
        return ['no labelled MANIFEST sha256 (`MANIFEST sha256 <64hex>` or `PACKET_MANIFEST_OK rows=N sha256=<64hex>`)'], False
    return [], False


# 2026-12-25 (main): the comparison base, resolved once in --changed mode. A literal 'origin/main' here was a ref
# name the gate never resolved: with the base missing, "no receipt in this cut" was a consequence of not having looked.
BASE = 'origin/main'


def added_lines(paths):
    """(file, new-lineno, text) for every line this tree adds or changes on the surfaces."""
    out = []
    diffs = []
    # ONE diff, against origin/main, reading the WORKING TREE. It used to be three (origin/main...HEAD, HEAD,
    # --cached), which reported an edited row twice: once in its committed form and once as it now stands. The
    # committed form is not in the tree being pushed, so a row that could not pass was refused for text nobody
    # would ship, and a row fixed in the working tree stayed red for its own old self (2026-12-24).
    d = git(*('diff', '-U0', BASE, '--') + tuple(paths))
    if d:
        diffs.append(d)
    for d in diffs:
        cur = None
        n = 0
        for line in d.split('\n'):
            if line.startswith('+++ b/'):
                cur = line[6:]
            elif line.startswith('@@'):
                m = re.search(r'\+(\d+)', line)
                n = int(m.group(1)) if m else 0
            elif cur and line.startswith('+') and not line.startswith('+++'):
                out.append((cur, n, line[1:]))
                n += 1
    return out


def line_key(path, line):
    """A receipt's identity: the file plus its own text. An edited row is a different receipt."""
    return '%s:%s' % (path, hashlib.sha256(line.strip().encode('utf-8')).hexdigest()[:16])


_ORIGIN = None


def origin_dispatch():
    """(card, packet_commit) -> the row as origin/main has it, for the retired-column comparison below."""
    global _ORIGIN
    if _ORIGIN is None:
        _ORIGIN = {}
        text = git('show', BASE + ':docs/DISPATCH.tsv') or ''
        for ln in text.split('\n'):
            if not ln.strip():
                continue
            c = ln.split('\t')
            if c[0].strip() == 'card' or len(c) < 6:
                continue
            _ORIGIN[(c[0].strip(), c[3].strip())] = ln
    return _ORIGIN


def same_claim_without_retired(f, t, base):
    """True when a DISPATCH line differs from its origin/main row only by the retired `landed_at` cell.

    That column was removed on 2026-12-21 (rule 181), so every DISPATCH row's text moved, and this gate keys a
    receipt on its own text: `--changed` read 53 grandfathered rows as 53 new claims and refused every one of them
    for a digest they never had. A row that is its origin/main version with the retired cell dropped is the same
    claim, and it stays grandfathered only when that older text was in the baseline - the row cannot be reworded
    and keep the pass. Any other edit is a new claim and still needs the image's digest.
    """
    if f != 'docs/DISPATCH.tsv':
        return False
    c = t.split('\t')
    if len(c) < 6:
        return False
    old = origin_dispatch().get((c[0].strip(), c[3].strip()))
    if not old:
        return False
    o = old.split('\t')
    if len(o) < 7 or o[:5] + o[6:] != c:
        return False
    return line_key(f, old) in base


def dispatch_header(text=None):
    """The column names of docs/DISPATCH.tsv, for this tree or for origin/main's copy."""
    if text is None:
        text = (ROOT / 'docs' / 'DISPATCH.tsv').read_text(encoding='utf-8').splitlines()[0]
    return text.split('\t')


CLAIM_COLUMNS = ['card', 'lab', 'dispatched_at', 'packet_commit', 'superseded_packet_commit', 'status', 'verdict_source']


def claim_signature(cells, header):
    """The seven claim columns of a DISPATCH row, read by header name.

    By name, not by index: the file has grown twice tonight (five columns on 2026-12-22, then arms_present), and an
    index-counted signature would compare a status cell against a column that did not exist when the row was written.
    """
    out = []
    for k in CLAIM_COLUMNS:
        i = header.index(k) if k in header else None
        out.append(cells[i] if i is not None and i < len(cells) else '')
    return tuple(out)


_ORIGIN_HEAD = None


def origin_dispatch_header():
    global _ORIGIN_HEAD
    if _ORIGIN_HEAD is None:
        text = git('show', BASE + ':docs/DISPATCH.tsv') or ''
        _ORIGIN_HEAD = dispatch_header(text.splitlines()[0]) if text.splitlines() else dispatch_header()
    return _ORIGIN_HEAD


def same_claim_with_appended_columns(f, t, base):
    """True when a DISPATCH line differs from its origin/main row only by cells appended after the claim.

    2026-12-22: five columns (`return_kind`, `integrator`, `target_tree`, `landing_commit`, `verified_at`) were appended
    to docs/DISPATCH.tsv, and later `arms_present`, so every row's text moved. This gate keys a receipt on its own text,
    so it read the whole ledger as new claims and refused 395 pre-gate rows for a digest they never had - the same shape
    as the retired `landed_at` cell, one column over. A row whose seven claim columns are unchanged and which only gained
    trailing cells is the same claim: the appended cells carry no outcome (docs/feed/DISPATCH-COLUMNS.md says so, and a
    claim lives in status and verdict_source), so they cannot turn a row that was not a receipt into one. As with the
    retired cell, the older text still has to be in the baseline - a row cannot be reworded and keep the pass.
    """
    if f != 'docs/DISPATCH.tsv':
        return False
    c = t.split('\t')
    if len(c) < 8:
        return False
    old = origin_dispatch().get((c[0].strip(), c[3].strip()))
    if not old:
        return False
    o = old.split('\t')
    if claim_signature(o, origin_dispatch_header()) != claim_signature(c, dispatch_header()):
        return False
    # The baseline was written when a row was seven cells wide, so its key is the seven claim cells. Keying on the whole
    # origin line would stop matching the moment the file grew, which is the same positional assumption one layer down:
    # a row's identity is its claim, not the number of cells beside it.
    if line_key(f, old) in base:
        return True
    return line_key(f, '\t'.join(claim_signature(o, origin_dispatch_header()))) in base


def baseline():
    f = ROOT / BASELINE
    if not f.is_file():
        return set()
    return {l.strip() for l in f.read_text(encoding='utf-8').split('\n') if l.strip() and not l.startswith('#')}


# The scope sentence that travels with every count this gate prints. docs/bridge/precut.sh runs it with --changed
# and refuses the cut on a non-zero exit; nothing runs it at push time, so a whole-tree number is information.
SCOPE_SENTENCE = ('changed rows (cut-time: precut.sh refuses the cut on a non-zero exit); nothing runs this at push time'
                  if '--changed' in sys.argv[1:] else
                  'whole tree, shown for information - precut.sh runs the enforced set with --changed, and nothing '
                  'runs this at push time')


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--changed', action='store_true', help='only the lines this tree adds or changes')
    ap.add_argument('--emit-baseline', action='store_true',
                    help='print the baseline lines for the receipts this tree refuses, then exit 0')
    ap.add_argument('paths', nargs='*')
    a = ap.parse_args(argv[1:])
    if a.changed and a.paths:
        ap.error('give paths or --changed, not both')
    missing_paths = [x for x in a.paths if not (ROOT / x).is_file()]
    if missing_paths:
        # A surface that is not there is a bad argument, not a tree with no receipts. The legitimate work this must
        # not refuse: no path at all (the default surfaces) and a surface that exists and carries no receipt.
        for x in missing_paths:
            print('RECEIPT_MANIFEST_PATH_NOT_FOUND %s - the file named is not in the tree, so nothing was read' % x)
        return 1
    paths = a.paths or SURFACES
    base = baseline()
    if a.changed:
        # 2026-12-25 (main): --changed is base-shaped, so it goes through the resolver and refuses without one. A
        # base that does not resolve used to read as "no receipt in this cut", which is a green about nothing.
        global BASE
        try:
            BASE = gatebase.resolve()
        except gatebase.BaseUnresolved as exc:
            return gatebase.refuse("check-receipt-manifests.py", exc)
        candidates = [(f, n, t) for (f, n, t) in added_lines(paths) if f in paths]
        mode = 'changed'
    else:
        candidates = []
        for p in paths:
            f = ROOT / p
            if f.is_file():
                candidates += [(p, i + 1, l) for i, l in enumerate(f.read_text(encoding='utf-8').split('\n'))]
        mode = 'tree'
    receipts = [(f, n, t) for (f, n, t) in candidates if is_receipt(f, t)]
    if a.emit_baseline:
        keys = set()
        for f, n, t in receipts:
            problems, _ = check_line(f, t)
            if problems:
                keys.add(line_key(f, t))
        print('\n'.join(sorted(keys)))
        return 0
    fail = 0
    resolved = 0
    baselined = 0
    withheld = 0
    for f, n, t in receipts:
        if mode == 'tree' and line_key(f, t) in base:
            baselined += 1
            continue
        if mode == 'changed' and (same_claim_without_retired(f, t, base)
                                      or same_claim_with_appended_columns(f, t, base)):
            baselined += 1
            continue
        problems, has_packet = check_line(f, t)
        resolved += 1 if has_packet else 0
        if not problems and not digest_roles(t) and WITHHELD.search(t):
            withheld += 1
            print('RECEIPT_MANIFEST_WITHHELD %s:%d %s: digest withheld (private packet)' % (f, n, card_of(f, t)))
        if problems:
            fail += 1
            for pr in problems:
                print('RECEIPT_MANIFEST_FAIL %s:%d %s: %s' % (f, n, card_of(f, t), pr))
    if fail:
        print('RECEIPT_MANIFEST_RED mode=%s receipts=%d fail=%d packets_resolved=%d baselined=%d withheld=%d scope=%s'
              % (mode, len(receipts), fail, resolved, baselined, withheld, SCOPE_SENTENCE))
        return 1
    # 2026-12-25 (main): OK over a count of zero is a green about nothing. The word is the one the other gates
    # already use for this case - NOTHING, as in PACKET_NO_BASE_BYTES_NOTHING and RETURNS_ROW_SHAPE_NOTHING - and the
    # exit stays 0: an empty scope is not a failure, it is a statement that there was nothing to look at.
    if not receipts:
        print('RECEIPT_MANIFEST_NOTHING mode=%s receipts=0 (no receipt in scope) scope=%s' % (mode, SCOPE_SENTENCE))
        return 0
    print('RECEIPT_MANIFEST_OK mode=%s receipts=%d fail=0 packets_resolved=%d baselined=%d withheld=%d scope=%s'
          % (mode, len(receipts), resolved, baselined, withheld, SCOPE_SENTENCE))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
