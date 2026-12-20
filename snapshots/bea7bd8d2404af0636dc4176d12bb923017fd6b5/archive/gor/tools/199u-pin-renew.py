#!/usr/bin/env python3
"""Renew one unit's body and source digests in a 199u map, with the sentence that says what changed.

The maps are hand-authored records and nothing regenerated them, so a stale digest could only be fixed
by editing JSON by hand - which is how the digest and the tree drift apart without anyone saying why.
This writer recomputes the two digests from the tree through the same resolver the station tests use,
refuses without a reason, and records that reason next to the unit, so the next reader sees which
commit moved the bytes and what it did.

Usage: 199u-pin-renew.py --map Tests/Structure/199u-platform-map.json --unit PanelFocus.swift \
           --reason "<commit> <what it changed>" [--dry-run]
Exit 0 written (or would be), 1 refused, 2 usage.
"""
import argparse
import hashlib
import importlib.util
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def digests(root, unit, record):
    sections = load('pin_renew_sections', root / 'Tests/Structure/section_source.py')
    text = sections.section_text_exact(root, unit)
    body = hashlib.sha256(text.encode()).hexdigest()
    lines = text.splitlines(keepends=True)
    for item in record.get('lifted_import_lines') or []:
        lines.insert(item['line'] - 1, item['text'])
    restored = ''.join(lines)
    return body, hashlib.sha256(restored.encode()).hexdigest(), len(text.splitlines()), len(restored.splitlines())


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--map', required=True)
    ap.add_argument('--unit', required=True)
    ap.add_argument('--reason', required=True)
    ap.add_argument('--dry-run', action='store_true')
    args = ap.parse_args(argv)
    reason = args.reason.strip()
    if len(reason.split()) < 6 or not any(c.isdigit() for c in reason):
        print('refused: the reason must name the commit and say what it changed: "%s"' % reason)
        return 1
    root = ROOT
    path = root / args.map
    doc = json.loads(path.read_text())
    section = doc.get('sections', {}).get(args.unit)
    if section is None:
        print('refused: %s is not a unit in %s' % (args.unit, args.map))
        return 1
    body, source, body_lines, source_lines = digests(root, args.unit, section)
    head = subprocess.run(['git', '-C', str(root), 'rev-parse', '--short=10', 'HEAD'],
                          capture_output=True, text=True).stdout.strip()
    print('%s: body %s -> %s (%d lines), source %s -> %s (%d lines)'
          % (args.unit, section['body_sha256'][:12], body[:12], body_lines,
             section['source_sha256'][:12], source[:12], source_lines))
    if body == section['body_sha256'] and source == section['source_sha256']:
        print('nothing to renew: the recorded digests already match the tree')
        return 0
    section['body_sha256'] = body
    section['source_sha256'] = source
    section['body_lines'] = body_lines
    section['source_lines'] = source_lines
    renewals = section.setdefault('renewals', [])
    renewals.append({'at': head, 'reason': reason})
    if args.dry_run:
        print('dry run: %s would be written' % args.map)
        return 0
    path.write_text(json.dumps(doc, indent=2) + '\n')
    print('written: %s, %s renewed at %s' % (args.map, args.unit, head))
    return 0


if __name__ == '__main__':
    sys.exit(main())
