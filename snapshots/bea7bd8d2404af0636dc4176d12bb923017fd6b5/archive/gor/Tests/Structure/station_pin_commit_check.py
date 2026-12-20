"""A commit that touches a pinned station file must repin it in the same commit.

The pins live in threed-split-manifest.json as one current_sha256 per station file. Until now nothing
stopped a landing that edited a station and left the pin on the old bytes: a11c1bd9 did exactly that to
ThreeD/Source.swift and Control.swift, and the Architecture gates step failed hours later with "live station
is not the pinned current bytes" - a red that names the symptom and not the commit.

Usage: station_pin_commit_check.py --root <gor root> --base <rev>
Exit 0 when every commit in base..HEAD that touches a station file also touches the manifest.
"""
import argparse
import json
import pathlib
import subprocess
import sys

MANIFEST = 'Tests/Structure/threed-split-manifest.json'


def git(root, *args):
    return subprocess.run(['git', '-C', str(root)] + list(args), capture_output=True, text=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', required=True)
    ap.add_argument('--base', default='')
    a = ap.parse_args()
    root = pathlib.Path(a.root).resolve()
    man = json.loads((root / MANIFEST).read_text())
    stations = {v['file']: k for k, v in man['stations'].items()}
    base = a.base.strip()
    if not base:
        # No upstream to compare with: judge the tip commit alone rather than pass everything.
        base = 'HEAD~1'
    rev = git(root, 'rev-parse', '--verify', '--quiet', base + '^{commit}')
    if rev.returncode != 0:
        print('STATION_PINS base=%s unresolved (nothing compared; the base does not exist here)' % base)
        return 0
    commits = git(root, 'rev-list', '--no-merges', '%s..HEAD' % base).stdout.split()
    bad = []
    for c in commits:
        files = set(git(root, 'show', '--name-only', '--format=', c).stdout.split('\n'))
        # The manifest names paths relative to the gor root; git names them from the repository root.
        hit = sorted(s for s in stations if any(f == s or f.endswith('/' + s) for f in files))
        man_touched = any(f == MANIFEST or f.endswith('/' + MANIFEST) for f in files)
        if hit and not man_touched:
            bad.append((c[:12], hit))
    if bad:
        for c, hit in bad:
            print('::error::STATION_PIN_STALE commit %s touches %s without updating %s'
                  % (c, ', '.join(hit), MANIFEST))
        print('STATION_PINS commits=%d stale=%d' % (len(commits), len(bad)))
        return 1
    print('STATION_PINS commits=%d stale=0 stations=%d' % (len(commits), len(stations)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
