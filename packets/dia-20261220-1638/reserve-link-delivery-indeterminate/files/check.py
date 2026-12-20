#!/usr/bin/env python3
"""reserve-link-delivery-indeterminate: five of the seven transport sites become a named refusal that is recorded twice.

Usage: check.py <dir holding magic-link-core.mjs and magic-link-routes.mjs>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
core = (root / 'magic-link-core.mjs').read_text(encoding='utf-8').split('\n')
rout = (root / 'magic-link-routes.mjs').read_text(encoding='utf-8').split('\n')
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

def at(L, n): return L[n - 1].strip() if len(L) >= n else ''

check('reserve-link-defined-at-31', at(core, 31).startswith('export async function reserveLink('), 'core:31')
check('deliver-is-awaited-inside-a-try', at(core, 51).startswith('try { receipt = await deliver('), 'core:51')
check('a-throw-becomes-a-named-refusal',
      at(core, 52) == "catch { return {accepted:false,reason:'delivery indeterminate'}; }", 'core:52')
check('the-routes-guard-on-that-refusal', at(rout, 134) == 'if (!outcome || outcome.accepted !== true) {', 'routes:134')
check('the-outcome-is-logged-at-137', 'console.log(deliveryOutcomeLine(' in at(rout, 137), 'routes:137')
check('the-outcome-is-stored-at-138', "await registry(env,'/delivery-outcome'" in at(rout, 138), 'routes:138')
sites = [i + 1 for i, l in enumerate(rout) if 'mail(env,' in l and 'async function mail(' not in l]
check('seven-transport-sites', sites == [126, 171, 248, 263, 319, 356, 389], 'sites=%s' % sites)
inside = [n for n in sites if any('deliver:async v=>' in at(rout, n - k) for k in (1, 2, 3))]
check('five-sites-are-inside-a-deliver-callback', inside == [126, 263, 319, 356, 389], 'inside=%s' % inside)
check('two-sites-are-outside-it', [n for n in sites if n not in inside] == [171, 248], 'outside=%s' % [n for n in sites if n not in inside])
sys.exit(1 if fails else 0)
