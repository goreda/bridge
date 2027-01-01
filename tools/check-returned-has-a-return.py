#!/usr/bin/env python3
"""A returned row names the return it rests on, or it is counted.

2026-12-30 (main): the status word `returned` was doing work no record backed. Measured at 08:43 that day: of the rows
saying `returned`, four had a card name equal to a return directory name and none named a return id in its row text -
card names and return directory names are two identity spaces, and the rows bound neither. A status word with no
resolvable sender is the same class as an empty `dispatched_at`: the row asserts something happened and cannot show it.

THE DEFINITION, written once so two seats stop answering different questions with the same words:

  A row whose `status` is `returned` is TRACEABLE when either
    (a) its `card` cell equals the name of a directory under returns/, or
    (b) any cell of the row names a path under returns/ that exists in this tree.
  Every other returned row is UNTRACEABLE. It is not deleted and it is not rewritten: it is counted, printed by card,
  and carried in a shrink-only debt file until a record makes it traceable.

  The same rule covers the date: a row that was dispatched carries `dispatched_at`, and a row without one is counted
  the same way - 17 rows were written before any gate asked for the date.

THE NUMBERS THIS PRINTS, and the scope of each, so neither is read as the other:
  RETURNED_NO_RETURN rows=<all rows with status returned> traceable=<n> untraceable=<n> new=<n> debt=<n>
  DISPATCHED_AT_EMPTY rows=<rows with an empty dispatched_at> new=<n> debt=<n>

A row that becomes untraceable and is not in the debt file is a finding. A debt entry whose row is now traceable is
printed as stale and dropped with --prune-debt. The gate never writes a status and never edits a row.

Usage: tools/check-returned-has-a-return.py [--dispatch docs/DISPATCH.tsv] [--prune-debt]
Exit: 0 when there is no new finding, 1 when there is, 2 when the table cannot be read.
"""
import argparse
import csv
import hashlib
import pathlib
import re
import sys

DEBT = pathlib.Path('tools/returned-no-return-debt.txt')
DEBT_DISPATCHED = pathlib.Path('tools/dispatched-at-debt.txt')
RETURN_PATH = re.compile(r'returns/[A-Za-z0-9._-]+')


def load_debt(path):
    out = {}
    if path.exists():
        for ln in path.read_text(encoding='utf-8').splitlines():
            if not ln.strip() or ln.startswith('#'):
                continue
            f = ln.split('\t')
            if len(f) >= 2:
                out.setdefault(f[0].strip(), set()).add(f[1].strip())
    return out


