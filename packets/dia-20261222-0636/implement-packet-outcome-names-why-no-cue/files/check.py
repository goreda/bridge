#!/usr/bin/env python3
"""implement-packet-outcome-names-why-no-cue: the capture must carry every category, and the named read must answer the facts."""
import pathlib
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'correct.txt'
lines = [l.strip() for l in cap.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
calls = [dict(kv.split('=', 1) for kv in l.split()[1:]) for l in lines if l.startswith('CALL ')]
seq = [l for l in lines if l.startswith('SEQ ')]
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


unknown = [c for c in calls if c.get('registered') == 'no']
unselected = [c for c in calls if c.get('registered') == 'yes' and c.get('selected') == 'no']
served = [c for c in calls if c.get('registered') == 'yes' and c.get('selected') == 'yes']
consumed = int(seq[-1].split('=')[1]) if seq and seq[-1].split('=')[1].isdigit() else -1
served_events = sum(int(c['events']) for c in served if c.get('events', '').isdigit())

# Every category must be present: a capture missing one of the two refusal kinds, or missing a
# served call, is not evidence about it, and a rule that only quantifies over the rows it finds
# would pass by saying nothing.
ev = bool(calls) and bool(seq) and consumed > 0 and bool(unknown) and bool(unselected) and bool(served)


def guarded(ok):
    return (not ev) or ok


check('keeps-the-capture-carries-every-category',
      ev,
      'calls=%d unknown=%d unselected=%d served=%d seq=%s consumed=%d'
      % (len(calls), len(unknown), len(unselected), len(served), bool(seq), consumed))

# Rule 2 is asserted here, not taken from the capture's own outcome field: the named read's answer
# has to follow from the row's facts - a stream that is not registered or not selected is refused,
# a selected one answers its events.
read_bad = []
for c in calls:
    reg, sel = c.get('registered'), c.get('selected')
    if reg == 'no' or sel == 'no':
        if c.get('outcome') != 'refused':
            read_bad.append('%s says %s' % (c.get('idx'), c.get('outcome')))
    elif reg == 'yes' and sel == 'yes':
        want = 'events(%s)' % c.get('events', '')
        if c.get('outcome') != want:
            read_bad.append('%s says %s want %s' % (c.get('idx'), c.get('outcome'), want))
check('keeps-the-named-read-answers-the-facts',
      guarded(bool(calls) and not read_bad),
      'packetOutcome answers the facts, not a field: %s' % (', '.join(read_bad) or 'every answer follows its row'))

check('adds-both-refusals-have-their-own-case',
      guarded(all(c.get('reason') == 'unknownStream(%s)' % c['idx'] for c in unknown)
              and all(c.get('reason') == 'unselectedStream(%s)' % c['idx'] for c in unselected)
              and len(set(c.get('reason') for c in unknown + unselected)) == len(unknown) + len(unselected)),
      'each refusal is the case for its own fact, carries the index asked, and no two refusals share a case')

check('keeps-the-shipped-read-answers-the-events',
      guarded(all(c.get('shipped') == '[]' for c in unknown + unselected)
              and all(c.get('shipped') == 'events(%s)' % c.get('events', '') for c in served)),
      'packet() answers [] on a refusal and the events on a served call')

check('keeps-the-unselected-counter-still-counts',
      guarded(all('packetsUnselected+1' in c.get('counters', '') for c in unselected)),
      'an unselected refusal moves packetsUnselected')

check('keeps-the-unknown-stream-counter-counts',
      guarded(all('packetsUnknownStream+1' in c.get('counters', '') for c in unknown)),
      'an unknown-stream refusal moves packetsUnknownStream')

check('keeps-the-selected-counter-and-cues-appeared',
      guarded(all('packetsSelected+1' in c.get('counters', '') and 'cuesAppeared+' in c.get('counters', '') for c in served)),
      'a served call moves packetsSelected and cuesAppeared')

check('keeps-a-refusal-consumes-no-sequence-index',
      guarded(consumed == served_events and consumed > 0
              and all('track' not in c for c in unknown + unselected)),
      'the sequence consumed %d indices for %d served events, and no refusal carries a track identity' % (consumed, served_events))

check('keeps-a-served-call-carries-its-track-identity',
      guarded(all(c.get('track', '') for c in served)
              and len(set(c.get('track') for c in served)) == 1),
      'every served call carries the one stream\'s trackContentID: %s' % ','.join(sorted(set(c.get('track', '') for c in served))))

check('keeps-the-card-names-its-base-by-bytes',
      '6d314aaf3daaef67aced52b4c789f143a6095e8081a60ce45f9bbc38b5b533ae' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
