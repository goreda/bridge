#!/usr/bin/env python3
"""report-zoomed-rail-origin-against-the-ceiling: the slice carries the unclamped origin, and the harness transcribes it."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
slice_text = (root / 'files' / 'slices' / 'PPController-Crop-1466-1540.swift').read_text(encoding='utf-8')
harness = (root / 'files' / 'harness' / 'main.swift').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('keeps-the-slice-carries-the-unclamped-origin',
      'y: spineChromeBounds.midY - h / 2' in slice_text,
      'the slice still places the scaled box by its midY with no ceiling clamp')

check('keeps-the-slice-carries-the-height-cap',
      'let h = min(spineChromeBounds.height * fovScale, ceilingRect.height)' in slice_text,
      'the slice still caps the height at the ceiling')

check('adds-the-harness-transcribes-both-steps',
      'slice :28-33' in harness and 'slice :54-60' in harness,
      'the harness names the slice lines it copies' if 'slice :28-33' in harness and 'slice :54-60' in harness
      else 'a transcription marker is missing')

clamped = 'min(y, ceiling.maxY - h)' in harness
check('adds-the-harness-does-not-clamp-the-origin', not clamped,
      'the harness leaves the origin unclamped, as the slice does' if not clamped
      else 'the harness clamps the origin, so it cannot measure the slice')
sys.exit(1 if fails else 0)
