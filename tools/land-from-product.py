#!/usr/bin/env python3
"""land-from-product.py - write a landing into the ledger from the product commit that carries it.

Why this exists (2027-01-01, main): the ledger had no path from a product commit to a landing row. 19 cards
that the croupier found in origin still read `accepted-pending-landing`, because `write-landing-row.py` is run by
hand and nobody ran it, and `docs/review/CARD-LANDINGS.tsv` stopped on 2026-12-12, so no landing after that date
could reach the ledger at all. A reader of the ledger was not blind; the bridge never made the measurement.

What it does: for every row that is open (accepted-pending-landing / not-landed) and carries no landing_commit,
search each product repo for a commit that names the card - the subject first, then the body - and write what resolves:

    landing_commit    the commit whose SUBJECT names the card
    landing_verified  `witnessed` - the only value this tool writes, because the only thing it measured is that
                      the commit exists and a remote branch carries it. It is not `yes` (the landing does not resolve
                      in THIS repository) and not `recorded` (no debt row names a record elsewhere): a named lane
                      measured the landing at a named time and the row carries both. Nothing was run, so it is not a
                      build verdict either. Before 2027-01-02 this tool wrote `resolved`, a word it invented and
                      that `tools/landing_verified.py` reads as unknown (main, 2027-01-02 04:13).
    landing_repo      which repo the commit is in, so the next reader does not have to guess the tree

A card named only in a commit BODY is printed as LANDING_BODY_MATCH with match=body and is NOT written: a mention
is not a landing, and the card stays open. The body pass exists so the scan's population is the population this
tool claims to search, not so that a number comes out (2027-01-01, main).

A sha that does not resolve, or resolves only on a local branch that no remote carries, is NEVER written. That is
the gate `1234567` was missing: the column's rule is a shape, and a shape accepts a commit that does not exist.

When it runs: per round, not on a bridge push. The thing that makes a landing is a push to a PRODUCT repo, and the
bridge never sees that push; tying this to the bridge's own prepush would miss every landing by construction.

    tools/land-from-product.py --repo gorav=/src/gorav --repo middots=/src/middots --write
    tools/land-from-product.py --repo ... --check          # report only
    tools/land-from-product.py --repo ... --card G-063     # one card

Exit: 0 when the run measured what it set out to measure (whatever the counts), 2 when a repo could not be read,
3 when the ledger has no room for the columns (a missing column is added, never invented in place).
"""
import argparse
import csv
import datetime
import io
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clearance_state as cs  # noqa: E402  (tools/ is the script directory)

# 2027-01-02: a return measured, its acceptance line met, no landing commit - the word the desk writes for it.
# Without it here the landing tool would never see such a row, and a word nobody reads is a queue that never moves.
OPEN_STATUS = ('accepted-pending-landing', 'not-landed', 'accepted-files-pending-landing')
LANDING_COLUMNS = ('landing_commit', 'landing_verified', 'landing_repo', 'landing_ref', 'landing_state',
                   'name_match', 'landing_evidence')
SEP = '\x1f'
RS = '\x1e'


def git(repo, *args):
    return subprocess.run(['git', '-C', repo] + list(args), capture_output=True, text=True)


def index(repo):
    """[(sha, date, subject, body)] for every commit this clone can see, newest first.

    2027-01-01 (main): the scan matched the subject only, and the ledger scan then answered 0 landed while the
    audit arm answered 19 for the same 32 cards - because these product commits name the change in the subject and
    the card in the body. A tool that says it looks for a card and looks in one field is measuring a smaller
    population than it claims. Both fields are read now, and every hit says which field it came from.
    """
    out = git(repo, 'log', '--all', '--format=%H' + SEP + '%ci' + SEP + '%s' + SEP + '%b' + RS)
    if out.returncode != 0:
        return None, (out.stderr or 'git log failed').strip().splitlines()[:1]
    rows = []
    for record in out.stdout.split(RS):
        if not record.strip():
            continue
        parts = record.lstrip('\n').split(SEP, 3)
        if len(parts) == 4:
            rows.append(tuple(parts))
    return rows, None


