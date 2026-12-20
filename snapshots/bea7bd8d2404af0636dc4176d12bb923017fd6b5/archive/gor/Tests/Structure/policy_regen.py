#!/usr/bin/env python3
"""Generate architecture/policy.tsv from a master list, the tree and the ledger.

Why this exists: policy.tsv was both the authored mapping and the file readers
trusted for "does this path exist". When a unit moved to another station
directory, or was retired into a station host (Tests/Structure/retirements.json
records the retirement), the row kept the path it was written with and every
reader that trusted it read a file that was not there. A generator cannot fix
that if it reads the file it writes, so the authored rows live in
architecture/policy-master.tsv and these files are pure functions of
(master, tree, ledger):

  architecture/policy.tsv            rows whose path is a file, plus rows that moved,
                                     rewritten to the path the file actually has, so no
                                     reader has to resolve anything at run time
  architecture/policy-retired.tsv    rows whose unit is retired in the ledger, with the
                                     carrier that holds the bytes and its pin
  architecture/policy-ambiguous.tsv  rows whose name is carried by two or more files:
                                     refused, never picked
  architecture/policy-holes.tsv      rows with no file, no file of that name and no
                                     ledger record - a real hole, kept visible and never
                                     silently dropped
  architecture/policy-excluded.tsv   rows a named exclusion rule took out of scope, one
                                     row per line with the rule and its reason: excluded
                                     means recorded and out of scope, not gone

A row whose resolved path already has a row of its own is merged into it and
reported as merged: two rows naming one file is a defect, not a detail. The master
keeps the original path either way, so the move stays auditable. The counts are
disjoint and their sum is the master, so kept never counts a moved row twice.

Running it twice changes nothing: the master is not an output. --check makes a
stale index a red row instead of a silent one.

  python3 Tests/Structure/policy_regen.py --root <tree> --init-master
  python3 Tests/Structure/policy_regen.py --root <tree> --write
  python3 Tests/Structure/policy_regen.py --root <tree> --check
"""
import argparse
import fnmatch
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import resolve_unit

MASTER = 'architecture/policy-master.tsv'
POLICY = 'architecture/policy.tsv'
RETIRED = 'architecture/policy-retired.tsv'
AMBIGUOUS = 'architecture/policy-ambiguous.tsv'
HOLES = 'architecture/policy-holes.tsv'
EXCLUDED = 'architecture/policy-excluded.tsv'
LEDGER = 'Tests/Structure/retirements.json'

RETIRED_HEADER = ['retired path', 'matched by', 'carrier', 'carrier sha256',
                  'retired sha256', 'note']
AMBIGUOUS_HEADER = ['indexed path', 'hits', 'reason']
EXCLUDED_HEADER = ['indexed path', 'rule', 'reason']
COUNTS = ('kept', 'moved', 'merged', 'pattern', 'retired', 'ambiguous', 'no_carrier',
          'excluded', 'holes')

# Rows the index does not try to name. A rule is a glob and a reason, both printed on every
# run, so an excluded row is a stated decision rather than a row that quietly disappeared.
# Only trees that are not product architecture belong here: a lab packet carries its own
# Package.swift and main.swift by design, so asking the index where those live has no answer.
EXCLUSIONS = [
    ('Packages/*/Tests/labs/**',
     'lab packet tree, not product architecture: its Package.swift/main.swift are the packet, '
     'not a unit the index can place'),
]


def read_rows(path):
    lines = path.read_text().splitlines()
    header, rows = lines[0], [l.split('\t') for l in lines[1:] if l.strip()]
    return header, rows


def exclusion_for(path):
    for pattern, reason in EXCLUSIONS:
        if fnmatch.fnmatchcase(path, pattern):
            return pattern, reason
    return None, None


def classify(root, rows):
    indexes = {}
    counts = dict.fromkeys(COUNTS, 0)
    policy_rows, moved, merged, retired, holes, patterns, ambiguous, no_carrier = (
        [], [], [], [], [], [], [], [])
    excluded = []
    seen = set()
    for row in rows:
        path = row[0]
        if '*' in path or '?' in path:
            patterns.append(row)
            counts['pattern'] += 1
            continue
        pattern, reason = exclusion_for(path)
        if pattern is not None:
            excluded.append([path, pattern, reason])
            counts['excluded'] += 1
            continue
        scope = path.split('/', 1)[0]
        if scope not in indexes:
            indexes[scope] = resolve_unit.name_index(root, scope)
        try:
            resolved, how, entry = resolve_unit.resolve_indexed(root, path, index=indexes[scope])
        except resolve_unit.AmbiguousError as e:
            ambiguous.append([path, str(e)])
            counts['ambiguous'] += 1
            continue
        except resolve_unit.MissingCarrier as e:
            no_carrier.append([path, str(e)])
            counts['no_carrier'] += 1
            continue
        except resolve_unit.HoleError:
            holes.append(row)
            counts['holes'] += 1
            continue
        if how == 'kept':
            policy_rows.append(row)
            seen.add(path)
            counts['kept'] += 1
            continue
        if how == 'retired':
            matched = 'path' if entry['path'] == path else 'record:' + entry['path']
            retired.append((path, matched, entry))
            counts['retired'] += 1
            continue
        newpath = resolved.relative_to(root).as_posix()
        if newpath in seen:
            merged.append([path, newpath])
            counts['merged'] += 1
            continue
        policy_rows.append([newpath] + row[1:])
        seen.add(newpath)
        moved.append([path, newpath])
        counts['moved'] += 1
    return (policy_rows, patterns, moved, merged, retired, holes, ambiguous, no_carrier,
            excluded, counts)


