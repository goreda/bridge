#!/usr/bin/env python3
"""A card patch may touch its own rows in the queue and returns files, and nobody else's.

Usage: tools/check-patch-queue-hunks.py <patch> [<patch> ...]

Why this exists (2026-12-21): the 0746 v4 cut carried a file-wide
`re.sub(r'sha256=[0-9a-f]{64}', ...)` and rewrote the manifest digest in eleven earlier queue rows, each
replaced by its own card's digest. The hunk shape said so before anything landed - 12 insertions / 11
deletions where an append is 1 insertion / 0 - but nothing read the shape, so the patch was applied and the
damage reached main. The digest gate in tools/check-queue-manifest-counts.py catches that damage after it
lands; this check catches the patch before it does.

The rule, as intent rather than a number:

  a queue or returns hunk may add a row, may correct its own row, and may drop the file's trailing blank
  line; any row line - added or deleted - that names a card other than the patch's own card is a failure.

So an append that tidies the file's last blank line (1+/1-) passes, a card correcting its own row (1+/1-)
passes, and the v4 shape (1+/1- on eleven foreign rows) fails with the foreign card named beside the patch's
own card. The patch's own cards are the card directories it carries under packets/<dia>/<card>/; a queue-only
patch (a restamp, a withdrawal) has none, so its own card is taken from the rows it adds.

A deliberate cross-card edit - withdrawing another card's row - is exactly the thing a human should look at,
so this exits 1 and says whose row it was rather than guessing an exemption.

THE PATCH'S OWN CARDS ARE A SET (2026-12-21). The 2243 verdict patch closed three cards in one delivery: it
carried no packet hunk and rewrote three queue rows. Its rows were also compacted - `|`card`|`packets/...`|`
with no spaces around the pipes - and the row patterns here required the spaced form, so nothing counted as
added, the own-card set came out empty, and all three deleted rows read as foreign. Both halves are fixed: the
row patterns accept either spacing, and the own-card set is read from packet hunks when the patch carries them
and otherwise from every row it adds, so a multi-card patch is judged against all of its cards. A single-card
patch reads exactly as it did before.

DELETIONS ARE COUNTED SEPARATELY (2026-12-21). This check reported one number, `foreign_rows`, so a patch that
deleted a row it should not have read like an ordinary append: the 1363 patch deleted rule 173 and its revision
line from DESK-RULES.md - cut from an older base that had neither - and nothing here looked. Now
`foreign_deleted_rows` counts deleted row lines that name another card, `deleted_rule_lines` counts deleted
`## <n>.` headings and `Revision <n>` lines, and both must be zero: a patch may add a rule, not remove one.
"""
import re
import sys

ROW = re.compile(r'^\| `([^`]+)`')
PACKET = re.compile(r'^[+-]{3} [ab]/(packets/[^/]+/([^/]+))/')
FILE = re.compile(r'^diff --git a/((?:QUEUE|RETURNS)-[^ ]+\.md) b/')
ADD = re.compile(r'^\+\|\s*`([^`]+)`\s*\|\s*`packets/[^`]+`')
DEL = re.compile(r'^-\|\s*`([^`]+)`\s*\|\s*`packets/[^`]+`')
# a returns row names a card, then the lab and the date - the same foreign-row rule applies to it
RET_ADD = re.compile(r'^\+\|\s*`([^`]+)`\s*\|\s*(?:1ns|in2)\s*\|\s*\d{4}-\d{2}-\d{2}\s*\|')
RET_DEL = re.compile(r'^-\|\s*`([^`]+)`\s*\|\s*(?:1ns|in2)\s*\|\s*\d{4}-\d{2}-\d{2}\s*\|')
TOUCHED = re.compile(r'^(\+\+\+|---) [ab]/((?:QUEUE|RETURNS)-[^ ]+\.md)$')
RULE_DEL = re.compile(r'^-## (\d+)\.')
# docs/DISPATCH.tsv is the same kind of ledger, and it was the blind spot: on 2026-12-24 a release patch rewrote 25
# DISPATCH rows of other cards, stripping their quoted evidence and their target_tree/integrator, and this check said
# nothing because it only read the queue and returns files. A DISPATCH row is a tab-separated line whose first cell is
# the card; the columns read here are status (5), integrator (8) and target_tree (9).
DISPATCH = 'docs/DISPATCH.tsv'
DISP_LINE = re.compile(r'^([+-])([^\t\s][^\t]*)\t')
DISP_COLS = {'status': 5, 'integrator': 8, 'target_tree': 9}
REV_DEL = re.compile(r'^-Revision (\d+)')