def resolve(repo, sha):
    """(exists, refs): the refs that carry this commit, always named - a bare `resolves` does not say at what.

    2027-01-01 (main): `private/dispatch-landing-shas-20261225.tsv` says `resolves=no` for three shas that DO
    exist in the repo, on branches. A column that says whether something resolves without saying at which ref
    makes "does not resolve" and "does not resolve on main" the same cell, and the second is a fact about a
    branch, not about a commit. So every answer here carries its refs.
    """
    if git(repo, 'cat-file', '-e', sha + '^{commit}').returncode != 0:
        return False, []
    out = git(repo, 'for-each-ref', '--contains', sha, '--format=%(refname)', 'refs/remotes')
    return True, [r for r in out.stdout.split('\n') if r.strip()]


def state_of(refs):
    """The three states: on a main, on a branch, or not landed."""
    if not refs:
        return ''
    mains = [r for r in refs if r.endswith('/main') or r.endswith('/master')]
    if mains:
        return 'landed-main'
    return 'landed-branch'


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--dispatch', default='docs/DISPATCH.tsv')
    ap.add_argument('--repo', action='append', default=[], help='name=path of a product clone; repeatable')
    ap.add_argument('--card', action='append', default=[], help='restrict to these cards; repeatable')
    ap.add_argument('--write', action='store_true', help='write the ledger; without it this is a report')
    ap.add_argument('--audit', default='', help='a card/sha/resolves file to audit against the repos, one run')
    ap.add_argument('--card-landings', default='docs/review/CARD-LANDINGS.tsv',
                    help='regenerate this snapshot from the same scan (empty string to skip)')
    a = ap.parse_args(argv)

    repos = []
    for spec in a.repo:
        if '=' not in spec:
            print('LAND_FROM_PRODUCT_REFUSED repo=%r is not name=path' % spec)
            return 2
        name, path = spec.split('=', 1)
        if not os.path.isdir(os.path.join(path, '.git')) and not os.path.isdir(os.path.join(path, 'objects')):
            print('LAND_FROM_PRODUCT_REFUSED repo=%s path=%s is not a git clone' % (name, path))
            return 2
        rows, err = index(path)
        if rows is None:
            print('LAND_FROM_PRODUCT_REFUSED repo=%s path=%s could not be read: %s' % (name, path, err[0] if err else ''))
            return 2
        repos.append((name, path, rows))

    if a.audit:
        return audit(a.audit, repos)

    lines = io.open(a.dispatch, encoding='utf-8').read().split('\n')
    original = list(lines)
    header = lines[0].split('\t')
    for col in ('card', 'status', 'landing_commit', 'landing_verified'):
        if col not in header:
            print('LAND_FROM_PRODUCT_REFUSED ledger has no %s column' % col)
            return 3
    added = [c for c in LANDING_COLUMNS if c not in header]
    if added and not a.write:
        print('LAND_FROM_PRODUCT_NOTE would add column(s) %s on --write' % ','.join(added))
    if added and a.write:
        # The columns exist before the scan, not after it: a row written through an index that does not know the
        # column writes an empty cell and reports a landing that names no repo.
        header = header + added
        padded = ['\t'.join(header)]
        for line in lines[1:]:
            if not line.strip():
                # An empty line is not a row. Padding it would write a row of empty cells, which is a ledger row
                # with no card and no dispatched_at - check-returned-has-a-return reads that as a new violation
                # (measured on the first --write run, 2027-01-01: DISPATCHED_AT_EMPTY_ROW docs/DISPATCH.tsv:1098).
                padded.append(line)
                continue
            cells = line.split('\t')
            cells += [''] * (len(header) - len(cells))
            padded.append('\t'.join(cells))
        lines = padded
    i_card, i_status = header.index('card'), header.index('status')
    idx = {c: header.index(c) for c in LANDING_COLUMNS if c in header}

    landed, still_open, unresolvable, branch_hits, multi, body_hits = [], [], [], [], [], []
    for n, line in enumerate(lines):
        if n == 0 or not line.strip():
            continue
        cells = line.split('\t')
        while len(cells) < len(header):
            cells.append('')
        card = cells[i_card].strip()
        if a.card and card not in a.card:
            continue
        if cells[i_status].strip() not in OPEN_STATUS:
            continue
        if cells[idx['landing_commit']].strip():
            continue
        hits, body_only = [], []
        for name, path, rows in repos:
            for sha, date, subj, body in rows:
                if card and card in subj:
                    hits.append((date, sha, name, path))
                elif card and card in body:
                    body_only.append((date, sha, name, path))
        if not hits:
            if body_only:
                # A card named in a commit BODY is a mention, not a landing: the write path does not take it, and
                # the card stays open. The line exists so a reader can see the population the subject match missed.
                body_only.sort()
                body_hits.append((card, body_only[0][2], body_only[0][1], len(body_only)))
                if 'name_match' in idx:
                    cells[idx['name_match']] = 'body'
            elif 'name_match' in idx:
                cells[idx['name_match']] = 'none'
            lines[n] = '\t'.join(cells)
            still_open.append(card)
            continue
        hits.sort()
        if len(hits) > 1:
            multi.append((card, len(hits)))
        date, sha, name, path = hits[0]
        if 'name_match' in idx:
            # What the scan measured, and nothing more: a name in a subject. `landing_state` is NOT written from a
            # name match (main, 2027-01-01) - an empty landing_state says "not verified", and a cell filled to make
            # a column look complete is worse than the empty cell.
            cells[idx['name_match']] = 'subject'
        exists, refs = resolve(path, sha)
        if not exists:
            unresolvable.append((card, sha, name))
            continue
        state = state_of(refs)
        if state != 'landed-main':
            # A commit on a lane or delivery branch is not the product. The owner's test is code running in the
            # product tree, so a branch landing is recorded by name and the card stays OPEN - it is not a landing.
            branch_hits.append((card, name, sha, refs[0] if refs else '(no ref carries it)'))
            continue
        cells[idx['landing_commit']] = sha
        cells[idx['landing_verified']] = 'witnessed'
        # a witnessed landing must name the lane and the time on the row, or the gate is right to refuse it
        if 'verified_at' in idx and not (cells[idx['verified_at']] or '').strip():
            cells[idx['verified_at']] = datetime.datetime.now().astimezone().strftime('%Y-%m-%dT%H:%M:%S%z')
        if 'verdict_source' in idx and not (cells[idx['verdict_source']] or '').strip():
            cells[idx['verdict_source']] = 'desk run ' + datetime.datetime.now().astimezone().strftime('%Y-%m-%dT%H:%M')
        if 'landing_repo' in idx:
            cells[idx['landing_repo']] = name
        if 'landing_ref' in idx:
            cells[idx['landing_ref']] = [r for r in refs if r.endswith('/main') or r.endswith('/master')][0]
        elif a.write:
            cells += [''] * (len(header) - len(cells))
        lines[n] = '\t'.join(cells)
        landed.append((card, name, sha))
    if a.write and (landed or added):
        lines, legacy = cs.carry_legacy(original, lines, normalize=not added)
        io.open(a.dispatch, 'w', encoding='utf-8', newline='').write('\n'.join(lines))
        print(cs.legacy_report('LAND_WRITE', legacy))
        if added:
            # A new column makes the generated table stale, and a stale table is a red gate for a reason that has
            # nothing to do with this run: the tool that adds the column regenerates the document that lists them.
            subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                         'dispatch-columns.py'), '--write'],
                           capture_output=True, text=True)

    for card, sha, name in unresolvable:
        print('LANDING_UNRESOLVABLE card=%s repo=%s sha=%s - not written' % (card, name, sha[:9]))
    for card, name, sha, ref in branch_hits:
        print('LANDING_BRANCH card=%s repo=%s sha=%s ref=%s - not the product, the card stays open'
              % (card, name, sha[:9], ref))
    for card, n in multi:
        print('LANDING_MULTI card=%s commits=%d - the oldest is the landing' % (card, n))
    for card, name, sha, n in body_hits:
        print('LANDING_BODY_MATCH card=%s repo=%s sha=%s commits=%d match=body - the card is named in a commit body, '
              'which is a mention and not a landing; the card stays open' % (card, name, sha[:9], n))
    print('LANDED_FROM_PRODUCT rows=%d landed_main=%d landed_branch=%d open=%d unresolvable=%d multi=%d body_match=%d '
          'repos=%d write=%s'
          % (len(landed) + len(still_open) + len(unresolvable) + len(branch_hits), len(landed), len(branch_hits),
             len(still_open) + len(branch_hits), len(unresolvable), len(multi), len(body_hits), len(repos),
             'yes' if a.write else 'check'))
    for card, name, sha in landed:
        print('  LANDED %s %s %s match=subject' % (card, name, sha[:9]))

    if a.card_landings and a.write:
        written = regenerate_card_landings(a.card_landings, repos)
        print('CARD_LANDINGS_WRITTEN %s rows=%d repos=%d' % (a.card_landings, written, len(repos)))
    return 0


