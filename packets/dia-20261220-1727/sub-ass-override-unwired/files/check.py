#!/usr/bin/env python3
"""sub-ass-override-unwired: the vendor config forces it, the module documents it, and no code reads it.

Usage: check.py <dir holding mpv.conf, SubtitleController.swift, SubtitleSidecarSession.swift and scan.tsv>
"""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
conf = (root / 'mpv.conf').read_text(encoding='utf-8').split('\n')
ctl = (root / 'SubtitleController.swift').read_text(encoding='utf-8').split('\n')
ses = (root / 'SubtitleSidecarSession.swift').read_text(encoding='utf-8').split('\n')
scan = [l.split('\t') for l in (root / 'scan.tsv').read_text(encoding='utf-8').splitlines() if l.strip()][1:]
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-vendor-config-forces-it', conf[76].strip() == 'sub-ass-override=force', 'mpv.conf:77 %r' % conf[76].strip())
check('seven-mentions-in-the-sources', len(scan) == 7, 'mentions=%d' % len(scan))
check('every-mention-is-a-comment', all(r[2].lstrip().startswith('//') for r in scan), 'non-comment mentions=%s' % [r[1] for r in scan if not r[2].lstrip().startswith('//')])
check('the-policy-exists-as-a-parameter', 'public init(overridePolicy: SubtitleOverridePolicy? = nil)' in '\n'.join(ctl), 'SubtitleController.swift:43')
sites = [i + 1 for i, l in enumerate(ses) if 'SubtitleController(' in l]
check('three-sites-pass-nothing', sites == [66, 96, 252] and all(ses[n-1].strip().endswith('SubtitleController()') for n in sites), 'sites=%s' % sites)
sys.exit(1 if fails else 0)