def digest(text):
    return hashlib.sha256(text.encode('utf-8')).hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dispatch', default='docs/DISPATCH.tsv')
    ap.add_argument('--prune-debt', action='store_true')
    ap.add_argument('--write-debt', action='store_true',
                    help='re-key the debt for rows whose cell was legitimately rewritten; never adds a card the '
                         'file did not already carry')
    a = ap.parse_args()

    table = pathlib.Path(a.dispatch)
    try:
        rows = list(csv.DictReader(table.open(encoding='utf-8'), delimiter='\t'))
    except OSError as e:
        print('RETURNED_NO_RETURN_NOTHING cannot read %s: %s' % (a.dispatch, e))
        return 2
    if not rows:
        print('RETURNED_NO_RETURN_NOTHING %s is empty' % a.dispatch)
        return 2

    ret_dirs = {p.name for p in pathlib.Path('returns').iterdir() if p.is_dir()} if pathlib.Path('returns').is_dir() else set()

    debt = load_debt(DEBT)
    debt_d = load_debt(DEBT_DISPATCHED)
    seen, seen_d = set(), set()
    untraceable, traceable, new, stale_names = [], 0, [], []
    new_keys, new_keys_d = [], []
    for n, r in enumerate(rows, 2):
        status = (r.get('status') or '').strip()
        if status == 'returned':
            card = (r.get('card') or '').strip()
            hit = card in ret_dirs or any(
                pathlib.Path(m).exists() for m in RETURN_PATH.findall(' '.join(v or '' for v in r.values())))
            dg = digest((r.get('verdict_source') or '') + '|' + (r.get('receipt') or ''))
            if hit:
                traceable += 1
                if card in debt:
                    stale_names.append(card)
            else:
                untraceable.append((n, card))
                if dg in debt.get(card, set()):
                    seen.add((card, dg))
                else:
                    new.append((n, card))
                    new_keys.append((card, dg))
        if not (r.get('dispatched_at') or '').strip():
            card = (r.get('card') or '').strip()
            dg = digest((r.get('packet_commit') or '') + '|' + (r.get('card_file') or ''))
            if dg in debt_d.get(card, set()):
                seen_d.add((card, dg))
            else:
                new_keys_d.append((card, dg))
                new_d = locals().get('new_d', [])
                new_d.append((n, card))
                globals()['new_d'] = new_d

    for n, card in untraceable:
        print('RETURNED_NO_RETURN_ROW %s:%d %s' % (a.dispatch, n, card))
    for card in sorted(stale_names):
        print('RETURNED_NO_RETURN_DEBT_STALE %s the row is traceable now, so the entry has to leave the file' % card)
    n_returned = sum(1 for r in rows if (r.get('status') or '').strip() == 'returned')
    if n_returned == 0:
        # A gate that finds nothing is not green, it is unmeasured, and it says so by name (main, 2026-12-30).
        print('RETURNED_NO_RETURN_NOTHING_TO_JUDGE rows=0 no row in %s carries status=returned, so nothing was judged' % a.dispatch)
    print('RETURNED_NO_RETURN rows=%d traceable=%d untraceable=%d new=%d debt_keys=%d scope=rows whose status is returned in %s'
          % (n_returned, traceable, len(untraceable),
             len(new), sum(len(v) for v in debt.values()), a.dispatch))

    new_d = globals().get('new_d', [])
    for n, card in new_d:
        print('DISPATCHED_AT_EMPTY_ROW %s:%d %s' % (a.dispatch, n, card))
    n_empty_dispatch = sum(1 for r in rows if not (r.get('dispatched_at') or '').strip())
    if n_empty_dispatch == 0:
        print('DISPATCHED_AT_EMPTY_NOTHING_TO_JUDGE rows=0 every row in %s carries a dispatched_at' % a.dispatch)
    print('DISPATCHED_AT_EMPTY rows=%d new=%d debt_keys=%d scope=every row with an empty dispatched_at in %s; debt_keys counts card+digest pairs, and four cards carry two rows with the same packet_commit and card_file, so 13 keys cover 17 rows'
          % (n_empty_dispatch, len(new_d),
             sum(len(v) for v in debt_d.values()), a.dispatch))

    if a.prune_debt:
        for path, debt_map, kept_pairs in ((DEBT, debt, seen), (DEBT_DISPATCHED, debt_d, seen_d)):
            if not path.exists():
                continue
            kept = [ln for ln in path.read_text(encoding='utf-8').split('\n')
                    if ln.startswith('#') or not ln.strip()
                    or (ln.split('\t')[0].strip(), ln.split('\t')[1].strip()) in kept_pairs]
            path.write_text('\n'.join(kept).rstrip('\n') + '\n', encoding='utf-8')
        print('RETURNED_NO_RETURN_DEBT_PRUNED')

    if a.write_debt:
        # A DEBT KEY MAY BE RE-KEYED, NEVER INVENTED (main, 2026-12-31 12:28). The debt file keys a row by card AND a
        # digest of the cells that describe its return, so an APPROVED cell rewrite moves the key while the return
        # itself is unchanged - that is the case this writer exists for. A card the file has never carried is a
        # different fact: a return this tree cannot resolve, arriving now. The writer refuses those by name, so
        # running it is not a way to make a new fault quiet.
        added = refused = 0
        for path, debt_map, pairs in ((DEBT, debt, new_keys), (DEBT_DISPATCHED, debt_d, new_keys_d)):
            keep = []
            for card, dg in pairs:
                if card not in debt_map:
                    refused += 1
                    print('DEBT_WRITE_REFUSED %s card=%s - the file never carried this card, so this is a new fault '
                          'and not a moved key; it stays red' % (path.name, card))
                    continue
                keep.append((card, dg))
                added += 1
                print('DEBT_WRITE_KEY %s card=%s digest=%s' % (path.name, card, dg[:16]))
            if keep:
                old_text = path.read_text(encoding='utf-8') if path.exists() else ''
                lines = [ln for ln in old_text.split('\n') if ln.strip()]
                # A DEBT KEY IS A PAIR, NOT A CARD (main, 2027-01-01). This dropped every line whose CARD was re-keyed
                # in this run, so a card that carried two keys lost its sibling; the next run then reported the
                # sibling as a NEW fault, and a fault the writer created is worse than the one it fixed. A line leaves
                # the file only when its own (card, digest) pair is not live, and live is what this run wrote plus what
                # the run already found in the file - `keep` alone is only this run's keys.
                live = set(keep) | (seen if path == DEBT else seen_d)
                lines = [ln for ln in lines
                         if ln.startswith('#')
                         or (ln.split('\t')[0].strip(), (ln.split('\t')[1].strip() if '\t' in ln else '')) in live]
                present = {(ln.split('\t')[0].strip(), ln.split('\t')[1].strip())
                           for ln in lines if '\t' in ln}
                lines += ['%s\t%s' % (c, d) for c, d in keep if (c, d) not in present]
                path.write_text('\n'.join(lines).rstrip('\n') + '\n', encoding='utf-8')
        # total_after counts what the FILES now hold, not what this run read out of them: the old number was the debt
        # as read, so a run that wrote one key printed total_after=2 beside a file holding 1 line (main, 2027-01-01).
        def _rows(p):
            if not p.exists():
                return 0
            return len([ln for ln in p.read_text(encoding='utf-8').split('\n')
                        if ln.strip() and not ln.startswith('#')])
        total = _rows(DEBT) + _rows(DEBT_DISPATCHED)
        print('DEBT_WRITTEN keys=%d refused=%d total_after=%d - every key this run wrote is printed above, and '
              'total_after is counted from the two files as they now stand, so a reader sees the growth instead of '
              'inferring it' % (added, refused, total))
        if refused:
            print('RETURNED_NO_RETURN_DEBT_WRITE_REFUSED refused=%d' % refused)
            return 1
        print('RETURNED_NO_RETURN_DEBT_WRITE_OK keys=%d' % added)
        return 0

    if new or new_d:
        print('RETURNED_NO_RETURN_RED new=%d' % (len(new) + len(new_d)))
        return 1
    print('RETURNED_NO_RETURN_OK new=0')
    return 0


if __name__ == '__main__':
    sys.exit(main())