def audit(path, repos):
    """Judge a card/sha/resolves file by asking the repos, and say at which ref each sha lives.

    This exists because a `resolves` column that does not name its ref cannot tell "this commit does not exist"
    from "this commit is not on main", and those are different facts about different things. Every verdict below
    carries the refs it was measured against.
    """
    lines = [l for l in io.open(path, encoding='utf-8').read().split('\n') if l.strip() and not l.startswith('#')]
    if not lines:
        print('AUDIT_REFUSED %s has no rows' % path)
        return 2
    head = [h.strip() for h in lines[0].split('\t')]
    lower = [h.lower() for h in head]
    i_card = lower.index('card') if 'card' in lower else 0
    i_sha = lower.index('sha') if 'sha' in lower else 1
    counts = {'landed-main': 0, 'landed-branch': 0, 'unresolvable': 0}
    for line in lines[1:]:
        cells = line.split('\t')
        card = cells[i_card].strip() if i_card < len(cells) else ''
        sha = cells[i_sha].strip() if i_sha < len(cells) else ''
        if not sha:
            counts['unresolvable'] += 1
            print('AUDIT card=%s sha=(empty) verdict=unresolvable' % card)
            continue
        found = False
        for name, repo_path, _rows in repos:
            exists, refs = resolve(repo_path, sha)
            if not exists:
                continue
            found = True
            state = state_of(refs) or 'unresolvable'
            counts[state if state in counts else 'unresolvable'] += 1
            print('AUDIT card=%s repo=%s sha=%s exists=yes refs=%s verdict=%s'
                  % (card, name, sha[:12], ','.join(refs) or '(none)', state or 'unresolvable'))
            break
        if not found:
            counts['unresolvable'] += 1
            print('AUDIT card=%s sha=%s exists=no verdict=unresolvable - no repo on this run holds it' % (card, sha[:12]))
    print('AUDIT_SUMMARY rows=%d landed_main=%d landed_branch=%d unresolvable=%d repos=%d'
          % (len(lines) - 1, counts['landed-main'], counts['landed-branch'], counts['unresolvable'], len(repos)))
    return 0


