#!/usr/bin/env python3
"""FrameCadence: how expire() measures and keeps the interval window.

Rule 173/174: the surface this claim names is the printed FRAME-INTERVAL line. The desk host has no Swift toolchain, so
every desk check is a text arm (rule 170) reading the walk's own shape: the budget's origin, the straddler's order, and
the restored order. The line's survival across expiries is the lab's test surface, named in the SPEC.
Usage: python3 files/check.py <FrameCadence.swift> [baseline|patched]
"""
import sys

src = open(sys.argv[1], encoding='utf-8').read()
mode = sys.argv[2] if len(sys.argv) > 2 else 'baseline'
checks = 0
fails = 0


def say(name, ok, detail):
    global checks, fails
    checks += 1
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


def fn(name):
    s = src.index(name)
    depth = 0
    started = False
    for i in range(s, len(src)):
        if src[i] == '{':
            depth += 1
            started = True
        elif src[i] == '}':
            depth -= 1
            if started and depth == 0:
                return src[s:i + 1]
    return ''


expire = fn('public mutating func expire(')
loop = expire[expire.index('for dt in intervalSamples.reversed()'):] if 'intervalSamples.reversed()' in expire else ''

if mode == 'baseline':
    say('walk-starts-at-the-session-origin', 'var walked = first' in expire,
        'expire walks the intervals from firstCompleted, the first present of the session')
    say('the-cutoff-is-a-clock-comparison', 'let cutoff = now - Self.windowSeconds' in expire
        and 'if walked >= cutoff' in expire,
        'the retained window is decided by comparing a walked clock against a cutoff')
    say('nothing-walks-backwards', 'intervalSamples.reversed()' not in expire,
        'no walk counts back from the newest sample')
    say('the-budget-ignores-the-gap', 'max(0, now -' not in expire,
        'the budget starts at the session origin, so the gap between the newest completion and now is not counted')
    print('CHECKS %d fail=%d' % (checks, fails))
    sys.exit(0 if fails == 0 else 1)

say('the-gap-to-now-is-in-the-budget', 'var walked = max(0, now - (lastCompleted ?? now))' in expire,
    'the budget begins at the gap between the newest completion and now, so a stale window keeps nothing')
say('a-full-window-gap-keeps-nothing', 'if walked < Self.windowSeconds {' in expire,
    'a gap of a full window leaves no interval in it, so the newest sample is not appended unconditionally')
say('the-straddler-is-kept-once',
    loop != '' and loop.index('keepIntervals.append(dt)') < loop.index('walked += dt')
    and 'if walked >= Self.windowSeconds { break }' in loop,
    'the interval is kept BEFORE the budget is charged, so the one that crosses the edge is kept once')
say('the-walks-own-boundary-is-not-a-cutoff',
    'walked = first' not in expire and 'if walked >= cutoff' not in expire,
    'this walk does not begin at firstCompleted and this walk\'s own boundary is the budget comparison, not a '
    'cutoff; a cutoff clock may remain in the file for the pts-delta filter that card 1352 landed')
say('the-order-is-restored', 'intervalSamples = Array(keepIntervals.reversed())' in expire,
    'the kept samples are put back in their original order')
say('the-window-still-guards-on-the-session-age',
    'guard let first = firstCompleted, now - first > Self.windowSeconds else { return }' in expire,
    'the guard that decides whether to walk at all is unchanged')
say('work-pruning-untouched',
    'if workSamples.count > intervalSamples.count + 1 {' in expire
    and 'workSamples = Array(workSamples.suffix(intervalSamples.count + 1))' in expire,
    'the work-sample pruning still follows the interval count')
print('CHECKS %d fail=%d' % (checks, fails))
sys.exit(0 if fails == 0 else 1)
