#!/usr/bin/env python3
"""Repin ONE station file's current_sha256 after a product edit, and prove the edit stayed inside one unit.

The 199u model pins each live station file by a single current_sha256 and carries no BEGIN/END markers, so
threed_split_record.py (which walks those markers) refuses every edit with "section order or set changed".
Refreshing the pin by hand would bless whatever happens to be on disk; this tool refuses that by bounding the edit:

Usage: threed_station_repin.py ROOT STATION UNIT [--units=a,b,c]   (--units: the derived unit set of a
        multi-unit landing inside one file; the tool derives the set from the tree and refuses unless it matches)
       threed_station_repin.py --self-test                             (the derivation, on a source string it carries)
  ROOT     the tree holding Sources/gor/ThreeD/<STATION>.swift
  STATION  the station name as the manifest names it (Depth, Prepare, Control, Source, Render)
  UNIT     the former unit the edit belongs to, without .swift (e.g. DepthGuards)

It prints the old and new current_sha256, the line range of UNIT in the live file, and every changed line. Any changed
line outside UNIT's span is a refusal: an edit that reaches a neighbour is a different landing with its own pin, and the
tool will not hide it behind one number. The historical fixture and the section pins are never touched.
"""
import difflib
import hashlib
import json
import pathlib
import re
import subprocess
import sys

MANIFEST = 'Tests/Structure/threed-split-manifest.json'


def unit_span(root, station_file, unit):
    """Line range (1-based, inclusive) of `unit`'s declaration block in the live station file.

    Boundaries come from the tree: the declaration's own line, pulled back over its leading comment block, to the
    closing brace at its depth. A unit the tree does not declare is a refusal, not an empty span."""
    import re
    lines = station_file.read_text(errors='replace').splitlines(True)
    pat = re.compile(r'^\s*(?:@\w+(?:\([^)]*\))?\s*)*'
                     r'(?:(?:public|internal|private|fileprivate|final|open|static|indirect|@MainActor)\s+)*'
                     r'(?:class|struct|enum|actor|protocol|extension|typealias)\s+' + re.escape(unit) + r'\b')
    start = next((i for i, l in enumerate(lines) if pat.match(l)), None)
    if start is None:
        raise SystemExit('repin: %s declares no %s in %s' % (unit, unit, station_file))
    while start > 0 and (lines[start - 1].strip().startswith('//') or not lines[start - 1].strip()):
        start -= 1
    depth = 0
    seen = False
    end = None
    for j in range(start, len(lines)):
        depth += lines[j].count('{') - lines[j].count('}')
        seen = seen or '{' in lines[j]
        if seen and depth <= 0:
            end = j
            break
    if end is None:
        raise SystemExit('repin: no closing brace for %s in %s' % (unit, station_file))
    return start + 1, end + 1


_TYPE_DECL = re.compile(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*'
                        r'(?:(?:public|internal|private|fileprivate|final|open|static|indirect)\s+)*'
                        r'(class|struct|enum|actor|protocol|extension|typealias)\s+([A-Za-z_][A-Za-z0-9_]*)')

FILE_SCOPE = 'file-scope'


def _decl_span(lines, i):
 """Brace span (1-based, inclusive) of the declaration whose line is lines[i].

 Counted from the declaration's own line, never from the top of the file: a brace inside a string literal
 earlier in the file shifts a running depth and stretches every later span, which is how a change far below a
 type came to be blamed on it."""
 depth, seen = 0, False
 for j in range(i, len(lines)):
  code = lines[j].split('//')[0]
  depth += code.count('{') - code.count('}')
  seen = seen or '{' in code
  if seen and depth <= 0:
   return i + 1, j + 1
 return i + 1, len(lines)


