#!/usr/bin/env python3
"""A row that says `landed` says where the work IS; this gate asks whether anything built it.

Why: the ledger's definition of `landed` is "the work is in the target tree and an authorized check backs it", and
the authorized check has always been a check of the LANDING - the file is there, the mechanism is there, a lane read
it. None of the three landing_verified values is a compiler. On 2026-12-28 the delivery branch failed to compile and
that was the first real compiler verdict in three days; every `landed` row written before it had never been asked
whether its bytes compile. So the build state becomes a cell of its own, and this gate reads it.

The build verdict lives in docs/LANDED-UNBUILT-<date>.tsv, one line per row that says `landed`:

    built       a compiler ran on the landed bytes at the named tree and returned 0; for a gate row, its own suite
    membership  WHY the module's verdict covers THIS file. Required for `built` and `recorded`:
                  whole-target  the target compiles every file in its directory (no `exclude:`, no `sources:`)
                  named-file    the file is listed in the target's `sources:`
                  gate-suite    the row is a gate and the verdict is its own suite; no membership question
    built-red   it ran and failed
    recorded    a build verdict exists elsewhere and is named (the same shape as landing_verified=recorded)
    not-asked   no build verdict exists for these bytes. That is an ANSWER, not a blank, and it is counted.

What the gate enforces:

  - a row whose status is `landed` and whose build is `built-red` is a finding, at any date: a row in the tree whose
    build failed must not read as landed;
  - a row that says `landed` with no line in docs/LANDED-MARKERS-<date>.tsv is a finding, and a line whose
    availability is not one of AVAILABILITY is a finding. A landing whose coordinate cannot be turned
    back into a path and a marker is not a witness, it is a note that something was checked;
A second column, `marker`, answers a different question (2026-12-29): did anyone look for the thing the landing claims
in the tree it claims? present / absent / not-measured / not-needed / not-asked, with `marker_tool` naming the
instrument and its
index. An `absent` is a measurement only when the same instrument found something else in the same tree in the same
run; a blind instrument's zero is not an absence. A marker says the coordinate is there, never that the bytes build or
behave, so this gate prints the marker tally and never lets it stand in for `build`.

  - a `built` or `recorded` cell with no membership, or with `excluded`/`filtered`, is a finding. A green module says
    nothing about a file the target does not compile, so the sentence that makes a `built` right has to be in the
    cell, not in the reply that announced it;
  - a row written at or after the cutoff with status `landed` or `pushed-unbuilt` and build `not-asked` is a finding.
    From the cutoff a row may only say `landed` when something built it; a row in the tree with no build verdict is
    `pushed-unbuilt`, which is a word of its own so nobody reads `landed` as "it works";
  - a row written BEFORE the cutoff with `not-asked` is counted and printed, never failed. The past is a population
    with a date on it, not a silent pass and not a red that would punish rows written under the old contract.

Exit: 0 = no finding, 1 = at least one finding, 3 = the build file is missing (nothing measured, never OK).

  tools/check-landed-built.py [--dispatch docs/DISPATCH.tsv] [--built docs/LANDED-UNBUILT-20261228.tsv]
                             [--cutoff 2026-12-28T19:00:00+03:00] [--selftest]
"""
import argparse
import io
import os
import re
import subprocess
import sys
import tempfile

VERDICTS = ('built', 'built-red', 'recorded', 'not-asked')
MEMBERSHIP = ('whole-target', 'named-file', 'gate-suite')
CLAIMING = ('landed', 'pushed-unbuilt')



# The availability vocabulary, in one place (2026-12-29). A marker says how a reader can reach its coordinate:
# `named` - the coordinate is in this file and anyone can measure it; `named-in-private-key` - the file and the
# marker are in this file, but the tree they resolve in (the tip, the blob) is named in the private key, so the
# file can be measured here and the tree cannot; `private-record` - the coordinate lives in a named private record.
# A fourth value in the data and not here is how the same word came to mean two things in two files.
AVAILABILITY = ('named', 'named-in-private-key', 'private-record')

# The marker question (2026-12-29): `build` asks whether a compiler saw the bytes; `marker` asks whether anyone looked
# for the thing the landing claims in the tree it claims. Different questions, different cells: a rewritten `build`
# cell would delete a past measurement.
MARKER_STATES = ('present', 'absent', 'not-measured', 'not-needed', 'not-asked')

