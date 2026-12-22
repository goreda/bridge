#!/usr/bin/env python3
"""implement-packet-outcome-names-why-no-cue: the capture names both refusals, keeps the counters, keeps the shipped read and keeps the sequence rule."""
import pathlib
import re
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


def refused(c):
    return c.get('outcome', '').startswith('refused')


unknown = [c for c in calls if c.get('registered') == 'no']
unselected = [c for c in calls if c.get('registered') == 'yes' and c.get('selected') == 'no']
served = [c for c in calls if c.get('outcome', '').startswith('events(')]

check('adds-both-refusals-have-their-own-case',
      all(c.get('reason') == 'unknownStream(%s)' % c['idx'] for c in unknown)
      and all(c.get('reason') == 'unselectedStream(%s)' % c['idx'] for c in unselected),
      'each refusal is the case for its own fact and carries the index it was asked for')

check('keeps-the-shipped-read-answers-the-events',
      all(c.get('shipped') == '[]' for c in unknown + unselected)
      and all(c.get('shipped') == 'events(%s)' % c.get('events', '') for c in served),
      'packet() answers [] on a refusal and the events on a served call')

check('keeps-the-unselected-counter-still-counts',
      all('packetsUnselected+1' in c.get('counters', '') for c in unselected),
      'an unselected refusal moves packetsUnselected')

check('keeps-the-unknown-stream-counter-counts',
      all('packetsUnknownStream+1' in c.get('counters', '') for c in unknown),
      'an unknown-stream refusal moves packetsUnknownStream')

check('keeps-the-selected-counter-and-cues-appeared',
      all('packetsSelected+1' in c.get('counters', '') and 'cuesAppeared+' in c.get('counters', '') for c in served),
      'a served call moves packetsSelected and cuesAppeared')

served_events = sum(int(c['events']) for c in served)
check('keeps-a-refusal-consumes-no-sequence-index',
      bool(seq) and seq[-1] == 'SEQ consumed=%d' % served_events,
      'the sequence consumed %d indices, the served events are %d' % (int(seq[-1].split('=')[1]) if seq else -1, served_events))

check('keeps-the-card-names-its-base-by-bytes',
      '6d314aaf3daaef67aced52b4c789f143a6095e8081a60ce45f9bbc38b5b533ae' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
