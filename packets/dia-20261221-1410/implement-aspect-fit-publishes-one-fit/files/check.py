#!/usr/bin/env python3
"""AspectFit: one fit, published twice - and no conversion that can trap.

Rule 173/174: the surface the claim names is the published struct's own fields. The desk host has no Swift toolchain, so
every desk check is a text arm (rule 170); the runtime witness is the lab's photon-measurement-tests run, which must keep
AF5 and add a frame whose product rounds to or past the drawable (a dimension at Int.max) and assert the call does not
trap and the rect is the drawable.
Usage: python3 files/check.py <AspectFit.swift> [baseline|patched]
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


fit = fn('public static func fit(')

if mode == 'baseline':
    say('x-and-w-round-independently',
        'Int(x.rounded())' in fit and 'Int(fitW.rounded())' in fit,
        'the rect\'s origin and its width are rounded from two different doubles, so the two borders can differ')
    say('the-scale-is-the-unrounded-fit', 'scaleX: fitW / Double(drawableW)' in fit,
        'the published half-extents come from the unrounded fit while the rect comes from rounded values')
    say('the-doc-claims-symmetric-borders', 'Letterbox checks are symmetric' in src,
        'the type\'s own doc says the letterbox is symmetric')
    say('the-clamp-follows-the-conversion',
        'Int(fitW.rounded())' in fit and 'min(' not in fit.split('let fitW')[1].split('\n')[0],
        'the conversion to Int happens first and nothing clamps in the Double domain, so a product at Int.max traps')
    print('CHECKS %d fail=%d' % (checks, fails))
    sys.exit(0 if fails == 0 else 1)

say('the-clamp-runs-before-the-conversion',
    'let fitW = max(1, (Double(frameW) * s).rounded())' in fit
    and 'let w = fitW >= Double(drawableW) ? drawableW : Int(fitW)' in fit
    and 'let h = fitH >= Double(drawableH) ? drawableH : Int(fitH)' in fit,
    'the clamp runs in the Double domain and a product at or past the drawable takes the drawable integer, so no admitted input can trap')
say('both-descriptions-come-from-one-rounding',
    'scaleX: Double(w) / Double(drawableW)' in fit and 'scaleY: Double(h) / Double(drawableH)' in fit,
    'the published half-extents are the rect\'s own fraction of the drawable')
say('the-rect-is-the-rounded-answer', 'pixelRect: PixelRect(x: x, y: y, w: w, h: h)' in fit,
    'the published pixel rect is built from the same rounded width and height as the half-extents')
say('the-leftover-goes-right-and-bottom',
    'let x = (drawableW - w) / 2' in fit and 'let y = (drawableH - h) / 2' in fit,
    'integer division puts the odd leftover pixel on the right and the bottom edge')
say('the-doc-names-the-leftover', 'extra pixel' in src and 'right and the bottom' in src,
    'the doc says where the odd pixel goes, so a symmetric check knows what to expect')
say('the-four-refusals-are-unchanged',
    all(('guard %s > 0' % n) in fit for n in ('drawableW', 'drawableH', 'frameW', 'frameH')),
    'each non-positive dimension is still a typed refusal')
print('CHECKS %d fail=%d' % (checks, fails))
sys.exit(0 if fails == 0 else 1)
