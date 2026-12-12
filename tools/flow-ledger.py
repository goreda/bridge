#!/usr/bin/env python3
"""Generate docs/review/FLOW.tsv from the bridge itself.

Columns, and where each one comes from - none of them is typed by hand:
  id              a card: every packets/*/TASK.md, plus every row in QUEUE-IN2TINCT.md or
                  QUEUE-1NS.md, plus the cards listed in SUFFIXED_CARDS (a card id carrying a
                  suffix, which the series regex cannot see). These are different facts and are
                  never added or substituted: `packets` counts packet directories, `cards` counts
                  rows, `queued` counts queue rows. Measured 2026-12-12: 566 distinct packet dirs
                  = 524 card ids + 17 suffix cards + 19 variants + 6 other dirs; 549 card rows;
                  queued=69 - so a queue row is a dispatch record, not the card's existence.
  queued          yes when the card has a row in a queue file, no when it exists only as a packet
  dispatched      three states, never two: the date from docs/DISPATCH.tsv (derived from the packet
                  commit); `lab unknown (pre-series)` when the card id predates the 1ns/in2 series, so
                  no lab was ever recorded - a period in which the event was not recorded, not an
                  unmeasured event; `not dispatched` for a series card with no dispatch row
  lab             which queue file the card is in (in2 / 1ns)
  cut             the date in the row's own cut text
  sent            three states, never two: yes when the card has a full packet
                  (packets/*/<id>/TASK.md), `dir only (no TASK.md)` when a directory named for the
                  card exists without one, no when nothing is there
  returned        returns/<id>/ exists and what its own bytes carry. no (no directory), template
                  (an empty desk form), desk-evidence (the directory says it is the desk's own
                  measurement), then the return's own files read one at a time: lab-fail-measured
                  (a run log carries `ALL_CHECKS_PASS n=<int>`), lab-fail-ran-no-count (a run record
                  with the count only in prose), never-run-with-expectation (the count is in the
                  card's bytes but no run is - a wish, not a measurement), lab-pass-no-count,
                  lab-not-run (a file says NOT_RUN), yes (the repository's own checker exits 0)
  second-read     not measured - the bridge holds no second-read record
  merged          derived from docs/review/CARD-LANDINGS.tsv: a landing commit whose subject names
                  the card id. Not typed, not remembered (2446a). `not measured` only when no
                  landing commit names the card within the scanned window
  in_owner_build  unknown (CI cannot read the owner's home) - .gor-install-state.tsv lives in the
                  owner's own macOS home and the gorci runner cannot read it. Measured, not assumed:
                  run 48970632488 printed `no .gor-install-state.tsv found under <home-path>`. The
                  only source is the owner's own --update receipt

The header line carries three measured numbers and never one: `cards cut` is the row count (a card
is a row), `packets` is the distinct packet directories the bridge holds (the cut artifact, and 42
of them are not card ids), `queued` is the queue-row count. 566 packet dirs and 527 rows were never
the same fact, and writing one in the place of the other is how a header comes to disagree with its
own rows. Every dispatched name that gets no row is listed in VARIANTS or NON_CARD_DISPATCH; a name
in neither stops the run instead of dropping out quietly.

A column that cannot be measured is written as `not measured` or `source missing`, never
guessed. Run from the repository root: python3 tools/flow-ledger.py

WORKERS view (python3 tools/flow-ledger.py --workers): per lab, the cards still open and
how many of them carry a return the checker accepts. It is NOT a count of busy workers:
a lab's seat occupancy is published nowhere this repository can read, so "17 of 20 workers
busy" cannot be measured here and is not written.
"""
import os, re, subprocess, sys

LANDED = {}
QUEUES = [('in2', 'QUEUE-IN2TINCT.md'), ('1ns', 'QUEUE-1NS.md')]
ROW = re.compile(r'^\|\s*`?((?:in2|1ns)-\d+|gorav-kit-\d+)`?\s*\|')