def parse(path):
    own = set()
    deleted_rules = []
    lines = open(path, encoding='utf-8', errors='replace').read().splitlines()
    added, deleted = [], []
    seen_files = set()
    cur = None
    disp_del, disp_add = {}, {}
    for ln in lines:
        if ln.startswith('+++ b/'):
            cur = ln[6:].strip()
        m = PACKET.match(ln)
        if m:
            own.add(m.group(2))
        if ADD.match(ln):
            added.append((ln[1:], ADD.match(ln).group(1)))
        elif DEL.match(ln):
            deleted.append((ln[1:], DEL.match(ln).group(1)))
        elif RET_ADD.match(ln):
            added.append((ln[1:], RET_ADD.match(ln).group(1)))
        elif RET_DEL.match(ln):
            deleted.append((ln[1:], RET_DEL.match(ln).group(1)))
        if RULE_DEL.match(ln) or REV_DEL.match(ln):
            deleted_rules.append(ln[1:].strip()[:70])
        if cur == DISPATCH:
            m = DISP_LINE.match(ln)
            if m and m.group(2).strip() and m.group(2) != 'card':
                (disp_add if m.group(1) == '+' else disp_del).setdefault(m.group(2), []).append(ln[1:])
        f = FILE.match(ln)
        if f:
            seen_files.add(f.group(1))
    if not own:
        own = {c for _, c in added}
    foreign = {}
    for text, card in added:
        if card not in own:
            foreign.setdefault(card, set()).add('added')
    for text, card in deleted:
        if card not in own:
            foreign.setdefault(card, set()).add('deleted')
    return own, seen_files, added, deleted, foreign, deleted_rules, disp_del, disp_add


def dispatch_findings(own, disp_del, disp_add):
    """(foreign_cards, stripped) for the DISPATCH hunks: whose rows, and what a surviving row lost."""
    foreign = set()
    stripped = []
    for card in set(disp_del) | set(disp_add):
        if own and card not in own:
            foreign.add(card)
        if card not in disp_del or card not in disp_add:
            continue
        def cells(text):
            return text.split('\t')
        before = cells(disp_del[card][0])
        after = cells(disp_add[card][0])
        for name, idx in DISP_COLS.items():
            b = before[idx].strip() if len(before) > idx else ''
            a = after[idx].strip() if len(after) > idx else ''
            if b and not a:
                stripped.append((card, name))
        b_status = before[DISP_COLS['status']] if len(before) > DISP_COLS['status'] else ''
        a_status = after[DISP_COLS['status']] if len(after) > DISP_COLS['status'] else ''
        if b_status.count('"') > a_status.count('"'):
            stripped.append((card, 'quoted evidence (%d -> %d quotes)'
                             % (b_status.count('"'), a_status.count('"'))))
    return foreign, stripped


def main(argv):
    # An argument this gate does not understand is refused, never interpreted (rule 17, main 2026-12-23 13:09):
    # this gate has no flags, so a -- argument is a caller's mistake and reading it as a path either fails with
    # a confusing message or, worse, scans a directory that does not exist and reports clean.
    _bad = [a for a in argv if a.startswith("--")]
    if _bad:
        print("BAD_ARG %s: this gate takes no flags and does not understand %s, so it did not run"
              % (__file__.rsplit("/", 1)[-1], ", ".join(_bad)))
        sys.exit(2)
    if not argv:
        print('usage: tools/check-patch-queue-hunks.py <patch> [<patch> ...]')
        return 2
    bad = 0
    totals = {'foreign_rows': 0, 'foreign_deleted': 0, 'deleted_rules': 0, 'dispatch_foreign': 0,
              'dispatch_stripped': 0}
    for path in argv:
        own, files, added, deleted, foreign, deleted_rules, disp_del, disp_add = parse(path)
        name = path.rsplit('/', 1)[-1]
        d_foreign, d_stripped = dispatch_findings(own, disp_del, disp_add)
        for card in sorted(d_foreign):
            print('QUEUE_HUNK_FOREIGN_DISPATCH %s: a DISPATCH row names card `%s`, the patch\'s own cards are `%s`'
                  % (name, card, ','.join(sorted(own)) or '-'))
            bad += 1
            totals['dispatch_foreign'] += 1
        for card, what in sorted(set(d_stripped)):
            print('QUEUE_HUNK_DISPATCH_STRIPPED %s: card `%s` loses its %s in this patch' % (name, card, what))
            bad += 1
            totals['dispatch_stripped'] += 1
        if not files and not d_foreign and not d_stripped:
            print('QUEUE_HUNK_NONE %s (no queue or returns hunk)' % name)
            continue
        print('QUEUE_HUNK_PATCH %s files=%s added_rows=%d deleted_rows=%d own_card=%s'
              % (name, ','.join(sorted(files)), len(added), len(deleted), ','.join(sorted(own)) or '-'))
        totals['foreign_rows'] += len(foreign)
        for card in sorted(foreign):
            kinds = '+'.join(k for k in ('added', 'deleted') if k in foreign[card])
            # singular for a one-card patch, so a single-card verdict reads exactly as it always did
            whose = 'card is' if len(own) == 1 else 'cards are'
            print('QUEUE_HUNK_FOREIGN %s: a %s row names card `%s`, the patch\'s own %s `%s`'
                  % (name, kinds, card, whose, ','.join(sorted(own)) or '-'))
            bad += 1
            if 'deleted' in foreign[card]:
                totals['foreign_deleted'] += 1
        for text in deleted_rules:
            print('QUEUE_HUNK_DELETED_RULE %s: the patch deletes `%s`, and a patch may add a rule, not remove one'
                  % (name, text))
            bad += 1
            totals['deleted_rules'] += 1
    print('QUEUE_HUNK_CHECK patches=%d foreign_rows=%d foreign_deleted_rows=%d deleted_rule_lines=%d '
          'dispatch_foreign=%d dispatch_stripped=%d'
          % (len(argv), totals['foreign_rows'], totals['foreign_deleted'], totals['deleted_rules'],
             totals['dispatch_foreign'], totals['dispatch_stripped']))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