def retired_row(path, matched, entry):
    pins = entry.get('replacements') or {}
    carriers = sorted(pins)
    return [path, matched,
            ';'.join(carriers) if carriers else '-',
            ';'.join(pins[c] for c in carriers) if carriers else '-',
            entry.get('sha256') or 'OLCULMEDI',
            ' '.join((entry.get('note') or '').split())]


def render(header, rows):
    head = header if isinstance(header, str) else '\t'.join(header)
    out = [head] + ['\t'.join(r) for r in sorted(rows, key=lambda r: r[0])]
    return '\n'.join(out) + '\n'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', required=True, help='tree root that holds architecture/ and Tests/')
    ap.add_argument('--init-master', action='store_true',
                    help='one-time migration: copy architecture/policy.tsv to policy-master.tsv')
    ap.add_argument('--write', action='store_true', help='rewrite the generated files')
    ap.add_argument('--check', action='store_true', help='exit 1 when a generated file is stale or missing')
    a = ap.parse_args()
    root = pathlib.Path(a.root).resolve()
    master = root / MASTER
    if a.init_master:
        if master.exists():
            print('policy_regen: %s already exists, refusing to overwrite it' % MASTER, file=sys.stderr)
            return 2
        master.write_text((root / POLICY).read_text())
        print('policy_regen: wrote %s from %s' % (MASTER, POLICY))
    if not master.is_file():
        print('policy_regen: %s is missing; run --init-master once' % MASTER, file=sys.stderr)
        return 2
    header, rows = read_rows(master)
    (policy_rows, patterns, moved, merged, retired, holes, ambiguous, no_carrier,
     excluded, counts) = classify(root, rows)
    outputs = {
        POLICY: render(header, policy_rows + patterns),
        RETIRED: render(RETIRED_HEADER, [retired_row(*r) for r in retired]),
        AMBIGUOUS: render(AMBIGUOUS_HEADER, ambiguous),
        EXCLUDED: render(EXCLUDED_HEADER, excluded),
        HOLES: render(header, holes),
    }
    stale = []
    for path, text in outputs.items():
        f = root / path
        if not f.exists():
            state, stale = 'missing', stale + [path]
        elif f.read_text() != text:
            state, stale = 'differs', stale + [path]
        else:
            state = 'unchanged'
        print('%-36s %-9s %d lines' % (path, state, len(text.splitlines())))
    print('master=%d %s' % (len(rows), ' '.join('%s=%d' % (k, counts[k]) for k in COUNTS)))
    total = sum(counts.values())
    print('sum=%d %s' % (total, 'ok' if total == len(rows) else 'MISMATCH (counts are not disjoint)'))
    by_rule = {}
    for path, pattern, reason in excluded:
        by_rule.setdefault((pattern, reason), []).append(path)
    for (pattern, reason), paths in sorted(by_rule.items()):
        print('EXCLUDE %s -> %d row(s): %s' % (pattern, len(paths), reason))
        for path in sorted(paths)[:20]:
            print('  excluded %s' % path)
        if len(paths) > 20:
            print('  ... and %d more' % (len(paths) - 20))
    for path, newpath in moved:
        print('MOVED %s -> %s' % (path, newpath))
    for path, newpath in merged:
        print('MERGED %s -> %s (that path already has a row)' % (path, newpath))
    for row in sorted(ambiguous, key=lambda r: r[0]):
        print('AMBIGUOUS %s: %s' % (row[0], row[1]))
    for row in sorted(no_carrier, key=lambda r: r[0]):
        print('RETIRED-NO-CARRIER %s: %s' % (row[0], row[1]))
    for row in sorted(holes, key=lambda r: r[0]):
        print('HOLE %s' % row[0])
    if a.check:
        if stale:
            print('policy_regen: stale index: %s' % ', '.join(stale), file=sys.stderr)
            return 1
        return 0
    if a.write:
        for path, text in outputs.items():
            (root / path).write_text(text)
        print('policy_regen: wrote %d files' % len(outputs))
    return 0


if __name__ == '__main__':
    sys.exit(main())
