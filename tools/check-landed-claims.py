#!/usr/bin/env python3
"""A row that says `landed` must carry a verification record, not a published commit.

2026-12-27 (main's decision): the landing commit is not published. DISPATCH-COLUMNS says `landing_commit`
is empty in every row and `check-dispatch-verdict.py` refuses a value there (LANDING_SHA_PUBLISHED), so
requiring the commit here made the two gates impossible to satisfy on one row. This check now asks for the
verification record instead: `landing_verified` must be `yes` (the landing is visible in this repository)
or `recorded` (the landing record is elsewhere and the ref is named in the debt file). A bare `landed`
with neither is still refused - the check is not loosened, the KIND of evidence it asks for changed.

Original note follows. A row that says `landed` must name the commit it landed as.

Main, 2026-12-26 21:06: on that day 27 rows carried status=landed and an empty landing_commit, and one of them
also said its landing was verified. "Accepted but not landed" is a missing record; "landed" with nothing behind
it is a false statement, and the second is the heavier fault. So this check refuses the second outright, and
counts the first so it cannot go quiet again.

It also splits the accepted rows into the two states main asked for:
  accepted-pending-landing  accepted, and no landing commit
  landed                    accepted, and the landing commit is on the row
and marks a pending row `stale-accepted` when it is older than the threshold (main, 2026-12-26: two days - the
card that started this was lost in three, which is hearing about it after the fact).

A named blocker keeps the stamp off but not the row out of the count: a card waiting on the owner's decision is
still not landed, and the number at the top of the round is about the work, not about the stamp.

Usage:
    tools/check-landed-claims.py [--stale-days N] [--quiet]
Exit: 0 = no landed row lacks a commit, 1 = at least one does.
"""
import datetime
import hashlib
import pathlib
import re
import sys
import landing_verified as lv  # noqa: E402  (tools/ is the script directory)
ACCEPTED_WORDS = ('accepted', 'accepted-pending-landing', 'accepted-files-pending-landing',
                  'accepted-patch-pending-landing', 'accepted-verdict-no-writer')
import row_width  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parent.parent
DISPATCH = ROOT / 'docs' / 'DISPATCH.tsv'
# A row whose state already says it is not waiting on a landing. Naming one of these is a named blocker.
NOT_WAITING = {'blocked', 'parked', 'withdrawn', 'retired', 'superseded', 'void', 'not-a-card', 'not-landed',
               # 2026-12-29: no landing is coming for a packet that never became runnable.
               'invalid-packet',
               # 2026-12-27: absent-at-tip is not waiting on a landing - there is none to wait for.
               'absent-at-tip'}
BLOCKED_WORDS = re.compile(r'(?i)\b(blocked by|awaiting (the )?owner|owner decision|gate refused)\b')


# A row that is not the header's width, named by tools/row_width.py and never read. It is a module-level list because
# rows() has three callers and none of them takes an argument; main() prints it and the exit reads it, so the count on
# the verdict line and the condition that decides the exit stay one number.
SHORT_ROWS = []


def rows():
    lines = DISPATCH.read_text().split('\n')
    hdr = lines[0].split('\t')
    out = []
    del SHORT_ROWS[:]
    for i, ln in enumerate(lines[1:], 2):
        if not ln.strip():
            continue
        f = ln.split('\t')
        # 2026-12-31 (main): the padding this used to do answered "which column is this" with a guess. A 24-cell row
        # against a 25-cell header had its `acceptance` cell read out of the column next door, and this gate passed it
        # in silence. The test is the shared one, so both readers of this table refuse the same row.
        short = row_width.check(str(DISPATCH), i, hdr, f)
        if short:
            SHORT_ROWS.append(short)
            continue
        row = dict(zip(hdr, f))
        row['_raw'] = ln
        out.append((i, row))
    return out


RESIDUE = ROOT / 'tools' / 'landed-claims-residue.tsv'


CLAIM_COLUMNS = ('card', 'status', 'acceptance', 'verdict_source', 'verified_at')