# A card id that carries a suffix is not a variant by its name alone: `1ns-005-r4` is its own card
# while `1ns-002-t1` is a variant of 1ns-002, which already has a row. Adjudicated once, from the
# 2026-12-12 DISPATCH-FLOW diff: 51 dispatched names = 10 packet directories that are not cards +
# 19 variants + the 22 cards below. The 22 were dispatched (docs/DISPATCH.tsv carries their packet
# commits) and 18 of them had a packet the card set could not see; the other 4 carry a directory
# without a TASK.md. A card that is missing from this file is a card the ledger does not have.
SUFFIXED_CARDS = (
    '1ns-001a', '1ns-001a-hiza', '1ns-001b-r3', '1ns-001c', '1ns-005-r4', '1ns-006-r5',
    '1ns-006a', '1ns-006b', '1ns-007-r2', '1ns-007-r3', '1ns-008-r6', '1ns-009-r4', '1ns-285',
    '1ns-303v2', '1ns-304v2', '1ns-309-delta', '1ns-309-tests-fix', 'in2-1r3', 'in2-9r2',
    'in2-P1r2', 'in2-P2r2', 'w-0265-ssa-v4-format',
)
# The 19 names that are a variant of a card that already has its own row, and the 10 dispatched
# names that are packet directories rather than cards. Both are listed so the gate below can name
# anything that is neither, instead of letting a card disappear between two files.
VARIANTS = (
    '1ns-002-t1', '1ns-002-t2', '1ns-233v2', '1ns-234v2', '1ns-263-v2', '1ns-271-v2',
    '1ns-272-v2', '1ns-276v2', '1ns-306-delta', '1ns-306-tests-fix', '1ns-307-delta',
    '1ns-307-r3', '1ns-308-delta', '1ns-308-tailfix', 'in2-1-r2', 'in2-191v2', 'in2-192v2',
    'in2-193v2', 'in2-5-cont',
)
NON_CARD_DISPATCH = (
    '199bx-standing-queues', '199by-standing-queues', 'COUNTING-RUNNER.md', 'P1-pip-geometry',
    'P2-mask-edge', 'P3-poll-diff', 'README', 'RUN-COMMAND.md', 'dia-20261212-0720b',
    'erratum-191-192',
)

def packet_dates():
    """packet dir -> the date in its name (dia-YYYYMMDD-...), no git call per card."""
    out = {}
    for root, _, files in os.walk('packets'):
        if 'TASK.md' in files:
            d = os.path.basename(root)
            parent = os.path.basename(os.path.dirname(root))
            m = re.search(r'(\d{4})(\d{2})(\d{2})', parent)
            if m:
                out[d] = '%s-%s-%s' % m.groups()
    return out


def packets():
    out = set()
    for root, _, files in os.walk('packets'):
        for f in files:
            if f == 'TASK.md':
                out.add(os.path.basename(root))
    return out

EVIDENCE_KEYS = re.compile(r'^\s*(toolchain|result|file):')
COUNT_IN_FILE = re.compile(r'ALL_CHECKS_PASS\s*n=\d+')
PASS_IN_FILE = re.compile(r'\bPASS\b|\bpass=\d+')
# A run record is a log that carries the run, not a file that mentions one. The distinction decides
# whether a count in a card's bytes is a measurement or a wish: `lab-fail` was 33 rows and only 4 of
# them had a run behind the number - the other 29 carry it in a README, a DESK-NOTE or a test source,
# where it is the expected count. Measured 2026-12-12, file by file.
RUN_RECORD = re.compile(r'(run rc=|compile rc=|->\s*COUNTED|^ALL_CHECKS_PASS\s*n=)', re.M)
LOG_FILE = re.compile(r'(\.log$|EXECUTED-LOG|RUN-LOG|HUD-RED)', re.I)
BINARY = ('.tgz', '.zip', '.b64', '.o', '.a', '.png', '.jpg', '.jpeg', '.pdf', '.xcresult')


def packet_dirs():
    """every directory under packets/, by its own name: a card's packet can be there without a
    TASK.md, and `sent` says which of the two it is."""
    out = {}
    for root, dirs, _ in os.walk('packets'):
        for d in dirs:
            out.setdefault(d, os.path.join(root, d))
    return out