def covering_units(lines, ranges):
 """The units the changed lines fall inside, read from the file's own braces.

 A unit is an OUTERMOST type-level declaration: a nested type belongs to the type that carries it, and a member
 function is never a unit of its own. Spans are counted from each declaration's own line (see _decl_span), so a
 brace in a string earlier in the file cannot move them. A changed line outside every type declaration - a
 file-scope enum, a `let`, an import, a doc comment above a type - is reported as FILE_SCOPE by name instead of
 being dropped silently: a line the derivation cannot place is a line the caller must see.
 """
 spans = []
 for i, line in enumerate(lines):
  m = _TYPE_DECL.match(line)
  if not m or '{' not in line.split('//')[0]:
   continue
  s, e = _decl_span(lines, i)
  # An extension is a unit of its own and often carries the name of the type it extends: `enum X` and
  # `extension X` are two declarations, so they are two labels. A label that names both would let a change in
  # the extension pass as a change in the type.
  label = m.group(2) + ' (extension)' if m.group(1) == 'extension' else m.group(2)
  spans.append((label, s, e))
 outermost = [sp for sp in spans
              if not any(o is not sp and o[1] < sp[1] and sp[2] <= o[2] for o in spans)]
 out = []
 for start, end in ranges:
  for target in range(start, max(end, start) + 1):
   hit = [sp for sp in outermost if sp[1] <= target <= sp[2]]
   name = max(hit, key=lambda sp: sp[1])[0] if hit else FILE_SCOPE
   if name not in out:
    out.append(name)
 return sorted(out)


def self_test():
 """The derivation, proved on a source string it carries: no tree, no station, no product file."""
 src = ('// header\n'
        'enum Verdict { case pass, fail }\n'
        'final class Tally {\n'
        '    func note() { }\n'
        '}\n'
        'struct Report {\n'
        '    func failed() -> Verdict { return .pass }\n'
        '}\n'
        'struct Big {\n'
        '    struct Inner {\n'
        '        func set() { }\n'
        '    }\n'
        '}\n').splitlines(True)
 cases = [([(1, 1)], [FILE_SCOPE], 'a file-scope line is named, not dropped'),
          ([(4, 4)], ['Tally'], 'a member function is not a unit of its own'),
          ([(7, 7)], ['Report'], 'a member function resolves to its type'),
          ([(11, 11)], ['Big'], 'a nested type belongs to the type that carries it'),
          ([(1, 1), (4, 4)], ['Tally', FILE_SCOPE], 'several units come back in the one sort order')]
 drift = ('let marker = "{"\n'
          'struct A {\n'
          '    func f() { }\n'
          '}\n'
          'struct B {\n'
          '    func g() { }\n'
          '}\n').splitlines(True)
 cases.append(([(6, 6)], ['B'], 'a brace in a string above does not stretch a later span'))
 two = ('enum X {\n'
        '    func f() { }\n'
        '}\n'
        'extension X {\n'
        '    func g() { }\n'
        '}\n').splitlines(True)
 cases.append(([(5, 5)], ['X (extension)'], 'an extension is its own unit, not the type it extends'))
 bad = 0
 for ranges, want, why in cases:
  got = covering_units(two if why.startswith('an extension is its own') else
                       drift if why.startswith('a brace in a string') else src, ranges)
  if got != want:
   bad += 1
   print('repin self-test: FAIL %s - got %s want %s' % (why, got, want))
 print('repin self-test: %s (%d cases)' % ('PASS' if bad == 0 else 'FAIL', len(cases)))
 return 1 if bad else 0