def claim_digest(row):
    """The row's CLAIM as one digest: what it says, never how the line is laid out.

    Every column named here is one a reader would treat as the row's statement. A column added to the table, a wider
    cell, a reordered note - none of them is a claim, and none of them drops an exemption.
    """
    return hashlib.sha256('\x1f'.join((row.get(c, '') or '').strip() for c in CLAIM_COLUMNS).encode()).hexdigest()


def load_residue():
    """Rows that broke one of this gate's rules before it was bound to prepush (main, 2026-12-31).

    The gate is bound now, but binding it as a plain refusal would fail the next push on rows nobody is editing
    tonight, and a gate that goes red for something you did not do gets switched off within a day. So the present is
    refused and the past is named: each entry is the card and the sha256 of the row's CLAIM, printed on every run with
    its count - the list can only shrink.

    The key is the claim, not the bytes (main, 2026-12-31). It used to be sha256 of the row's exact text, and that made
    one thing impossible: appending a column to docs/DISPATCH.tsv changed every row's text, so every residue entry
    dropped at once and four excused rows surfaced as new findings - measured, the reason a `build=` column could not
    land. DELIBERATE TRADE, and the next seat should read it as a decision rather than an oversight: a note or a
    wording change no longer drops a residue entry; only a change to card, status, acceptance, verdict_source or
    verified_at does. The exemption follows the claim, not the formatting.
    """
    out = {}
    if not RESIDUE.exists():
        return out, []
    errors = []
    for ln in RESIDUE.read_text(encoding='utf-8').split('\n'):
        if not ln.strip() or ln.startswith('#'):
            continue
        f = ln.split('\t')
        if len(f) < 2 or len(f[1].strip()) != 64:
            errors.append('LANDED_CLAIM_RESIDUE_BAD_ROW %r: a residue row is card, sha256 of the row claim, note'
                          % ln[:70])
            continue
        out[(f[0].strip(), f[1].strip())] = (f[2].strip() if len(f) > 2 else '')
    return out, errors


