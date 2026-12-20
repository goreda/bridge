#!/usr/bin/env python3
"""publish-the-audio-state: the gap the change must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
O = (root / 'ObservationSurface.swift').read_text(encoding='utf-8').split('\n')
E = (root / 'EmbeddedVolumeState.swift').read_text(encoding='utf-8')
def ol(n): return O[n-1].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('case-volume-at-42', ol(42) == 'case volume = "volume"', 'line 42: %r' % ol(42))
check('case-mute-at-43', ol(43) == 'case mute = "mute"', 'line 43: %r' % ol(43))
check('case-sid-at-44', ol(44) == 'case sid = "sid"', 'line 44: %r' % ol(44))
check('store-publish-is-the-writer', 'public func publish(' in ' '.join(O), 'ObservationSurface.swift publish(')
check('audio-state-has-four-mutations', all(s in E for s in ('func setLevel', 'func setMuted', 'func set(level: Float', 'setOutputDeviceGlobalMute')), 'mutation sites')
check('no-publish-in-the-audio-state', 'publish(' not in E, 'publish( occurrences: %d' % E.count('publish('))
check('no-observation-property-in-the-audio-state', 'ObservationProperty' not in E, 'ObservationProperty occurrences: %d' % E.count('ObservationProperty'))
sys.exit(1 if fails else 0)
