#!/usr/bin/env python3
"""implement-packet-outcome-names-why-no-cue: the patch names both refusals, keeps the counters and keeps the shipped read."""
import hashlib
import pathlib
import sys

here = pathlib.Path(__file__).resolve().parent
patch = (here / 'card.patch').read_text(encoding='utf-8')
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('adds-both-refusals-have-their-own-case',
      'public enum PacketRefusal' in patch
      and 'case unknownStream(Int)' in patch and 'case unselectedStream(Int)' in patch
      and 'public enum PacketOutcome' in patch
      and 'case events([CueOutputEvent])' in patch and 'case refused(PacketRefusal)' in patch,
      'the session\'s two facts are two cases and the outcome carries either the events or the refusal')

check('keeps-the-shipped-read-answers-the-events',
      'case .events(let events): return events' in patch and 'case .refused: return []' in patch,
      'packet() keeps its signature and delegates, answering [] only for a refusal')

check('keeps-both-counters-still-count',
      'counters.packetsUnknownStream += 1' in patch and 'counters.packetsUnselected += 1' in patch
      and 'counters.packetsSelected += 1' in patch and 'counters.cuesAppeared += events.count' in patch,
      'the counters count what they counted before')

check('keeps-the-card-names-its-base-by-bytes',
      '6d314aaf3daaef67aced52b4c789f143a6095e8081a60ce45f9bbc38b5b533ae' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
