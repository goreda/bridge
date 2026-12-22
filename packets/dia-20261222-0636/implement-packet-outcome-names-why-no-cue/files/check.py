#!/usr/bin/env python3
"""implement-packet-outcome-names-why-no-cue: every rule carries its own evidence condition, and consumption is proven per call."""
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
per_call = [int(c['consumed']) for c in calls if c.get('consumed', '').isdigit()]

# Each check below ends with `and ev`: a capture with no row, no SEQ line or a missing category is red on every rule,
# not green on the rules it did not have to check.
ev = (bool(calls) and bool(seq) and bool(unknown) and bool(unselected) and bool(served)
      and len(per_call) == len(calls) and consumed > 0)

check('keeps-the-capture-carries-every-category', ev,
      'calls=%d unknown=%d unselected=%d served=%d seq=%s consumed=%d per-call-consumed=%d/%d'
      % (len(calls), len(unknown), len(unselected), len(served), bool(seq), consumed, len(per_call), len(calls)))

read_bad = []
for c in calls:
    if c.get('registered') == 'no' or c.get('selected') == 'no':
        if c.get('outcome') != 'refused':
            read_bad.append('%s says %s' % (c.get('idx'), c.get('outcome')))
    else:
        if c.get('outcome') != 'events(%s)' % c.get('events', ''):
            read_bad.append('%s says %s' % (c.get('idx'), c.get('outcome')))
check('keeps-the-named-read-answers-the-facts', not read_bad and ev,
      'packetOutcome answers the facts, not a field: %s' % (', '.join(read_bad) or 'every answer follows its row'))

check('adds-both-refusals-have-their-own-case',
      ev and all(c.get('reason') == 'unknownStream(%s)' % c['idx'] for c in unknown)
      and all(c.get('reason') == 'unselectedStream(%s)' % c['idx'] for c in unselected)
      and len(set(c.get('reason') for c in unknown + unselected)) == len(unknown) + len(unselected),
      'each refusal is the case for its own fact and carries the index asked')

check('keeps-the-shipped-read-answers-the-events',
      ev and all(c.get('shipped') == '[]' for c in unknown + unselected)
      and all(c.get('shipped') == 'events(%s)' % c.get('events', '') for c in served),
      'packet() answers [] on a refusal and the events on a served call')

check('keeps-the-unselected-counter-still-counts',
      ev and all('packetsUnselected+1' in c.get('counters', '') for c in unselected),
      'an unselected refusal moves packetsUnselected')

check('keeps-the-unknown-stream-counter-counts',
      ev and all('packetsUnknownStream+1' in c.get('counters', '') for c in unknown),
      'an unknown-stream refusal moves packetsUnknownStream')

# A served call that answered no events moves packetsSelected and adds no cues: the harness capture carries three such
# calls (empty payload, zero duration, not-UTF-8 bytes), and the counter counts cues that appeared, not calls served.
check('keeps-the-selected-counter-and-cues-appeared',
      ev and all('packetsSelected+1' in c.get('counters', '') for c in served)
      and all(('cuesAppeared+%s' % c.get('events', '')) in c.get('counters', '') if (c.get('events') or '0') != '0'
              else 'cuesAppeared' not in c.get('counters', '') for c in served),
      'a served call moves packetsSelected, and moves cuesAppeared by exactly the events it answered: %s'
      % ', '.join('%s events=%s counters=%s' % (c.get('idx'), c.get('events'), c.get('counters')) for c in served))

# The harness writes no track field at all for a refusal; the desk's synthetic capture writes track=-. Both say the
# same thing, so the rule reads "no track identity", not one spelling of it.
check('keeps-a-refusal-consumes-no-slot',
      ev and all(c.get('consumed') == '0' and c.get('track') in (None, '-') for c in unknown + unselected),
      'a refusal consumed no slot and its cues carry no track identity')

check('keeps-a-served-call-consumes-its-own-slot',
      ev and all(c.get('consumed', '').isdigit() and int(c['consumed']) == int(c.get('events', '-1')) for c in served)
      and any(int(c.get('events') or 0) > 0 for c in served),
      'a served call consumed exactly the events it answered, and one served call answered events: %s'
      % ', '.join('%s events=%s consumed=%s' % (c.get('idx'), c.get('events'), c.get('consumed')) for c in served))

check('keeps-the-sequence-total-is-the-sum-of-the-calls',
      ev and consumed == sum(per_call),
      'SEQ consumed=%d, the calls consumed %d' % (consumed, sum(per_call)))

# The harness prints the track as the number the cue carries (track=2 for sub-1), the desk's synthetic capture prints
# the id (track=sub-0 for sub-0). Both name the stream, so the rule is the identity the capture can be held to: every
# served call carries a track, one stream always carries the same one, and two streams never share one.
track_of = {}
stream_bad = []
for c in served:
    t = c.get('track')
    if not t or t == '-':
        stream_bad.append('%s carries no track identity' % c.get('idx'))
        continue
    if c.get('stream') in track_of and track_of[c['stream']] != t:
        stream_bad.append('%s carries track %s for %s, another row carries %s' % (c.get('idx'), t, c['stream'], track_of[c['stream']]))
    track_of[c.get('stream')] = t
if len(set(track_of.values())) != len(track_of):
    stream_bad.append('two streams share one track: %s' % track_of)
# The stream a call resolves to is its own id: the harness capture resolves the stream that became unselected to sub-1,
# not to the id of whatever is selected (the desk's synthetic capture said sub-0 there and was wrong about the product).
check('keeps-a-served-call-names-the-selected-stream',
      ev and not stream_bad
      and all(c.get('stream') == '-' for c in unknown)
      and all(c.get('stream') == 'sub-%s' % c.get('idx') for c in served + unselected),
      'a served call carries the track of the stream it resolved to, a registered stream resolves to its own id, an '
      'unknown one to none: %s%s'
      % (', '.join('%s stream=%s track=%s' % (c.get('idx'), c.get('stream'), c.get('track')) for c in served),
         ('; ' + '; '.join(stream_bad)) if stream_bad else ''))

check('keeps-the-card-names-its-base-by-bytes',
      ev and '6d314aaf3daaef67aced52b4c789f143a6095e8081a60ce45f9bbc38b5b533ae' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