def main(argv):
    days = 2
    if '--stale-days' in argv:
        days = int(argv[argv.index('--stale-days') + 1])
    quiet = '--quiet' in argv
    now = datetime.datetime.now(datetime.timezone.utc)
    bad, pending, stale, landed, unmarked = [], 0, [], 0, []
    missing = []  # 2027-01-02: an acceptance the clock cannot date. Counted and printed as accepted_at_missing.
    # 2027-01-02 (main, and the wording is croupier's): the level is debt, the growth is a decision. These rows
    # cannot be dated - accepted_at and verified_at are both empty and deriving a date from dispatched_at is
    # forbidden - so the LEVEL is not in the exit: a push is not blocked by thirteen cards that were already
    # undated before it. GROWTH is: a run that finds more than this refuses on the push that added the row, so a
    # fourteenth undated acceptance cannot arrive quietly. The level may only fall; a fall is recorded by lowering
    # this constant in the same commit that lowers the count.
    # 2027-01-02 (main, 09:12 and 09:42): the ceiling is the highest number of undated acceptances the desk has
    # MEASURED, and the measurement is now zero: all thirteen rows were dated from their own return documents the
    # same day (nine exact, two at day precision from the desk's return registers, four newly filed). A ceiling of
    # 4 would let five undated acceptances sit under it and pass, which is the same defect as a counter that
    # cannot measure its own population. At 0 the growth test below fires on the first undated acceptance, and
    # that is the point: the ceiling may only fall, and it has nowhere left to fall to.
    ACCEPTED_AT_MISSING_CEILING = 0
    # 2027-01-02 (main, 05:30): a row the clock cannot age leaves the stale population without saying so, and
    # `stale_accepted=0` then reads as "nothing stale". It is not: it is thirteen rows whose age could not be
    # decided. The two counters are the population together - the first counts what the clock could age, the
    # second what it could not - and a zero in the first is only honest beside the second.
    stale_unmeasurable = 0
    bad_ntl = []  # nothing-to-land rows that break that state's own rule. Kept apart from `bad`:
                  # 2026-12-31 - one list printed under one sentence said `status says landed` about four
                  # rows whose status was returned, withdrawn or partial, and the count read as a landed debt.
    unknown_verified = []  # a landing_verified word outside the closed set: named, never read as absent
    unstated = []  # a cannot-land-here row whose reason is not in the cell; counted apart from `bad`, because
                  # `bad` means landed-without-commit and a label that covers two populations stops describing either.
    witnessed = 0  # 2026-12-27: a landing a named lane measured, with no record to point at. Counted
                  # apart from `landed` so the number of landings that rest on a witness stays visible.
    no_ledger = 0  # 2026-12-27: acceptance=no-ledger - the record the card rests on is in no tree.
    stale_pin = 0  # 2026-12-27: acceptance=stale-pin - true when cut, the byte moved since. Not a defect.
    pending_measurement = 0  # 2026-12-27: acceptance=pending-measurement - the answer exists, it is with the lane
                             # that holds the tree. Not a landing debt, so it is counted and printed apart.
    nothing_to_land = 0  # 2026-12-27: acceptance=nothing-to-land - an accepted measurement card. It can never land,
                         # so it is counted and printed apart from the queue; and it may not carry a landing record,
                         # because a row that landed something is not a row with nothing to land.
    cannot_land_here = 0  # 2026-12-29: acceptance=cannot-land-here - the change cannot be landed from any tree this
                          # desk can reach (the patch does not apply to a buildable tree, or the leg cannot be built
                          # off the owner's machine). Not `pending-measurement` (a lane will measure it) and not
                          # `unmeasurable-here` (one file:line): it waits on a DECISION about an unreachable tree, so
                          # it is counted every run and its reason must be in the row.
    unmeasurable = 0  # 2026-12-27: acceptance=unmeasurable-here - the question cannot be answered from
                      # this desk and needs one file:line from the product tree. Counted and printed, never
                      # folded into 'pending': a queue nobody can chase reads as work and is a gap.
    for n, r in rows():
        acc = r.get('acceptance', '')
        verified = r.get('landing_verified', '')
        if lv.classify(verified) == 'unknown':
            unknown_verified.append((n, r))
        if r.get('status') == 'landed' and lv.classify(verified) != 'verified':
            bad.append((n, r))
        # `landed` counts the rows that name a landing commit, whatever their acceptance cell says. Counting only
        # the rows whose acceptance cell already agrees is how a counter reports a subset and calls it a total
        # (main, 2026-12-26 21:10): on that day every row had an empty landing_commit and the total was 0.
        if verified == 'witnessed':
            witnessed += 1
            if acc != 'landed':
                unmarked.append((n, r.get('card', ''), acc or '(empty)'))
        if verified in ('yes', 'recorded'):
            landed += 1
            if acc != 'landed':
                unmarked.append((n, r.get('card', ''), acc or '(empty)'))
        if acc == 'no-ledger':
            no_ledger += 1
        if acc == 'stale-pin':
            stale_pin += 1
        if acc == 'pending-measurement':
            pending_measurement += 1
        if acc == 'nothing-to-land':
            nothing_to_land += 1
            vs = r.get('verdict_source', '').strip()
            va = r.get('verified_at', '').strip()
            if not vs or not va:
                bad_ntl.append((n, r))
                print('NOTHING_TO_LAND_UNMEASURED line=%d %s: acceptance says nothing to land and the row names no '
                      'verdict or no time it was measured' % (n, r.get('card', '')))
            if verified in ('yes', 'recorded', 'witnessed'):
                bad_ntl.append((n, r))
                print('NOTHING_TO_LAND_HAS_LANDING line=%d %s: acceptance says nothing to land and landing_verified=%s '
                      '- a row that landed something is not a row with nothing to land'
                      % (n, r.get('card', ''), verified))
        if acc == 'unmeasurable-here':
            unmeasurable += 1
        if acc == 'cannot-land-here':
            cannot_land_here += 1
            if 'cannot land from here' not in r.get('verdict_source', ''):
                unstated.append((n, r))
                print('CANNOT_LAND_UNSTATED line=%d %s: acceptance says it cannot land from here and the row does not '
                      'say why - the reason is the whole content of this state' % (n, r.get('card', '')))
        if acc in ACCEPTED_WORDS and verified not in ('yes', 'recorded'):
            pending += 1
            # 2027-01-02 (main, 04:13): the clock dates an ACCEPTANCE, so it reads `accepted_at` and only that. It
            # used to read dispatched_at, which made a card accepted tonight print as accepted eleven days ago.
            when = (r.get('accepted_at') or '').strip()
            if not when:
                # loud, not silent: a row that cannot be dated is a gap and it is counted - twice, because it is
                # two facts: the acceptance has no date (accepted_at_missing) and its staleness cannot be decided
                # (stale_unmeasurable). Dropping it from the stale list and printing 0 is a false green.
                missing.append((n, r.get('card', '')))
                stale_unmeasurable += 1
                continue
            if when == 'unmeasured':
                # main, 2027-01-02 04:19: a date that was never recorded is written as `unmeasured`, not
                # reconstructed. The cell is then dated - as undecided - so it is not missing; the clock still
                # cannot age it, so it is undecidable and it belongs in stale_unmeasurable.
                stale_unmeasurable += 1
                continue
            try:
                at = datetime.datetime.fromisoformat(when.replace('+0300', '+03:00').replace('+03:00', '+03:00'))
            except ValueError:
                missing.append((n, r.get('card', '')))
                stale_unmeasurable += 1
                continue
            age = (now - at.astimezone(datetime.timezone.utc)).days
            named = r.get('status') in NOT_WAITING or bool(BLOCKED_WORDS.search(r.get('verdict_source', '')))
            if age >= days and not named:
                stale.append((age, n, r.get('card', '')))
    for n, r in unknown_verified:
        print('LANDED_VERIFIED_UNKNOWN line=%d %s: landing_verified=%r is not one of %s - the column has one '
              'closed set (tools/landing_verified.py), and a word outside it is neither verified nor unverified'
              % (n, r.get('card', ''), r.get('landing_verified', ''), ', '.join(lv.VALUES)))
    residue, residue_errors = load_residue()
    for e in residue_errors:
        print(e)
    seen = set()
    new_landed, new_ntl = [], []
    for label, items, into in (('landed', bad, new_landed), ('nothing-to-land', bad_ntl, new_ntl)):
        for n, r in items:
            key = (r.get('card', ''), claim_digest(r))
            if key in residue:
                seen.add(key)
                print('LANDED_CLAIM_RESIDUE %s (%s, named residue, non-failing: written before this gate was bound, '
                      'and the history is not rewritten)' % (r.get('card', ''), label))
                continue
            into.append((n, r))
    for key in sorted(residue):
        if key not in seen:
            print('LANDED_CLAIM_RESIDUE_STALE %s: the row changed or is gone, so this entry excuses nothing; the list '
                  'may only shrink - remove the line' % key[0])
    for n, r in new_landed:
        print('LANDED_CLAIM line=%d %s: status says landed and carries no verification record (landing_verified=yes|recorded|witnessed)'
              % (n, r.get('card', '')))
    for f in SHORT_ROWS:
        print(f)
    # A category that quietly joins a total is a category that does not exist (main, 2026-12-26): an unjudgeable row
    # is not accepted, not landed and not pending, and it enters none of the counts below.
    unj = [(n, r.get('card', '')) for n, r in rows() if r.get('acceptance') == 'unjudgeable']
    for n, card in unj:
        print('UNJUDGEABLE_EXCLUDED line=%d %s: enters no total - not accepted, not landed, not pending' % (n, card))
    for n, card, acc in unmarked:
        print('LANDED_UNMARKED line=%d %s: a landing commit is on the row and acceptance says %s'
              % (n, card, acc))
    if not quiet:
        for age, n, card in sorted(stale, reverse=True):
            print('STALE_ACCEPTED line=%d %s: accepted %d days ago, no landing commit, no named blocker'
                  % (n, card, age))
    for n, card in missing:
        print('ACCEPTED_AT_MISSING line=%d %s: the row carries an acceptance word and no accepted_at, so its '
              'acceptance cannot be dated - the clock does not guess from dispatched_at' % (n, card))
    oldest = max((a for a, _n, _c in stale), default=0)
    print('LANDED_CLAIMS landed=%d witnessed=%d landed_without_verification=%d accepted_pending_landing=%d pending_measurement=%d stale_pin=%d no_ledger=%d nothing_to_land=%d unmeasurable_here=%d cannot_land_here=%d '
          'stale_accepted=%d stale_unmeasurable=%d stale_after_days=%d oldest_stale_days=%d unjudgeable_excluded=%d row_short=%d accepted_at_missing=%d'
          % (landed, witnessed, len(new_landed), pending, pending_measurement, stale_pin, no_ledger, nothing_to_land, unmeasurable, cannot_land_here, len(stale), stale_unmeasurable, days, oldest, len(unj), len(SHORT_ROWS), len(missing)))
    # The pair, in one sentence, because either number alone misleads: the first counts the rows the clock could
    # age, the second the rows it could not, and together they are the population a reader has to use.
    print('STALE_POPULATION stale_accepted=%d stale_unmeasurable=%d - the first counts the rows the clock could age, '
          'the second the rows it could not; together they are the population. A zero in the first is only honest '
          'beside the second.' % (len(stale), stale_unmeasurable))
    if new_landed or new_ntl or unstated or unknown_verified or residue_errors or SHORT_ROWS:
        print('LANDED_CLAIMS_RED landed_without_verification=%d nothing_to_land_unmeasured=%d '
              'cannot_land_unstated=%d landing_verified_unknown=%d residue=%d row_short=%d accepted_at_missing=%d accepted_at_missing_ceiling=%d'
              % (len(new_landed), len(new_ntl), len(unstated), len(unknown_verified), len(seen), len(SHORT_ROWS), len(missing),
                 ACCEPTED_AT_MISSING_CEILING))
    else:
        print('LANDED_CLAIMS_OK landed_without_verification=0 nothing_to_land_unmeasured=0 cannot_land_unstated=0 landing_verified_unknown=0 residue=%d row_short=0 accepted_at_missing=%d accepted_at_missing_ceiling=%d' % (len(seen), len(missing),
                                                                    ACCEPTED_AT_MISSING_CEILING))
    # 2026-12-31 (main): the exit reads the same four counters the verdict line prints, and nothing else.
    # `bad` is the raw list and still holds the four named residue rows, so exiting on it would refuse the first
    # push after this gate was bound on rows nobody touched tonight; `new_landed` is that list after the residue
    # has been taken out, which is exactly what landed_without_verification counts. The rule for this file: a
    # counter printed on the verdict line and a condition that decides the exit are the same number, never two -
    # AMENDED 2027-01-02 (main): a counter may stand outside the exit only when it is explicitly a count of the
    # unmeasurable, named as such on the same line, AND its growth is a refusal. The level is debt, the growth is a
    # decision. Without the second half the rule would let any number walk out of the exit by calling itself
    # unmeasurable.
    # A row this gate did not read is not a row this gate passed: `row_short` is on both the verdict line and this
    # condition, and it is the same list (2026-12-31, docs/bridge/GATE-MEASUREMENT-RULES.md rule 1).
    # The unmeasurable counter's GROWTH joins the exit (2027-01-02). Its level does not: the rule above says a
    # counter printed on the verdict line and a condition deciding the exit are the same number - and the amendment
    # is that a counter may stand outside the exit only when it is named as a count of the unmeasurable AND its
    # growth is a refusal. This is that growth test, and it is the residue ceiling's mechanism, not a second one.
    accepted_grew = len(missing) > ACCEPTED_AT_MISSING_CEILING
    if accepted_grew:
        print('ACCEPTED_AT_MISSING_GREW accepted_at_missing=%d ceiling=%d - the count of acceptances this gate cannot '
              'date went up; the level does not gate, the growth does' % (len(missing), ACCEPTED_AT_MISSING_CEILING))
    return 1 if (new_landed or new_ntl or unstated or unknown_verified or SHORT_ROWS or accepted_grew) else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
