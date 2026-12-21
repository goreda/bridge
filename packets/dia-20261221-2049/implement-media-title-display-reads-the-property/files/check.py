#!/usr/bin/env python3
"""media title display reads the property, not the key.

The claim is a chain over carried bytes at gor 2ddfc14e: the on-screen title comes from the mpv property
`media-title` read by the controller, the controller caches it in `lastMediaTitle`, and the fallback when no title
is available derives one from the file path. The observation surface's own `mediaTitle` key is declared there and
written into engine state, and the carried display ranges hold no read of it.
"""
import hashlib
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
slices = here / 'slices'
fails = checks = 0


def check(name, ok, detail=''):
    global fails, checks
    checks += 1
    if not ok:
        fails += 1
    print('CHECK %s %s%s' % (name, 'PASS' if ok else 'FAIL', (' ' + detail) if detail else ''))


def text(name):
    p = slices / name
    return p.read_text(encoding='utf-8') if p.is_file() else ''


baseline = (slices / 'ObservationSurface.swift')
bb = baseline.read_bytes() if baseline.is_file() else b''
check('the_baseline_slice_is_the_pinned_bytes',
      len(bb) == 5780
      and hashlib.sha256(bb).hexdigest() == '206cbc0e2af2bea0070e31212cc17a1af06a7f58e455f0244b540c5135cb53fd'
      and bb.decode('utf-8').count('\n') == 160,
      'bytes=%d lines=%d' % (len(bb), bb.decode('utf-8').count('\n') if bb else 0))

display = text('PPController-display-block.txt')
cache = text('PPController-last-media-title.txt')
check('the_display_block_reads_the_mpv_property',
      'results["media-title"] as? String' in display and 'spineUI.setTitle(t)' in display,
      'property read=%s title set=%s'
      % ('yes' if 'results["media-title"] as? String' in display else 'no',
         'yes' if 'spineUI.setTitle(t)' in display else 'no'))

check('the_display_block_caches_the_title_for_later_consumers',
      'if t != lastMediaTitle, !t.isEmpty { lastMediaTitle = t }' in display
      and 'private var lastMediaTitle:' in cache,
      'cache write=%s cache field=%s'
      % ('yes' if 'lastMediaTitle = t' in display else 'no',
         'yes' if 'private var lastMediaTitle:' in cache else 'no'))

check('the_carried_display_ranges_hold_no_read_of_the_key',
      'state.mediaTitle' not in display and 'state.mediaTitle' not in cache
      and 'observe(.mediaTitle)' not in display,
      'display range bytes=%d, cache range bytes=%d' % (len(display), len(cache)))

store = text('EngineObservation-media-title-store.txt')
check('the_key_is_written_into_engine_state',
      'state.mediaTitle = string(.mediaTitle)' in store,
      'store write=%s' % ('yes' if 'state.mediaTitle = string(.mediaTitle)' in store else 'no'))

publish = text('GorAVEmbeddedSession-publish-media-title.txt')
check('the_publisher_supplies_the_key_with_its_own_fallback',
      'observations.publish(.mediaTitle, .string(md["title"] ?? titleFallback))' in publish
      and 'observations.publish(.mediaTitle, .string(titleFallback))' in publish,
      'metadata branch and fallback branch both carried')

fallback = text('SubtitleView-parse-media-title.txt')
check('the_fallback_derives_the_title_from_the_file_path',
      'static func parseMediaTitle(mediaTitle: String?, filePath: String)' in fallback
      and 'URL(fileURLWithPath: filePath).deletingPathExtension().lastPathComponent' in fallback,
      'parseMediaTitle and the path derivation both carried')

pins = (here / 'pins.tsv').read_text(encoding='utf-8').splitlines()[1:]
bad = []
for row in pins:
    src, shipped, lines, nbytes, sha, _what = row.split('\t')
    p = here.parent / shipped
    body = p.read_bytes() if p.is_file() else b''
    if len(body) != int(nbytes) or hashlib.sha256(body).hexdigest() != sha:
        bad.append(shipped)
    elif lines != '-' and body.decode('utf-8').count('\n') != int(lines.split('-')[1]) - int(lines.split('-')[0]) + 1:
        bad.append(shipped + ' (line count)')
check('each_carried_range_matches_its_pinned_bytes', not bad,
      'ranges=%d mismatched=%d%s' % (len(pins), len(bad), (' ' + ','.join(bad)) if bad else ''))

anchors = (here / 'anchors.tsv').read_text(encoding='utf-8').splitlines()[1:]
carried = {}
for p in sorted(slices.glob('*.txt')) + [slices / 'ObservationSurface.swift']:
    for line in p.read_text(encoding='utf-8').split('\n'):
        carried[hashlib.sha256(line.encode()).hexdigest()] = p.name
missing = [(a.split('\t')[0], a.split('\t')[2][:50]) for a in anchors
           if hashlib.sha256(a.split('\t')[2].encode()).hexdigest() not in carried
           and a.split('\t')[1] not in carried]
check('each_named_anchor_line_is_in_a_carried_range', not missing,
      'anchors=%d missing=%d%s' % (len(anchors), len(missing), (' ' + str(missing)) if missing else ''))

changed = display.replace('spineUI.setTitle(t)', 'spineUI.setTitle("x")')
check('arm_a_changed_display_line_fails_check_two',
      'spineUI.setTitle(t)' not in changed and changed != display,
      'mutated=%s' % ('yes' if changed != display else 'no'))

keyed = display.replace('if let t = results["media-title"] as? String',
                        'if let t = state.mediaTitle as? String')
check('arm_a_key_read_inside_the_display_range_fails_check_four',
      'state.mediaTitle' in keyed and 'state.mediaTitle' not in display,
      'mutated=%s' % ('yes' if keyed != display else 'no'))

print('CHECKS media-title-display checks=%d pass=%d fail=%d' % (checks, checks - fails, fails))
sys.exit(0 if fails == 0 else 1)
