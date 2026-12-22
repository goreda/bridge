#!/usr/bin/env python3
"""implement-packet-outcome-names-why-no-cue: every rule carries its own evidence condition, and consumption is proven per call."""
import pathlib
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'correct.txt'
raw = cap.read_text(encoding='utf-8').splitlines()
lines = [l.strip() for l in raw if l.strip() and not l.startswith('#')]
# The desk's own synthetic capture is the one capture this card can hold to a mapping it declares itself; a harness
# capture is held to the mapping it carries. Without this, "internally consistent" is all the desk's own capture could
# ever be asked for.
synthetic = any(l.startswith('# desk synthetic') for l in raw)
EXPECTED_IDENTITY = {'sub-0': '1', 'sub-1': '2'}
calls = [dict(kv.split('=', 1) for kv in l.split()[1:]) for l in lines if l.startswith('CALL ')]
seq = [l for l in lines if l.startswith('SEQ ')]
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


def counters_of(row):
    """The counters a row moved, as name -> the number it moved by. Read as values: `packetsUnselected+10` is not
    `packetsUnselected+1` written another way."""
    out, twice = {}, []
    for part in (row.get('counters') or '').split(','):
        part = part.strip()
        if not part:
            continue
        name, sep, n = part.rpartition('+')
        if not sep or not n.isdigit():
            out[part] = None
            continue
        # The SPEC reads this field as which counters moved, so one counter carries one token. A second token for the
        # same name is a defect of the row, not a second increment: it is recorded here and named by its own rule.
        if name in out:
            twice.append(name)
            continue
        out[name] = int(n)
    return out, twice


# A STREAM line declares the identity one registered stream's cues carry. Two declarations for one stream have to say
# the same thing, and two streams cannot share one identity.
declared = {}
declared_bad = []
for l in lines:
    if not l.startswith('STREAM '):
        continue
    kv = dict(t.split('=', 1) for t in l.split()[1:] if '=' in t)
    sid, tid = kv.get('id'), kv.get('track')
    if not sid or not tid:
        declared_bad.append('a STREAM line names no %s' % ('stream' if not sid else 'identity'))
        continue
    if sid in declared and declared[sid] != tid:
        declared_bad.append('%s is declared as %s and as %s' % (sid, declared[sid], tid))
    declared[sid] = tid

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
      ev and all(counters_of(c)[0] == {'packetsUnselected': 1} for c in unselected),
      'an unselected refusal moves packetsUnselected by one and nothing else: %s'
      % ', '.join('%s counters=%s' % (c.get('idx'), c.get('counters')) for c in unselected))

check('keeps-the-unknown-stream-counter-counts',
      ev and all(counters_of(c)[0] == {'packetsUnknownStream': 1} for c in unknown),
      'an unknown-stream refusal moves packetsUnknownStream by one and nothing else: %s'
      % ', '.join('%s counters=%s' % (c.get('idx'), c.get('counters')) for c in unknown))

# A served call that answered no events moves packetsSelected and adds no cues: the counter counts cues that appeared,
# not calls served.
check('keeps-the-selected-counter-and-cues-appeared',
      ev and all(counters_of(c)[0] == ({'packetsSelected': 1, 'cuesAppeared': int(c['events'])}
                                    if (c.get('events') or '0') != '0' else {'packetsSelected': 1}) for c in served),
      'a served call moves packetsSelected, and moves cuesAppeared by exactly the events it answered: %s'
      % ', '.join('%s events=%s counters=%s' % (c.get('idx'), c.get('events'), c.get('counters')) for c in served))

# A refusal may carry no track field at all, or the placeholder the desk's synthetic capture writes. Both say the same
# thing, so the rule reads "no track identity", not one spelling of it.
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

# A capture may print the track as the number the cue carries or as the stream id; both name the stream, so the rule is
# the identity the capture can be held to: every served call carries a track, one stream keeps the same one, and two
# streams do not share one.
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
# The stream a call resolves to is its own id, not the id of whatever is selected.
check('keeps-a-served-call-names-the-selected-stream',
      ev and not stream_bad
      and all(c.get('stream') == '-' for c in unknown)
      and all(c.get('stream') == 'sub-%s' % c.get('idx') for c in served + unselected),
      'a served call carries the track of the stream it resolved to, a registered stream resolves to its own id, an '
      'unknown one to none: %s%s'
      % (', '.join('%s stream=%s track=%s' % (c.get('idx'), c.get('stream'), c.get('track')) for c in served),
         ('; ' + '; '.join(stream_bad)) if stream_bad else ''))

# The track a served call carries has to be the identity the capture declares for the stream that call resolved to. The
# consistency rule above only compares rows with each other, so one wrong identity would pass it when a stream appears
# once; this rule holds the row to the capture's own declaration instead.
identity_bad = list(declared_bad)
if synthetic:
    for sid, tid in sorted(EXPECTED_IDENTITY.items()):
        if declared.get(sid) != tid:
            identity_bad.append('this card declares %s for %s, the capture declares %s'
                                % (tid, sid, declared.get(sid) or 'nothing'))
for c in served:
    t = c.get('track')
    if not t or t == '-':
        continue  # the rule above owns a served call that carries no identity at all
    want = declared.get(c.get('stream'))
    if want is None:
        identity_bad.append('%s is served and the capture declares no identity for %s' % (c.get('idx'), c.get('stream')))
    elif t != want:
        identity_bad.append('%s resolved to %s and carries %s, and the capture declares %s for it'
                            % (c.get('idx'), c.get('stream'), t, want))
if len(set(declared.values())) != len(declared):
    identity_bad.append('two streams are declared with one identity: %s' % declared)
check('keeps-a-served-call-carries-its-streams-identity',
      ev and not identity_bad,
      'every served call carries the identity the capture declares for the stream it resolved to: %s%s'
      % ('; '.join(identity_bad) or 'each row matches its declaration',
         '' if declared else ' (the capture declares no identity at all)'))

# One counter, one token: the field says which counters moved, so a row that names the same counter twice says nothing
# about it that a single token does not, and a reader that keeps one of the two would report a movement the row did not
# make.
twice_bad = []
for c in calls:
    _values, twice = counters_of(c)
    if twice:
        twice_bad.append('%s names %s more than once' % (c.get('idx'), ','.join(sorted(set(twice)))))
check('keeps-each-counter-named-once',
      ev and not twice_bad,
      'every counter a row names is named once: %s' % ('; '.join(twice_bad) or 'no counter is named twice'))

check('keeps-the-card-names-its-base-by-bytes',
      ev and '6d314aaf3daaef67aced52b4c789f143a6095e8081a60ce45f9bbc38b5b533ae' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