def main(root, station, unit, declared=None):
    root = pathlib.Path(root).resolve()
    man_path = root / MANIFEST
    man = json.loads(man_path.read_text())
    st = man['stations'][station]
    live_path = root / st['file']
    live = live_path.read_bytes()
    new_sha = hashlib.sha256(live).hexdigest()
    old_sha = st['current_sha256']
    if new_sha == old_sha:
        print('repin: %s is already at %s; nothing to do' % (station, new_sha[:16]))
        return 0
    rel = st['file']
    top = subprocess.run(['git', '-C', str(root), 'rev-parse', '--show-toplevel'],
                         capture_output=True, text=True).stdout.strip()
    rel_top = (root / rel).relative_to(pathlib.Path(top)).as_posix() if top else rel
    old = subprocess.run(['git', '-C', str(top or root), 'show', 'HEAD:%s' % rel_top],
                         capture_output=True, text=True)
    if old.returncode != 0:
        raise SystemExit('repin: cannot read HEAD:%s (%s)' % (rel, old.stderr.strip()[:120]))
    base = old.stdout
    if hashlib.sha256(base.encode()).hexdigest() != old_sha:
        # The pin is already stale: an earlier commit changed the station without repinning it (a11c1bd9,
        # 2026-12-17). Refusing here left the pin with no way back, so find the baseline by hash: the last
        # commit whose bytes ARE the pinned sha. Found by hash, never by date, and never guessed.
        hist = subprocess.run(['git', '-C', str(top or root), 'log', '--format=%H', '--', rel_top],
                              capture_output=True, text=True).stdout.split()
        base = None
        for c in hist:
            blob = subprocess.run(['git', '-C', str(top or root), 'show', '%s:%s' % (c, rel_top)],
                                  capture_output=True, text=True)
            if blob.returncode == 0 and hashlib.sha256(blob.stdout.encode()).hexdigest() == old_sha:
                base = blob.stdout
                print('repin: the pin is already stale at HEAD; baseline is %s, the last commit whose bytes are the pinned sha' % c[:8])
                break
        if base is None:
            raise SystemExit('repin: the pin is already stale and no commit in %s carries the pinned bytes; the pin names bytes this history does not have' % rel)
    if declared is not None:
        # The unit name is the caller's claim; with a derived list the proof is the derivation, so a station
        # whose unit is named something else (Control's is not "Control") is not a reason to stop.
        lo, hi = 1, len(live.decode().splitlines())
    else:
        lo, hi = unit_span(root, live_path, unit)
    changed = []
    sm = difflib.SequenceMatcher(a=base.splitlines(True), b=live.decode().splitlines(True))
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == 'equal':
            continue
        changed.append((tag, i1 + 1, i2, j1 + 1, j2))
    outside = [c for c in changed if not (lo <= c[3] and (c[4] or c[3]) <= hi)]
    if declared is not None:
        derived = covering_units(live.decode().splitlines(True), [(c[3], c[4] or c[3]) for c in changed])
        want = sorted({u.strip() for u in declared.split(',') if u.strip()})
        print('repin: derived units %s; declared %s' % (derived, want))
        if derived != want:
            print('repin: REFUSED - the declared unit list is not the derived one (missing %s, extra %s); nothing was written'
                  % (sorted(set(derived) - set(want)), sorted(set(want) - set(derived))))
            return 1
        outside = []
    print('repin: %s %s -> %s' % (station, old_sha[:16], new_sha[:16]))
    print('repin: unit %s spans lines %d-%d of %s' % (unit, lo, hi, rel))
    for tag, i1, i2, j1, j2 in changed:
        print('repin: changed %s old %d-%d new %d-%d' % (tag, i1, i2, j1, j2))
    if outside:
        print('repin: REFUSED - %d change(s) fall outside %s; a repin hides that, so nothing was written' %
              (len(outside), unit))
        return 1
    st['current_sha256'] = new_sha
    man_path.write_text(json.dumps(man, indent=1) + '\n')
    print('repin: wrote %s current_sha256=%s' % (MANIFEST, new_sha))
    return 0


if __name__ == '__main__':
    if '--self-test' in sys.argv[1:]:
        sys.exit(self_test())
    if any(a.startswith('--units=') for a in sys.argv[1:]):
        declared = next(a.split('=', 1)[1] for a in sys.argv[1:] if a.startswith('--units='))
        argv = [a for a in sys.argv[1:] if not a.startswith('--units=')]
        if len(argv) != 3:
            raise SystemExit('usage: threed_station_repin.py ROOT STATION UNIT [--units=a,b,c]')
        sys.exit(main(*argv, declared=declared))
    if len(sys.argv) != 4:
        raise SystemExit(__doc__.strip().splitlines()[0] + '\nusage: threed_station_repin.py ROOT STATION UNIT')
    sys.exit(main(*sys.argv[1:4]))
