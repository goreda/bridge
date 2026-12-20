#!/usr/bin/env python3
"""Name the input that changed the Swift build plan between two updates.

Owner question 2026-12-19: a delivery changed 82 files and the build recompiled 243, with .build
alive. "Add a cache" cannot answer that; the plan has to say which input moved. This records one
fingerprint per plan input before the build and prints, after it, exactly which inputs differ from
the previous run. It reads and writes only inside .build and never fails the build.

  gor-build-plan.py save  <project_root>   before the build: keep the previous fingerprint
  gor-build-plan.py diff  <project_root>   after the build: print what changed, then store this run
"""
import hashlib
import json
import os
import subprocess
import sys

STATE = '.build/.gor-build-plan.json'
PREV = '.build/.gor-build-plan-previous.json'
PRODUCTS = ('Package.swift', 'Packages/gorav/Package.swift', 'Package.resolved')


def sha(path):
    try:
        with open(path, 'rb') as f:
            return hashlib.sha256(f.read()).hexdigest()
    except OSError:
        return 'absent'


def out(args):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=60).stdout.strip()
    except Exception:
        return ''


def source_list(root):
    """The path set SwiftPM plans over. A file added or renamed changes the plan; contents do not."""
    paths = []
    for base in ('Sources', 'Packages/gorav/Sources'):
        for dirpath, dirnames, filenames in os.walk(os.path.join(root, base)):
            dirnames[:] = sorted(d for d in dirnames if d not in ('.build', 'archive'))
            for name in sorted(filenames):
                if name.endswith('.swift'):
                    paths.append(os.path.relpath(os.path.join(dirpath, name), root))
    return hashlib.sha256('\n'.join(sorted(paths)).encode()).hexdigest(), len(paths)


def provider_dirs(root):
    base = os.path.join(root, '.build', 'gorav-provider')
    try:
        return sorted(d for d in os.listdir(base) if os.path.isdir(os.path.join(base, d)))
    except OSError:
        return []


def fingerprint(root):
    count_sha, count = source_list(root)
    swift = out(['swift', '--version']).splitlines()
    return {
        'package_manifest': sha(os.path.join(root, 'Package.swift')),
        'gorav_manifest': sha(os.path.join(root, 'Packages/gorav/Package.swift')),
        'resolved': sha(os.path.join(root, 'Package.resolved')),
        'swift': swift[0] if swift else 'unknown',
        'sdk': out(['xcrun', '--show-sdk-version']) + ' ' + out(['xcrun', '--show-sdk-path']),
        'sources': '%s (%d files)' % (count_sha[:16], count),
        'provider_dirs': ', '.join(provider_dirs(root)) or 'none',
        'export_prefix': os.environ.get('GOR_EXPORT_PREFIX', ''),
        'export_link': os.environ.get('GOR_EXPORT_LINK', ''),
        'gorav_provider': os.environ.get('GORAV_PROVIDER', '7.1-full-codec'),
        'build_flags': os.environ.get('GOR_BUILD_JOBS', '4') + '/' + os.environ.get('GOR_BUILD_PRIORITY', 'background'),
    }


def main(argv):
    if len(argv) != 3 or argv[1] not in ('save', 'diff'):
        print('usage: gor-build-plan.py save|diff <project_root>', file=sys.stderr)
        return 2
    root = argv[2]
    state = os.path.join(root, STATE)
    prev = os.path.join(root, PREV)
    if argv[1] == 'save':
        try:
            if os.path.exists(state):
                os.replace(state, prev)
            else:
                try:
                    os.unlink(prev)
                except OSError:
                    pass
        except OSError:
            pass
        return 0
    now = fingerprint(root)
    try:
        with open(prev) as f:
            before = json.load(f)
    except (OSError, ValueError):
        before = {}
    changed = []
    for key in sorted(now):
        was = before.get(key)
        if was is None:
            continue
        if was != now[key]:
            changed.append('%s: %r -> %r' % (key, was, now[key]))
    if not before:
        print('plan: no previous fingerprint; this run records the baseline')
    elif changed:
        print('plan changed: ' + '; '.join(changed))
    else:
        print('plan unchanged: every input SwiftPM plans from is identical to the last build')
    try:
        with open(state, 'w') as f:
            json.dump(now, f, indent=1, sort_keys=True)
    except OSError:
        pass
    return 0


if __name__ == '__main__':
    raise SystemExit(main(sys.argv))