# 2027-01-01 (desk probe, main): a `green run=<value>` that carries any text satisfies a substring
# test, so `run=nothing` read as a named run. A run is a COORDINATE or it is not a run: at least 7
# hex characters (a sha, bare or inside <...>), or a refs/ path. Prose may surround it.
COORD = re.compile(r'(?<![0-9a-f])[0-9a-f]{7,40}(?![0-9a-f])|refs/[^\s,;)]+|<[0-9a-f]{7,40}>')


def coordinate(text):
    m = COORD.search(text or '')
    return m.group(0).lower() if m else ''


def same_coordinate(a, b):
    """Equal, or one is a prefix of the other (a 7-hex sha names the same tree as its full sha)."""
    a, b = a.lower(), b.lower()
    return bool(a) and bool(b) and (a in b or b in a)

def read_tsv(path):
    rows, header = [], None
    for raw in io.open(path, encoding='utf-8').read().split('\n'):
        if not raw.strip() or raw.startswith('#'):
            continue
        cells = raw.split('\t')
        if header is None:
            header = cells
            continue
        rows.append(dict(zip(header, cells)))
    return header, rows


def read_dispatch(path):
    header, rows = read_tsv(path)
    return rows


def stamp(row):
    for key in ('dispatched_at', 'verified_at'):
        v = (row.get(key) or '').strip()
        if v:
            return v
    return ''


def norm(ts):
    # the ledger carries both +03:00 and +0300; compare the wall clock only, which is the same zone throughout
    return ts.replace('+0300', '+03:00').strip()


