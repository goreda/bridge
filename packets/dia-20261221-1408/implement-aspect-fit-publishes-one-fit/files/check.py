#!/usr/bin/env python3
"""AspectFit: the two descriptions this type publishes - the NDC half-extents and the pixel rect - must be one fit.

Rule 173/174: the surface the claim names is the published struct's own fields. The desk host has no Swift toolchain,
so every desk check is a text arm (rule 170); the runtime witness is the lab's photon-measurement-tests run (AF5 and a
drawable whose leftover border is odd).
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
    say('the-four-refusals-are-unchanged',
        all(('guard %s > 0' % n) in fit for n in ('drawableW', 'drawableH', 'frameW', 'frameH')),
        'each non-positive dimension is still a typed refusal')
    print('CHECKS %d fail=%d' % (checks, fails))
    sys.exit(0 if fails == 0 else 1)

say('both-descriptions-come-from-one-rounding',
    'let w = min(drawableW, max(1, Int((Double(frameW) * s).rounded())))' in fit
    and 'scaleX: Double(w) / Double(drawableW)' in fit
    and 'scaleY: Double(h) / Double(drawableH)' in fit,
    'one rounded width and height feed both the rect and the published half-extents')
say('the-rect-never-exceeds-the-drawable',
    'min(drawableW, max(1,' in fit and 'min(drawableH, max(1,' in fit,
    'the rounded rect is clamped to the drawable on both axes')
say('the-leftover-goes-right-and-bottom',
    'let x = (drawableW - w) / 2' in fit and 'let y = (drawableH - h) / 2' in fit,
    'integer division puts the odd leftover pixel on the right and the bottom edge')
say('the-doc-names-the-leftover', 'extra pixel' in src and 'right and the bottom' in src,
    'the doc says where the odd pixel goes, so a symmetric check knows what to expect')
say('the-rect-is-the-rounded-answer',
    'pixelRect: PixelRect(x: x, y: y, w: w, h: h)' in fit,
    'the published pixel rect is built from the same rounded width and height as the half-extents')
say('no-unrounded-fit-dims-left', 'fitW' not in fit and 'fitH' not in fit,
    'no unrounded fit dimension survives to be published')
say('the-four-refusals-are-unchanged',
    all(('guard %s > 0' % n) in fit for n in ('drawableW', 'drawableH', 'frameW', 'frameH')),
    'each non-positive dimension is still a typed refusal')
print('CHECKS %d fail=%d' % (checks, fails))
sys.exit(0 if fails == 0 else 1)
