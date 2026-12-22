#!/usr/bin/env python3
"""implement-ass-packet-refusals-name-their-guard: the ASS refusal names its guard; the shipped reads are unchanged."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
src = '\n'.join(l[1:] for l in (root / 'files' / 'card.patch').read_text(encoding='utf-8').splitlines() if (l.startswith('+') and not l.startswith('+++')) or (l.startswith(' ') and not l.startswith('---')))
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('adds-the-ass-refusals-have-their-own-cases',
      'public enum AssPacketRefusal' in src
      and all(k in src for k in ('case headerFormatUnavailable', 'case textFieldNotLastOrRepeated',
                                 'case moreThanOneEvent', 'case fieldCountMismatch(Int)', 'case reparseNotOneCue'))
      and 'case assRefused(AssPacketRefusal)' in src
      and 'return .failure(.assRefused(refusal))' in src,
      'each ASS guard has its own case and cuesChecked reports it as assRefused')

check('keeps-the-shipped-read-answers-nil',
      'private func parseASS(_ payload: String) -> [SubtitleCue]?' in src
      and 'case .failure: return nil' in src,
      'parseASS keeps its optional signature and answers nil for a refusal')

check('keeps-the-shipped-guards-in-place',
      'guard fields.last == "text", fields.filter({ $0 == "text" }).count == 1 else { return .failure(.textFieldNotLastOrRepeated) }' in src
      and 'guard !line.contains("\\n") else { return .failure(.moreThanOneEvent) }' in src
      and 'guard parts.count == Self.matroskaASSFields.count else { return .failure(.fieldCountMismatch(parts.count)) }' in src,
      'the three payload guards still refuse where they refused, now with their own names')
sys.exit(1 if fails else 0)