def judge(dispatch_rows, built_rows, cutoff, label, markers=None, owed=None):
    marker_state = None
    if markers is not None:
        marker_state = {}
        for m in markers:
            card = (m.get('card') or '').strip()
            if not card:
                continue
            marker_state[card] = (m.get('availability') or '').strip()
    build = {}
    for r in built_rows:
        card = (r.get('card') or '').strip()
        v = (r.get('build') or '').strip()
        if not card:
            continue
        if v not in VERDICTS:
            return None, ['%s BUILD_WORD %s build=%r is not one of %s' % (label, card, v, '|'.join(VERDICTS))]
        if v in ('built', 'recorded'):
            m = (r.get('membership') or '').strip()
            if m not in MEMBERSHIP:
                return None, ['%s BUILT_WITHOUT_MEMBERSHIP %s build=%s membership=%r: the module compiling says nothing '
                              'about a file the target does not compile - say whole-target (no exclude:, no sources:), '
                              'named-file, or gate-suite' % (label, card, v, m)], dict((k, 0) for k in MARKER_STATES)
        build[card] = r
    findings, counted = [], {'built': 0, 'built-red': 0, 'recorded': 0, 'not-asked': 0,
                             'stated-unmeasured': 0, 'stated-green': 0}
    owed_seen = []
    markers_counted = dict((k, 0) for k in MARKER_STATES)
    before = after = 0
    for r in dispatch_rows:
        card = (r.get('card') or '').strip()
        status = (r.get('status') or '').strip()
        if status not in CLAIMING:
            continue
        if marker_state is not None:
            av = marker_state.get(card)
            if av is None:
                if owed and card in owed:
                    # Declared: the row names who owes the marker. It passes, it is printed with its owner on every
                    # run, and it is counted apart from the measured markers - so the list cannot grow in silence.
                    markers_counted['not-asked'] = markers_counted.get('not-asked', 0)
                    owed_seen.append(card)
                    print('%s LANDED_MARKER_ABSENT card=%s owed_by=%s' % (label, card, owed[card]))
                else:
                    findings.append('%s MARKER_MISSING %s says landed and no marker line exists: the claim cannot be '
                                    're-measured from here and nobody is told where it can be' % (label, card))
            elif av not in AVAILABILITY:
                findings.append('%s MARKER_UNKNOWN %s marker availability=%r: say `named` (the coordinate is here), '
                                '`named-in-private-key` (the file is here, the tree it resolves in is in the private '
                                'key) or `private-record` (and name it), not a blank'
                                % (label, card, av))
        b = build.get(card)
        verdict = (b.get('build') or '').strip() if b else 'not-asked'
        mv = (b.get('marker') or '').strip() if b else ''
        if mv:
            if mv == 'not-needed' and verdict not in ('built', 'recorded'):
                findings.append('%s MARKER_NOT_NEEDED_WITHOUT_BUILD %s marker=not-needed and its build is %r: '
                                'not-needed is a scope decision taken because a compiler already answered, not a way '
                                'to leave the question unasked' % (label, card, verdict))
            if mv in MARKER_STATES:
                markers_counted[mv] += 1
            else:
                findings.append('%s MARKER_STATE_UNKNOWN %s marker=%r: say present, absent, not-measured, '
                                'not-needed (a scope decision: the row already carries a build verdict) or not-asked '
                                '(a gap: nobody asked) - a state outside the vocabulary is how one word came to mean '
                                'two things' % (label, card, mv))
        ts = norm(stamp(r))
        at_or_after = bool(ts) and ts >= norm(cutoff)
        if at_or_after:
            after += 1
        else:
            before += 1
        if verdict == 'built-red':
            findings.append('%s LANDED_BUILT_RED %s status=%s and its build failed at %s: a row whose bytes do not '
                            'compile may not read as landed' % (label, card, status, (b.get('tree') or '?')))
            counted['built-red'] += 1
            continue
        if verdict in ('built', 'recorded'):
            # 2027-01-01 (desk probe, main): a cell named `build` that no gate reads is prose wearing a
            # measurement's name - and the day it disagrees with what_ran nobody notices. So the cell is
            # read here too. Only COORDINATES are compared: the two records may legitimately say different
            # things in words (one says what ran, the other what was seen), but the sha they name must be
            # the same tree. An empty cell is not a finding: the built file answers for that row.
            bcell = (r.get('build') or '').strip()
            if bcell:
                ccoord = coordinate(bcell)
                wcoord = coordinate(b.get('what_ran') or '')
                if not ccoord:
                    findings.append('%s LANDED_BUILT_CELL_NO_COORDINATE %s build=%r: the cell says a build '
                                    'happened and names no coordinate; a verdict about some tree is not a verdict '
                                    'about this row\'s tree' % (label, card, bcell))
                elif wcoord and not same_coordinate(ccoord, wcoord):
                    findings.append('%s LANDED_BUILT_COORDINATE_MISMATCH %s build=%r vs what_ran names %s: the '
                                    'words may differ, the coordinate may not' % (label, card, bcell, wcoord))
            counted[verdict] += 1
            continue
        # 2026-12-31 (desk cut, main): `not-asked` counts only the rows NOBODY ASKED. It used to be incremented here,
        # before the DISPATCH `build=` axis was read, so a row that answers on its own row sat inside a number glossed
        # "no compiler has seen them" - the gap-reads-as-a-decision failure. A row that answers is counted apart and
        # printed with its own count; the parts must sum to landed_rows on every run.
        # 2026-12-31 (main): the ledger had no column for "did it build", so a row saying `landed` was asked for a
        # verdict the ledger could not hold. The axis exists now, on the DISPATCH row: `build=`.
        #   green run=<ref>        passes - and ONLY with the run named, because a green from another tree is the
        #                          LANDED_BUILT defect with one more field;
        #   green (no run)         red - a verdict about some other tree;
        #   unmeasured reason=<x>  passes - an unmeasured build stated with its reason is information, not a gap;
        #   nothing at all         red, as before.
        axis = (r.get('build') or '').strip()
        # A row that ANSWERS on its own row is counted apart wherever it was written, because the answer is not a
        # gap. `not-asked` is incremented on the fall-through only, so the parts sum to landed_rows on every run.
        if axis.startswith('unmeasured') and 'reason=' in axis:
            counted['stated-unmeasured'] += 1
            print('%s LANDED_BUILD_UNMEASURED %s build=%s' % (label, card, axis))
            continue
        if axis.startswith('green') and 'run=' in axis:
            runval = axis.split('run=', 1)[1]
            if not coordinate(runval):
                findings.append('%s LANDED_BUILD_GREEN_RUN_NOT_A_COORDINATE %s build=%r: run= must name the tree '
                                'the green was measured on - a sha (7+ hex, bare or in <...>) or a refs/ path; '
                                'any other text is a green about no tree in particular' % (label, card, axis))
                counted['not-asked'] += 1
                continue
            counted['stated-green'] += 1
            print('%s LANDED_BUILD_GREEN %s build=%s' % (label, card, axis))
            continue
        if at_or_after:
            if axis.startswith('green'):
                findings.append('%s LANDED_BUILD_GREEN_WITHOUT_RUN %s build=%r: a green that does not name the run '
                                'at its own tree is a verdict about some other tree' % (label, card, axis))
                counted['not-asked'] += 1
                continue
            counted['not-asked'] += 1
            findings.append('%s LANDED_NOT_BUILT %s status=%s written %s and no build verdict exists: from the '
                            'cutoff that row is `pushed-unbuilt`, not `landed`' % (label, card, status, ts))
        else:
            counted['not-asked'] += 1
            print('%s LANDED_NOT_BUILT_BEFORE_CUTOFF %s status=%s written %s: counted, not failed - the row was '
                  'written under the old contract and the count is the finding' % (label, card, status, ts or 'undated'))
    return counted, findings, markers_counted


