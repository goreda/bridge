#!/usr/bin/env python3
"""implement-unreadable-directory-is-not-an-empty-folder: the refusal names the folder; the shipped read is unchanged."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
src = (root / 'files' / 'candidate' / 'SubtitleAutoLoadDiscovery.swift').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('adds-the-refusal-names-the-folder-and-why',
      'case noUsableBasename' in src
      and 'case unreadableDirectory(path: String, reason: String)' in src
      and 'return .refused(.unreadableDirectory(path: listDir, reason: error.localizedDescription))' in src,
      'a folder that cannot be listed is a refusal carrying the folder and the system reason')

check('keeps-the-shipped-read-answers-empty',
      'public static func discover(forVideoPath' in src
      and 'if case .found(let candidates) = discoverOutcome(forVideoPath: videoPath) { return candidates }\n        return []' in src,
      'discover keeps its signature and answers [] for every refusal')

check('keeps-the-order-is-exact-then-tagged',
      'exact.sorted { $0.path < $1.path } + tagged.sorted { $0.path < $1.path }' in src,
      'the deterministic order is unchanged: exact basename first, then tagged by path')
sys.exit(1 if fails else 0)
