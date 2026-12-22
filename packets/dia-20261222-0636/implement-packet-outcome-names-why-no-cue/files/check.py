#!/usr/bin/env python3
"""implement-packet-outcome-names-why-no-cue: reads the card's own patch, never product source."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent


def added(path):
    return [l[1:] for l in pathlib.Path(path).read_text(encoding='utf-8').splitlines() if l.startswith('+') and not l.startswith('+++')]


def carried(path):
    # added lines and the context the patch keeps, so a "keeps" property is read from the post-image it shows
    return [l[1:] for l in pathlib.Path(path).read_text(encoding='utf-8').splitlines()
            if (l.startswith('+') and not l.startswith('+++')) or (l.startswith(' ') and not l.startswith('---'))]


card = "\n".join(added(root / 'files' / 'card.patch'))
post = "\n".join(carried(root / 'files' / 'card.patch'))
arms = {a: "\n".join(added(root / 'files' / (a + '.patch'))) for a in ('arm1', 'arm2', 'arm3')}
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('adds-each-refusal-has-its-own-case',
      'public enum PacketRefusal' in card and 'public enum PacketOutcome' in card
      and 'case unknownStream(Int)' in card and 'case unselectedStream(Int)' in card
      and 'case decoder(EmbeddedCueDecoder.CueDecodeRefusal)' in card
      and 'return .refused(.unknownStream(streamIndex))' in card
      and 'return .refused(.unselectedStream(streamIndex))' in card
      and 'public func packetOutcome(' in card,
      'the patch adds the two types and answers each guard with its own case')

check('keeps-the-counters-still-count',
      'counters.packetsUnknownStream += 1' in post and 'counters.packetsUnselected += 1' in post
      and 'counters.cuesRefused += 1' in post and 'lastRefusal = why' in post,
      'the patch keeps the counters and lastRefusal counting what they counted')

check('keeps-the-shipped-packet-answers-events',
      'public func packet(streamIndex: Int, payload: Data, pts: Double, duration: Double) -> [CueOutputEvent]' in card
      and 'case .events(let events): return events' in card and 'case .refused: return []' in card,
      'the patch keeps packet\'s signature, its events and its []')

# each arm patch must drop the line its check reads, and add nothing that restores it
check('keeps-each-arm-is-red-on-its-own-check',
      'return .refused(.unknownStream(streamIndex))' not in arms['arm1']
      and 'counters.packetsUnselected += 1' not in arms['arm2']
      and 'case .events(let events): return events' not in arms['arm3'],
      'arm1 drops its own case answer, arm2 its counter, arm3 its events path')
sys.exit(1 if fails else 0)