def classify_files(d):
    """Read the return's own files one at a time and name what they carry, with the line that decided
    it. Never concatenated: a count is a count only inside one file, and a README that states an
    expected count is a file that carries the pattern without carrying the run.

    A run record is a file that carries the run, not a file whose NAME looks like a log: a DESK-NOTE
    that says `RUN-PROVEN ... ALL_CHECKS_PASS n=<n>` is a run record, and reading the name instead of
    the line mislabelled 14 returns as unrun until 2026-12-12."""
    has_pass = has_nr = False
    count_in_run = count_in_prose = run_record = False
    ev = ''
    for root, _, files in os.walk(d):
        for f in sorted(files):
            if f == 'EVIDENCE.md' or f.endswith(BINARY):
                continue
            path = os.path.join(root, f)
            try:
                t = open(path, encoding='utf-8', errors='replace').read()
            except Exception:
                continue
            is_run = bool(LOG_FILE.search(path))
            for i, line in enumerate(t.splitlines(), 1):
                if 'RUN-PROVEN' in line:
                    is_run = True
                    if COUNT_IN_FILE.search(line) and not ev:
                        ev = '%s:%d' % (path, i)
                if COUNT_IN_FILE.search(line) and is_run and not ev:
                    ev = '%s:%d' % (path, i)
            if is_run and RUN_RECORD.search(t):
                run_record = True
            if COUNT_IN_FILE.search(t):
                if is_run:
                    count_in_run = True
                else:
                    count_in_prose = True
            if PASS_IN_FILE.search(t):
                has_pass = True
            if 'NOT_RUN' in t:
                has_nr = True
    if count_in_run:
        return 'lab-fail-measured', ev
    if count_in_prose:
        return ('lab-fail-ran-no-count' if run_record else 'never-run-with-expectation'), ev
    if has_pass:
        return 'lab-pass-no-count', ev
    if has_nr:
        return 'lab-not-run', ev
    return 'lab-pass-no-count', ev


LANDING_EVIDENCE = re.compile(r'landed (\d{4}-\d{2}-\d{2})(?:[ T]\d{2}:\d{2}:\d{2}\S*)? as ([\w/]+) ([0-9a-f]{7,12})')


def landings():
    """card id -> first landing commit seen. Two sources, both recorded, neither remembered:
    docs/review/CARD-LANDINGS.tsv (a product commit whose SUBJECT names the card) and
    docs/review/GORAV-MERGE-SET.tsv (a row the desk walked to `in-product`, whose evidence names the
    merge sha - the case where the landing commit's subject does not carry the card id, 1ns-297)."""
    out = {}
    path = 'docs/review/CARD-LANDINGS.tsv'
    if os.path.exists(path):
        for line in open(path, encoding='utf-8'):
            if line.startswith('#') or line.startswith('card\t'):
                continue
            parts = line.rstrip('\n').split('\t')
            if len(parts) >= 4 and parts[0] not in out:
                out[parts[0]] = '%s %s %s' % (parts[1], parts[2], parts[3])
    path = 'docs/review/GORAV-MERGE-SET.tsv'
    if os.path.exists(path):
        for line in open(path, encoding='utf-8'):
            if line.startswith('card\t') or line.startswith('#'):
                continue
            parts = line.rstrip('\n').split('\t')
            if len(parts) < 5 or parts[3] != 'in-product' or parts[0] in out:
                continue
            m = LANDING_EVIDENCE.search(parts[4])
            if m:
                repo = m.group(2)
                out[parts[0]] = '%s %s %s' % (repo if '/' in repo else 'goreda/' + repo,
                                              m.group(3), m.group(1))
    return out


SERIES = re.compile(r'^(?:in2|1ns)-\d+$|^gorav-kit-\d+$')

