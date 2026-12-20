#!/usr/bin/env python3
"""hls-state-stays-failed: a refreshed playlist keeps reading failed."""
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
T = (root / 'LabHLSPlaylist.swift').read_text(encoding='utf-8').split('\n')
def line(n): return T[n-1].strip()
sites = [i + 1 for i, l in enumerate(T) if re.search(r'\bstate = "', l)]
playing = [i + 1 for i, l in enumerate(T) if re.search(r'state = "playing"', l)]
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('failure-sets-failed', line(327) == 'if failures > maxFailures { state = "failed"; return nil }', 'line 327: %r' % line(327))
check('update-clears-failures', line(308) == 'failures = 0', 'line 308: %r' % line(308))
check('update-revives-only-init-and-reconnecting', line(309) == 'if state == "init" || state == "reconnecting" { state = "playing" }', 'line 309: %r' % line(309))
check('state-assignment-sites-are-five', sites == [252, 309, 310, 327, 328], 'sites=%r' % sites)
check('playing-is-assigned-once', playing == [309], 'playing sites=%r' % playing)
check('nothing-reads-failed', sum(1 for l in T if 'state == "failed"' in l) == 0, 'reads of state == "failed"')
sys.exit(1 if fails else 0)
