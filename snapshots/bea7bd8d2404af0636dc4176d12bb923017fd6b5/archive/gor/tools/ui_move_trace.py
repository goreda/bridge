#!/usr/bin/env python3
"""Read the [ui-move] / [win-move] trace back out of a session log and print the movement sequence.

The emitter (Sources/gor/Diag/UIMoveTrace.swift, emit()) writes one line per sampled movement:

  [win-move] seq=<int> t=<ms> el=window st=<state> ph=<phase> from=<x,y,w,h> to=<x,y,w,h> d=<dx,dy,dw,dh> frames=<n> why=<writer>
  [ui-move]  seq=<int> t=<ms> el=<id>     st=<state> ph=<phase> from=<x,y,w,h> to=<x,y,w,h> d=<dx,dy,dw,dh> frames=<n> why=<writer>

Owner asked for this trace on 2026-12-17 01:47. The start call was removed from AppDelegate on the way
and put back on 2026-12-19; until this reader existed nothing consumed the lines, so "the trace is on"
was true of the emitter and of nothing else.

A line that carries a move tag and does not match the field list is reported as UNPARSED and the run
exits 1. Skipping it would hide the failure this tool exists to catch: the emitter and the reader
drifting apart while both sides look healthy.
"""
import argparse
import json
import re
import sys

TAGS = ('ui-move', 'win-move')
FIELDS = ('seq', 't', 'el', 'st', 'ph', 'from', 'to', 'd', 'frames', 'why')
PHASES = ('settled', 'moving', 'enter3d', 'exit3d', 'resize', 'fullscreen')

_TAG = re.compile(r'\[(ui-move|win-move)\]')
_NUM = r'-?\d+(?:\.\d+)?'
_RECT = re.compile(r'^%s(?:,%s){3}$' % (_NUM, _NUM))
_STATE = re.compile(r'^film=(?:flat|stereo),vr=[01],fs=[01],inst=\d+,layout=\d+$')
_INT = re.compile(r'^-?\d+$')


def parse_line(line):
    """(record, None) when the line is a move line this reader understands, else (None, reason)."""
    m = _TAG.search(line)
    if not m:
        return None, 'no move tag'
    body = line[m.end():].strip()
    if not body:
        return None, 'tag with no fields'
    tokens = body.split()
    if len(tokens) != len(FIELDS):
        return None, 'expected %d fields, found %d' % (len(FIELDS), len(tokens))
    rec = {'tag': m.group(1)}
    for index, (want, token) in enumerate(zip(FIELDS, tokens), 1):
        name, sep, value = token.partition('=')
        if not sep or name != want:
            return None, 'field %d is %r, expected %s=' % (index, token, want)
        rec[want] = value
    for key in ('seq', 't', 'frames'):
        if not _INT.match(rec[key]):
            return None, '%s is not an integer: %r' % (key, rec[key])
    for key in ('from', 'to', 'd'):
        if not _RECT.match(rec[key]):
            return None, '%s is not x,y,w,h: %r' % (key, rec[key])
    if rec['ph'] not in PHASES:
        return None, 'unknown phase %r' % rec['ph']
    if not _STATE.match(rec['st']):
        return None, 'state is not film=..,vr=..,fs=..,inst=..,layout=..: %r' % rec['st']
    if not rec['el'] or not rec['why']:
        return None, 'empty el or why'
    return rec, None


def read(lines):
    """([records], [(line number, line, reason)])."""
    records, bad = [], []
    for number, line in enumerate(lines, 1):
        if not _TAG.search(line):
            continue
        rec, reason = parse_line(line)
        if rec is None:
            bad.append((number, line.strip(), reason))
        else:
            rec['line'] = number
            records.append(rec)
    return records, bad


def rect(text):
    return tuple(float(part) for part in text.split(','))


def sequence(records):
    """One entry per element, in first-appearance order: net movement plus the phases it went through."""
    order, out = [], {}
    for rec in records:
        el = rec['el']
        if el not in out:
            order.append(el)
            out[el] = {'el': el, 'tag': rec['tag'], 'lines': 0, 'first': None, 'last': None,
                       'phases': [], 'frames': 0, 'why': [], 'first_line': rec['line'], 'last_line': rec['line']}
        row = out[el]
        row['lines'] += 1
        row['last_line'] = rec['line']
        if row['first'] is None:
            row['first'] = rect(rec['from'])
        row['last'] = rect(rec['to'])
        if rec['ph'] not in row['phases']:
            row['phases'].append(rec['ph'])
        row['frames'] = max(row['frames'], int(rec['frames']))
        if rec['why'] not in row['why']:
            row['why'].append(rec['why'])
    return [out[el] for el in order]


def render(records, bad, source):
    out = ['[ui-move] reader: %s' % source,
           'move lines: %d parsed, %d unparsed' % (len(records), len(bad))]
    for row in sequence(records):
        first, last = row['first'], row['last']
        delta = tuple(round(last[i] - first[i], 1) for i in range(4))
        out.append('  %-22s %-9s %3d line(s)  :%-6d-%-6d  ph=%s  frames<=%d  from %s -> %s  net %s  why=%s'
                   % (row['el'], row['tag'], row['lines'], row['first_line'], row['last_line'],
                      '/'.join(row['phases']), row['frames'],
                      ','.join('%.1f' % v for v in first), ','.join('%.1f' % v for v in last),
                      ','.join('%+.1f' % v for v in delta), '/'.join(row['why'])))
    if bad:
        out.append('UNPARSED %d line(s): the emitter and this reader disagree on the field list' % len(bad))
        for number, line, reason in bad:
            out.append('  :%-6d %s  <- %s' % (number, reason, line[:160]))
    return '\n'.join(out) + '\n'


def main(argv=None):
    parser = argparse.ArgumentParser(description='Read the [ui-move]/[win-move] trace out of a session log.')
    parser.add_argument('--log', nargs='+', help='log file(s); stdin when omitted')
    parser.add_argument('--json', action='store_true', help='machine-readable output')
    args = parser.parse_args(argv)
    if args.log:
        lines = []
        for path in args.log:
            try:
                with open(path, encoding='utf-8', errors='replace') as handle:
                    lines.extend(handle.read().splitlines())
            except OSError as error:
                print('NOT_RUN: %s: %s' % (path, error.strerror), file=sys.stderr)
                return 3
        source = ', '.join(args.log)
    else:
        lines = sys.stdin.read().splitlines()
        source = 'stdin'
    records, bad = read(lines)
    if args.json:
        print(json.dumps({'source': source, 'records': records,
                          'unparsed': [{'line': n, 'reason': r, 'text': t} for n, t, r in bad],
                          'sequence': sequence(records)}, indent=1))
    else:
        sys.stdout.write(render(records, bad, source))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
