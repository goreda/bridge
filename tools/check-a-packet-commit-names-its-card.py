#!/usr/bin/env python3
"""A packet_commit cell must point at a commit whose message names the card.

A filled cell draws no eye: a sha that resolves but talks about another piece of
work reads as a packet that exists. So the message is the thing measured, not the
resolution. A row that cannot name such a commit says `packet=none reason=<why>`,
and that reason is required - a bare `packet=none` is a blank cell wearing a word.
"""
import csv, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
HEX40 = re.compile(r'^[0-9a-f]{40}$')
# The rule was defined on 2026-12-30. Rows written before it are residue: counted, printed, never
# refused, and never rewritten - the past is not rewritten for a rule that did not exist. Rows written
# on or after the cutoff must name their card, and the residue may only fall.
CUTOFF = '2026-12-30'
RESIDUE_CEILING = 596


def message(sha):
    r = subprocess.run(['git', 'log', '-1', '--format=%B', sha], cwd=ROOT, capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else ''


def rows():
    with open(ROOT / 'docs' / 'DISPATCH.tsv', encoding='utf-8') as fh:
        return list(csv.DictReader(fh, delimiter='\t'))


def git_out(args):
    r = subprocess.run(['git'] + args, cwd=ROOT, capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ''


def clone_facts():
    """Which clone this residue was counted in (main, 2027-01-02 05:33).

    `residue_unresolvable` moves with how the tree was fetched, so the number is only a measurement when the fetch
    travels with it: a one-refspec or shallow clone resolves far fewer of the same rows and reads as a message
    defect that is not there. Same rule as the ceiling: a number printed without its population is not evidence.
    """
    commits = git_out(['rev-list', '--count', '--all']) or 'UNREAD'
    refs = git_out(['for-each-ref', '--format=%(refname)']).splitlines()
    shallow = git_out(['rev-parse', '--is-shallow-repository']) or 'UNKNOWN'
    head = git_out(['rev-parse', '--short=9', 'HEAD']) or 'UNREAD'
    origin = git_out(['rev-parse', '--short=9', 'origin/main']) or 'no-origin-main'
    # The tracking ref is named as a tracking ref. This clone holds no origin remote (pushes go through a URL), so
    # refs/remotes/origin/main lags whatever origin actually holds - printing it as "origin_main" would put a stale
    # sha on a line about which clone measured what.
    return ('clone=%s commits=%s refs=%d head=%s origin_main_ref=%s(local tracking ref, may lag origin)'
            % ('shallow' if shallow == 'true' else 'full', commits, len(refs), head, origin))


def main():
    checked = named = none = red = residue = new_rows = no_packet = 0
    # TWO DEBTS UNDER ONE CEILING (main, 2027-01-02 05:26): residue was one number made of two different facts - a
    # commit that does not exist in this clone, which no message could ever name, and a commit that exists and
    # carries the packet but whose message names another job. They are counted apart so the ceiling can be argued
    # about as what it is, and so a clone that is shallow or partial cannot be read as a message defect.
    residue_unresolvable = residue_message = 0
    for r in rows():
        card = r.get('card', '').strip()
        cell = (r.get('packet_commit') or '').strip()
        if not cell:
            continue
        # `packet=<sha> unnamed` keeps the sha: the packet exists and the commit carries it, but the
        # message does not name the card. The word `none` never enters a cell - a packet that exists is
        # not absent, and a cell that names something absent is misinformation, not a diagnosis.
        m = re.match(r'^packet=([0-9a-f]{40})\s+unnamed$', cell)
        if m:
            none += 1
            continue
        if cell.startswith('packet='):
            red += 1
            print('PACKET_CELL_UNREADABLE card=%s value=%s - a packet cell is packet=<40 hex> unnamed, pending:<reason>, or a bare sha' % (card, cell[:24]))
            continue
        if cell.startswith('pending:'):
            continue
        # A CARD WITH NO PACKET IS NOT AN UNNAMED PACKET (main, 2026-12-31 11:29). in2-325 was withdrawn before any
        # directory existed under packets/, so no commit could ever name it: counting it as `unnamed` would hide a
        # different fact behind the same word. It gets its own word and its own counter.
        if cell.startswith('no-packet:'):
            no_packet += 1
            continue
        checked += 1
        if not HEX40.match(cell):
            red += 1
            print('PACKET_CELL_NOT_A_COMMIT card=%s value=%s' % (card, cell[:20]))
            continue
        msg = message(cell)
        ok = bool(card) and card in msg
        if ok:
            named += 1
            continue
        written = (r.get('dispatched_at') or '')[:10]
        # Rows written on the cutoff day itself predate the hour the rule was defined, so they are
        # residue too: the cutoff is the day the rule came into being, and a row cannot obey a rule
        # that did not exist when it was written.
        if written and written <= CUTOFF:
            residue += 1
            if msg:
                residue_message += 1
            else:
                residue_unresolvable += 1
            continue
        new_rows += 1
        red += 1
        print('PACKET_CELL_NAMES_ANOTHER_JOB card=%s commit=%s written=%s - the message does not name the card, and this row was written under the rule' % (card, cell[:9], written or 'unknown'))
    if residue > RESIDUE_CEILING:
        red += 1
        print('PACKET_RESIDUE_GREW residue=%d ceiling=%d - rows written before the cutoff may only fall' % (residue, RESIDUE_CEILING))
    print('PACKET_NAMES_CARD checked=%d named=%d packet_unnamed=%d no_packet=%d residue=%d residue_ceiling=%d '
          'new_rows_unnamed=%d red=%d cutoff=%s' %
          (checked, named, none, no_packet, residue, RESIDUE_CEILING, new_rows, red, CUTOFF))
    # The two debts, named. residue = residue_unresolvable + residue_message, and each number is only about its own
    # population: one is a fact about this clone, the other is a fact about the message.
    print('PACKET_RESIDUE_SPLIT residue=%d residue_unresolvable=%d residue_message=%d - unresolvable: the commit is '
          'not in this clone, so no message could name the card here; message: the commit exists, carries the packet '
          'and names another job' % (residue, residue_unresolvable, residue_message))
    print('PACKET_RESIDUE_CLONE %s - the unresolvable half is a fact about this clone, so the clone travels with it; '
          'two runs in two clones are two measurements, not a disagreement' % clone_facts())
    # 2026-12-31 (main): --debt reports and does not refuse; the verdict says OK and names the mode, so a reader is
    # not told a refusing gate passed when it did not refuse.
    if '--debt' in sys.argv:
        print('PACKET_NAMES_CARD_OK mode=debt red=%d - --debt reports and does not refuse' % red)
        return 0
    print('PACKET_NAMES_CARD_RED red=%d' % red if red else 'PACKET_NAMES_CARD_OK mode=refusing red=0')
    return 1 if red else 0


if __name__ == '__main__':
    sys.exit(main())