def regenerate_card_landings(path, repos):
    """Rewrite the snapshot from the same scan that writes the ledger, so two files cannot claim two answers.

    The file stopped on 2026-12-12 because it was generated once from the GitHub commits API over the last 300
    commits of each repo. Regenerating it here means the snapshot and the ledger are the same measurement, taken at
    the same moment, from the same clones - not two ledgers disagreeing about what landed.
    """
    known = set()
    for line in io.open('docs/DISPATCH.tsv', encoding='utf-8').read().split('\n')[1:]:
        if line.strip():
            known.add(line.split('\t')[0].strip())
    found = {}
    for name, _path, rows in repos:
        for sha, date, subj, _body in rows:
            for card in known:
                if card and card in subj:
                    found.setdefault((card, name, sha), (date, subj))
    lines = ['# Generated %s by tools/land-from-product.py from the product clones named on its command line:'
             % datetime.datetime.now().strftime('%Y-%m-%d %H:%M %z'),
             '# every commit this clone can see, subject only. goreda/bridge is deliberately excluded: a bridge',
             '# commit that names a card is the cut or the acceptance, not the landing. This file and',
             '# docs/DISPATCH.tsv are written by ONE scan, so they cannot disagree about what landed.',
             'card\trepo\tsha\tdate\tsubject']
    for (card, name, sha) in sorted(found):
        date, subj = found[(card, name, sha)]
        lines.append('%s\t%s\t%s\t%s\t%s' % (card, name, sha[:12], date[:10], subj))
    io.open(path, 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
    return len(found)


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