def selftest():
    cases = []
    d = ('card\tdispatched_at\tstatus\n'
         'a\t2026-12-28T20:00:00+03:00\tlanded\n')
    b = 'card\ttree\tbuild\tmembership\na\tgorav\tbuilt\twhole-target\n'
    cases.append(('a landed row that was built passes', d, b, 0, 0))
    b2 = 'card\ttree\tbuild\tmembership\na\tgorav\tbuilt-red\t-\n'
    cases.append(('a landed row whose build failed is red', d, b2, 1, 0))
    b3 = 'card\ttree\tbuild\tmembership\na\tgorav\tnot-asked\t-\n'
    cases.append(('a landed row written after the cutoff with no build verdict is red', d, b3, 1, 1))
    d_old = 'card\tdispatched_at\tstatus\na\t2026-12-20T18:00:00+03:00\tlanded\n'
    cases.append(('a landed row written before the cutoff with no build verdict is counted, not failed', d_old, b3, 0, 1))
    b4 = 'card\ttree\tbuild\tmembership\na\tgorav\tbuilt\t-\n'
    cases.append(('a built cell with no membership is red, whatever the module did', d, b4, 1, -1))
    b5 = 'card\ttree\tbuild\tmembership\na\tgorav\tbuilt\texcluded\n'
    cases.append(('a built cell for a file the target excludes is red', d, b5, 1, -1))
    # The marker vocabulary (main, 2026-12-29 11:06): `not-needed` is a scope decision taken because a compiler already
    # answered, so it may only stand beside a build verdict. Beside `not-asked` it is the same gap wearing a decision's
    # word, and this arm is what keeps the two words from becoming one again.
    b6 = 'card\ttree\tbuild\tmembership\tmarker\na\tgorav\tnot-asked\t-\tnot-needed\n'
    cases.append(('not-needed beside no build verdict is red: it is a scope word, not a way to skip the question',
                  d_old, b6, 1, 1))
    b7 = 'card\ttree\tbuild\tmembership\tmarker\na\tgorav\tbuilt\twhole-target\tnot-needed\n'
    cases.append(('not-needed beside a build verdict passes', d, b7, 0, 0))
    b8 = 'card\ttree\tbuild\tmembership\tmarker\na\tgorav\tbuilt\twhole-target\tnot-asked-please\n'
    cases.append(('a marker value outside the vocabulary is red', d, b8, 1, 0))
    # 2026-12-31 (desk cut): the four arms the cut input specifies. Three of them need a DISPATCH row that carries the
    # `build=` axis, so the fixture grows a column; the fourth is the parts-sum on the corpus, which is the invariant
    # the line has to hold on every run - built + stated_unmeasured (+ stated_green) + not_asked = landed_rows.
    d_ax = ('card\tdispatched_at\tstatus\tbuild\n'
            'a\t2026-12-28T20:00:00+03:00\tlanded\t%s\n')
    b_none = 'card\ttree\tbuild\tmembership\n'
    cases.append(('a landed row that states build=unmeasured reason= is counted apart, not as not-asked',
                  d_ax % 'unmeasured reason=x', b_none, 0, 0, 1, 0))
    cases.append(('a landed row that states build=green run= is counted apart, not as not-asked',
                  d_ax % 'green run=abc1234', b_none, 0, 0, 0, 1))
    # 2027-01-01 (desk probe, main): `run=` was a substring test - `run=nothing` read as a named run.
    # The two arms below are the two directions: text that names no tree is red, a coordinate is green.
    cases.append(('a green whose run= names no coordinate is red, and is not counted as stated',
                  d_ax % 'green run=nothing', b_none, 1, 1, 0, 0))
    cases.append(('a green whose run= is a refs/ path passes',
                  d_ax % 'green run=refs/heads/lane/grain', b_none, 0, 0, 0, 1))
    # 2027-01-01: a `build` cell on a row the built file already judged is read too. Words may differ,
    # coordinates may not.
    d_built = ('card\tdispatched_at\tstatus\tbuild\n'
               'a\t2026-12-28T20:00:00+03:00\tlanded\t%s\n')
    b_sha = ('card\ttree\tbuild\tmembership\twhat_ran\n'
             'a\tgorav\tbuilt\twhole-target\tswift build rc=0 at abc1234, 31.9 s\n')
    cases.append(('a built row whose cell names the same coordinate as what_ran passes',
                  d_built % 'green run=abc1234 24 PASS', b_sha, 0, 0, 0, 0))
    cases.append(('a built row whose cell names no coordinate is red',
                  d_built % 'green product=x run=24 PASS', b_sha, 1, 0, 0, 0))
    cases.append(('a built row whose cell names a different coordinate than what_ran is red',
                  d_built % 'green run=def5678', b_sha, 1, 0, 0, 0))
    cases.append(('a built row with an empty cell is not a finding: the built file answers for it',
                  d_built % '', b_sha, 0, 0, 0, 0))
    cases.append(('a landed row with an empty build cell is still not-asked and still red',
                  d_ax % '', b_none, 1, 1, 0, 0))
    ok = True
    for case in cases:
        name, dispatch, built, want_rc, want_counted = case[:5]
        want_stated = case[5] if len(case) > 5 else 0
        want_green = case[6] if len(case) > 6 else 0
        dd = tempfile.mkdtemp()
        dp, bp = os.path.join(dd, 'd.tsv'), os.path.join(dd, 'b.tsv')
        io.open(dp, 'w', encoding='utf-8').write(dispatch)
        io.open(bp, 'w', encoding='utf-8').write(built)
        out = subprocess.run([sys.executable, __file__, '--dispatch', dp, '--built', bp,
                              '--cutoff', '2026-12-28T19:00:00+03:00', '--no-markers'], capture_output=True, text=True)
        counted, findings, _m = judge(read_dispatch(dp), read_tsv(bp)[1], '2026-12-28T19:00:00+03:00', 'T')
        got_counted = counted['not-asked'] if counted else -1
        got_stated = counted['stated-unmeasured'] if counted else -1
        got_green = counted['stated-green'] if counted else -1
        good = (out.returncode == want_rc and got_counted == want_counted
                and (counted is None or (got_stated == want_stated and got_green == want_green)))
        print('%s %s (rc=%d want %d, not_asked=%d want %d, stated_unmeasured=%d want %d, stated_green=%d want %d)'
              % ('OK  ' if good else 'FAIL', name, out.returncode, want_rc, got_counted, want_counted,
                 got_stated, want_stated, got_green, want_green))
        ok = ok and good
    # The corpus arm: the parts must sum to landed_rows on the real files, whatever the numbers are that day.
    real = subprocess.run([sys.executable, __file__], capture_output=True, text=True, cwd=os.getcwd())
    line = [l for l in real.stdout.splitlines() if l.startswith('LANDED_BUILT_OK')]
    if line:
        import re as _re
        n = dict((k, int(v)) for k, v in _re.findall(r'(landed_rows|not_asked|stated_unmeasured|stated_green)=(\d+)', line[-1]))
        built_file = sum(1 for r in read_tsv(os.path.join('docs', 'LANDED-UNBUILT-20261228.tsv'))[1]
                         if (r.get('build') or '') in ('built', 'recorded'))
        parts = built_file + n.get('stated_unmeasured', 0) + n.get('stated_green', 0) + n.get('not_asked', 0)
        good = parts == n.get('landed_rows', -1)
        print('%s the corpus parts sum to landed_rows (built_file=%d + stated_unmeasured=%d + stated_green=%d + '
              'not_asked=%d = %d, landed_rows=%d)'
              % ('OK  ' if good else 'FAIL', built_file, n.get('stated_unmeasured', 0), n.get('stated_green', 0),
                 n.get('not_asked', 0), parts, n.get('landed_rows', -1)))
        ok = ok and good
    else:
        print('FAIL the corpus arm could not read a LANDED_BUILT_OK line: %r' % real.stdout[-200:])
        ok = False
    print('SELFTEST_OK cases=%d' % (len(cases) + 1) if ok else 'SELFTEST_RED')
    return 0 if ok else 1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dispatch', default='docs/DISPATCH.tsv')
    ap.add_argument('--built', default=None)
    ap.add_argument('--cutoff', default='2026-12-28T19:00:00+03:00')
    ap.add_argument('--markers', default=None)
    ap.add_argument('--no-markers', action='store_true', help='skip the marker check (self-tests only)')
    ap.add_argument('--selftest', action='store_true')
    a = ap.parse_args()
    if a.selftest:
        return selftest()
    built_path = a.built
    if not built_path:
        cands = sorted(f for f in os.listdir('docs') if f.startswith('LANDED-UNBUILT-') and f.endswith('.tsv'))
        if not cands:
            print('LANDED_BUILT_NOT_MEASURED no build file in docs/: the landed rows were never asked the question')
            return 3
        built_path = os.path.join('docs', cands[-1])
    if not os.path.exists(built_path):
        print('LANDED_BUILT_NOT_MEASURED %s does not exist' % built_path)
        return 3
    markers = None
    owed = {}
    markers_path = None if a.no_markers else a.markers
    marker_files, other_tables, other_cards = [], [], set()
    if markers_path:
        if os.path.exists(markers_path):
            markers = read_tsv(markers_path)[1]
        else:
            print('LANDED_MARKERS_NOT_MEASURED %s does not exist' % markers_path)
            return 3
    elif not a.no_markers:
        # 2026-12-31 (main): select by SCHEMA, never by name. `cands[-1]` picked LANDED-MARKERS-MEASURED-20261229.tsv,
        # which carries card,question,answer - the measurement of four markers - while the ledger of every landed
        # row's marker is card,tree,file. Alphabetical order put a different table last, and 14 of the 18 landed
        # rows were asked the marker question against a file that never carried their line. A table this gate cannot
        # recognise is named, and a ledger it cannot find is NOT_MEASURED rather than a quiet pass.
        for f in sorted(os.listdir('docs')):
            if not (f.startswith('LANDED-MARKERS-') and f.endswith('.tsv')):
                continue
            try:
                hdr, rows = read_tsv(os.path.join('docs', f))
            except Exception:
                continue
            cols = set(c.strip() for c in (hdr or []))
            if {'card', 'tree', 'file'} <= cols:
                marker_files.append((os.path.join('docs', f), rows))
            else:
                other_tables.append(os.path.join('docs', f))
                other_cards.update((r.get('card') or '').strip() for r in rows if (r.get('card') or '').strip())
        markers = [r for _p, rows in marker_files for r in rows] if marker_files else None
        # 2026-12-31 (main): a landed row with no marker line is one of TWO states, not one. Declared - the row says
        # who owes the marker - passes and is printed with its owner, because a debt with a name is a debt somebody
        # can close; undeclared is red, as before. Writing the marker itself is not this gate's job: it is another
        # seat's knowledge, and a gate that invents markers is a gate measuring its own imagination.
        OWED = os.path.join('docs', 'LANDED-MARKERS-OWED.tsv')
        if os.path.exists(OWED):
            _hdr, owed_rows = read_tsv(OWED)
            for r in owed_rows:
                c = (r.get('card') or '').strip()
                if not c:
                    continue
                owed[c] = (r.get('owed_by') or 'unknown').strip() or 'unknown'
        else:
            print('LANDED_MARKERS_OWED_NOT_MEASURED %s does not exist, so every missing marker is undeclared' % OWED)
        if markers is None:
            print('LANDED_MARKERS_NOT_MEASURED no marker ledger: %d LANDED-MARKERS file(s) in docs/, none carrying '
                  'card,tree,file; %d carry another schema (%s). A marker table this gate cannot read is not a pass.'
                  % (len(other_tables), len(other_tables), ','.join(os.path.basename(p) for p in other_tables) or 'none'))
            return 3
    dispatch_rows = read_dispatch(a.dispatch)
    if markers is not None:
        # The three numbers that were missing this morning, on the line where the marker question is asked: how many
        # rows claim a landing, how many the ledger actually carries, and how many are therefore unasked.
        _landed = set((r.get('card') or '').strip() for r in dispatch_rows
                      if (r.get('status') or '').strip() == 'landed')
        _landed.discard('')
        _ledger = set((r.get('card') or '').strip() for r in markers)
        _ledger.discard('')
        print('LANDED_MARKER_LEDGER landed=%d ledger_cards=%d measured_cards=%d not_in_marker_ledger=%d files=%s'
              % (len(_landed), len(_ledger), len(other_cards), len(_landed - _ledger),
                 ','.join(os.path.basename(p) for p, _ in marker_files)))
    built_rows = read_tsv(built_path)[1]
    counted, findings, markers_counted = judge(dispatch_rows, built_rows, a.cutoff, 'DISPATCH.tsv', markers, owed)
    if counted is None:
        for f in findings:
            print(f)
        print('LANDED_BUILT_RED findings=%d' % len(findings))
        return 1
    total = sum(counted.values())
    if markers is not None:
        # Every value the vocabulary allows is printed, and anything else is counted as `other`, so the parts always
        # sum to the whole: a summary whose parts do not add up makes the reader do arithmetic to find the rows that
        # went missing, which is how a row stops being looked at.
        counts = dict((v, 0) for v in AVAILABILITY)
        other = 0
        for m in markers:
            v = (m.get('availability') or '').strip()
            if v in counts:
                counts[v] += 1
            else:
                other += 1
        print('LANDED_MARKERS %s other=%d rows=%d - named means the coordinate is in this file; named-in-private-key '
              'means the file and the marker are here and the tree they resolve in is in the private key'
              % (' '.join('%s=%d' % (v.replace('-', '_'), counts[v]) for v in AVAILABILITY), other, len(markers)))
    # The gloss line carries every part too (main, 2026-12-31): it is read BEFORE the verdict line, so a summary that
    # does not add up here is the same asserted total one line earlier. `built` and `recorded` are printed apart
    # because they are different facts - a compiler saw the bytes, versus the record says so - and the verdict line
    # carries that same split rather than summing them back together.
    print('LANDED_BUILT landed_rows=%d built=%d built_red=%d recorded=%d stated_unmeasured=%d stated_green=%d '
          'not_asked=%d cutoff=%s built_file=%s - not_asked is a count, not a pass: those rows are in the tree and no '
          'compiler has seen them'
          % (total, counted['built'], counted['built-red'], counted['recorded'], counted['stated-unmeasured'],
             counted['stated-green'], counted['not-asked'], a.cutoff, os.path.basename(built_path)))
    print('LANDED_MARKER_QUESTION %s - present/absent are measurements of the coordinate the landing names; '
          'not-measured says no instrument here could look and names the one that could; not-needed is a scope '
          'decision (a build verdict already answers the row) and not-asked is a GAP - nobody asked. They are counted '
          'apart on purpose: one word for both is how a gap reads as a decision'
          % ' '.join('%s=%d' % (v.replace('-', '_'), markers_counted[v]) for v in MARKER_STATES))
    for f in findings:
        print(f)
    if findings:
        print('LANDED_BUILT_RED landed_rows=%d findings=%d' % (total, len(findings)))
        return 1
    # The parts must sum to landed_rows, and the line says so by construction: built + recorded + stated_unmeasured
    # + stated_green + not_asked = landed_rows. `15` may not survive here, and neither may a part printed only when it
    # is non-zero: a reader who does not see a field cannot tell "zero" from "absent" (main, 2026-12-31).
    # Every part on the line, always (main, 2026-12-31): a total that carries only some of its parts is an asserted
    # sum, and the day the code and the line disagree the line looks right. A reader must be able to add it up here.
    print('LANDED_BUILT_OK landed_rows=%d built=%d recorded=%d stated_unmeasured=%d stated_green=%d not_asked=%d '
          'findings=0'
          % (total, counted['built'], counted['recorded'], counted['stated-unmeasured'],
             counted['stated-green'], counted['not-asked']))
    return 0


if __name__ == '__main__':
    sys.exit(main())