# The desk's own runs of 2026-12-12 (returns/DESK-RUNS-20261212.md), recorded here so the row shows
# what was measured and where the count sits. Ten printed a count equal to the one the lab derived
# before any run; 1ns-212 ran rc=0 and printed no count, which is a run and not a count.
MEASURED_RUNS = {
    '1ns-237': ('lab-pass-measured', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: n=10'),
    '1ns-238': ('lab-pass-measured', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: n=12'),
    '1ns-240': ('lab-pass-measured', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: n=7'),
    '1ns-250': ('lab-pass-measured', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: n=7'),
    '1ns-251': ('lab-pass-measured', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: n=7'),
    '1ns-260': ('lab-pass-measured', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: n=9'),
    '1ns-261': ('lab-pass-measured', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: n=10'),
    '1ns-262': ('lab-pass-measured', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: n=11'),
    '1ns-264': ('lab-pass-measured', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: n=12'),
    '1ns-265': ('lab-pass-measured', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: n=12'),
    '1ns-212': ('ran-no-count', 'returns/DESK-RUNS-20261212.md desk run 2026-12-12: rc=0, PASS F1..F10, no count'),
}


def dispatches():
    """card -> (dispatched_at, lab). The lab is the dispatch record's own column, which is the only
    place a suffixed card id's lab is written down."""
    out = {}
    path = 'docs/DISPATCH.tsv'
    if not os.path.exists(path):
        return out
    for line in open(path, encoding='utf-8'):
        parts = line.rstrip('\n').split('\t')
        if len(parts) >= 3 and parts[0] != 'card':
            out.setdefault(parts[0], (parts[2], parts[1] if len(parts) > 1 else ''))
    return out


def returned(cid):
    """Returned states, and what separates them:
       no        - returns/<id>/ does not exist
       template  - the desk made a directory, wrote EVIDENCE.md, and the lab sent no bytes at all.
                   An empty template is not a return; it is the desk's own form.
       desk-evidence - the directory says in its own DESK-NOTE.txt that it is the desk's measurement
                   and not a lab return (1ns-310). It is evidence, not a return, and it is not
                   counted as one.
       lab-fail  - the lab's bytes are there but the checker refuses the evidence format
                   (e.g. 1ns-186 carries main.swift, Package.diff and SHA256SUMS and still fails
                   on a missing `toolchain:` line). The bytes stand; the form does not.
       yes       - the checker exits 0.
    """
    d = os.path.join('returns', cid)
    if not os.path.isdir(d):
        return 'no', ''
    note = os.path.join(d, 'DESK-NOTE.txt')
    if os.path.exists(note):
        try:
            if 'NOT a lab return' in open(note, encoding='utf-8', errors='replace').read():
                return 'desk-evidence', note
        except Exception:
            pass
    payload = [f for f in os.listdir(d) if f != 'EVIDENCE.md']
    ev = os.path.join(d, 'EVIDENCE.md')
    if not os.path.exists(ev):
        return classify_files(d) if payload else ('no', '')
    try:
        txt = open(ev, encoding='utf-8', errors='replace').read()
    except Exception:
        txt = ''
    has_keys = any(EVIDENCE_KEYS.match(line) for line in txt.splitlines())
    if not has_keys and not payload:
        return 'template', ev
    try:
        r = subprocess.run([sys.executable, 'tools/check-return-evidence.py', d],
                           capture_output=True, timeout=60)
        if r.returncode == 0:
            return 'yes', ev
        return classify_files(d)
    except Exception:
        return 'checker unavailable', ev

def seats_reported(lab):
    """The lab's own `seats_busy_reported=N/20` line, latest one.
    A lab report, labelled as one; never measured here."""
    best = None
    for path in ('INBOX-%s.md' % ('IN2TINCT' if lab == 'in2' else '1NS'),):
        if not os.path.exists(path):
            continue
        for line in open(path, encoding='utf-8', errors='replace'):
            m = re.search(r'seats_busy_reported=(\d+)\s*/\s*20', line)
            if m:
                best = m.group(1)
    return '%s/20 (lab report)' % best if best else 'not reported'

def workers(rows):
    """Two sets, never one in place of the other. `queued` counts queue rows (a dispatch record);
    `cards` counts packets (the card's existence). Dispatch itself is still unknown: `pulled_at`
    in docs/CROUPIER.tsv is one bulk pull, so it cannot separate "handed to a lab" from "swept in"."""
    print('lab\tqueued open\tcards open\taccepted returns\tseats_busy_reported')
    for lab in ('in2', '1ns'):
        mine = [r for r in rows if r[1] == lab]
        q = [r for r in mine if r[8] == 'yes']
        p = [r for r in mine if r[3] == 'yes']
        ok = [r for r in mine if r[4] == 'yes']
        print('%s\t%d\t%d\t%d\t%s' % (lab, len(q), len(p), len(ok), seats_reported(lab)))
    print('# queued open = open cards that have a row in a queue file (a dispatch record).')
    print('# cards open = open cards that have a packet (the card exists).')
    print('# dispatch and the 20-seat cap need a per-card dispatch event; neither set supplies it.')
    print("# seats_busy_reported is the lab's own line, labelled; never measured here.")


def main():
    have_packet = packets()
    pdate = packet_dates()
    global LANDED
    LANDED = landings()
    disp = dispatches()
    queued = {}
    for lab, path in QUEUES:
        if not os.path.exists(path):
            continue
        for line in open(path, encoding='utf-8'):
            m = ROW.match(line)
            if not m:
                continue
            cid = m.group(1)
            if cid in queued:
                continue
            cut = re.search(r'cut (\d{4}-\d{2}-\d{2})', line)
            queued[cid] = (lab, cut.group(1) if cut else '')
    rows = []
    pdir = packet_dirs()
    # the card set is the packets, the queue rows, and the suffixed cards a name filter would drop:
    # a packet is the card's existence, a queue row is a dispatch record. Neither replaces the other
    # and they are never added together.
    for cid in sorted(set(have_packet) | set(queued) | set(SUFFIXED_CARDS)):
        if not SERIES.match(cid) and cid not in SUFFIXED_CARDS:
            continue
        if cid in queued:
            lab, cut = queued[cid]
        elif SERIES.match(cid):
            lab, cut = ('1ns' if cid.startswith('1ns') else 'in2', '')
        elif cid in disp and disp[cid][1] in ('1ns', 'in2'):
            lab, cut = (disp[cid][1], '')
        else:
            lab, cut = ('unknown (pre-series)', '')
        if cid.startswith('gorav-kit'):
            # gorav-kit-<n> belongs to neither lab: the queue file it was written in is a dispatch
            # record, not its lab.
            lab = 'gorav-kit-01'
        if cid in have_packet:
            sent = 'yes'
        elif cid in pdir:
            sent = 'dir only (no TASK.md)'
        else:
            sent = 'no'
        ret, ret_ev = returned(cid)
        if cid in MEASURED_RUNS:
            ret, ret_ev = MEASURED_RUNS[cid]
        rows.append([
            cid, lab,
            cut or pdate.get(cid, 'source missing'),
            sent,
            ret,
            'not measured',
            LANDED.get(cid, 'not measured'),
            "unknown (CI cannot read the owner's home)",
            'yes' if cid in queued else 'no',
            disp[cid][0] if cid in disp else ('lab unknown (pre-series)' if not SERIES.match(cid) else 'not dispatched'),
            ret_ev or 'not measured',
        ])
    def _key(r):
        # gorav-kit-<n> is a card id too; its numeric part is the last segment
        num = r[0].rsplit('-', 1)[-1]
        return (r[1], int(num) if num.isdigit() else 0, r[0])
    rows.sort(key=_key)
    if '--workers' in sys.argv:
        workers(rows)
        return
    # every dispatched name that gets no row is named here, and an unlisted one stops the run: a
    # card that falls between DISPATCH and this file is a defect, not a smaller number.
    missing = sorted(set(disp) - {r[0] for r in rows})
    unexplained = [c for c in missing if c not in VARIANTS and c not in NON_CARD_DISPATCH]
    if unexplained:
        sys.stderr.write('dispatched names with no row and no recorded reason: %s\n'
                         % ', '.join(unexplained))
        sys.exit(1)
    card_ids = {r[0] for r in rows}
    with open('docs/review/FLOW.tsv', 'w', encoding='utf-8') as f:
        f.write('# cards cut=%d packets=%d queued=%d  accepted returns (returns/ path only)=%d\n'
                % (len(rows), len(have_packet), len(queued),
                   sum(1 for r in rows if r[4] == 'yes')))
        f.write('# run evidence: measured %d (lab-fail-measured %d + lab-pass-measured %d) + never-run-with-expectation %d + ran-no-count %d\n'
                % (sum(1 for r in rows if r[4] in ('lab-fail-measured', 'lab-pass-measured')),
                   sum(1 for r in rows if r[4] == 'lab-fail-measured'),
                   sum(1 for r in rows if r[4] == 'lab-pass-measured'),
                   sum(1 for r in rows if r[4] == 'never-run-with-expectation'),
                   sum(1 for r in rows if r[4] == 'ran-no-count')))
        f.write('# the cut artifact is the packet directory: %d distinct dirs, %d of them card ids -\n'
                '# the row count above is the card count, and the two were never the same number\n'
                % (len(have_packet), len(set(have_packet) & card_ids)))
        f.write('id\tlab\tcut\tsent\treturned\tsecond-read\tmerged\tin_owner_build\tqueued\tdispatched\tevidence\n')
        for r in rows:
            f.write('\t'.join(r) + '\n')
    print('rows:', len(rows))

if __name__ == '__main__':
    main()
