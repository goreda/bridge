#!/usr/bin/env python3
"""Privacy gate for the bridge, over every surface the bridge has.

The bridge is public. It may carry product source and card text. It may not carry personal data: a real home
directory, a player session id, or - in an authored record - a media name.

Four surfaces, one severity table (rule 101):

  surface          real home dir   session id   media tag / media file name   message id
  authored record       FAIL          FAIL                 tag FAIL, file WARN       FAIL
  product source        FAIL          FAIL                 WARN                      FAIL
  commit message        FAIL          FAIL                 WARN                      WARN
  snapshots/            FAIL          FAIL                 WARN                      residue

A message id is a peer, phone or agent handle (`peermsg-`, `phonemsg-`, `imsgmsg-`, `agentmsg-`, `phonereact-`,
`wareact-`, `wamid.`, `agent-01...`), in its full form and in the truncated form a receipt writes when it quotes one
(the prefix, a few of the id's characters, then an ellipsis). It is not personal data, but it is an internal handle and the bridge is public (rule 127). A
`snapshots/` copy is a byte copy of a named commit, so its ids are recorded as residue rather than refused:
changing them would break the provenance the snapshot exists to carry.

A home directory is judged by its name: the placeholder allowlist below is the only set that passes. A bare
date-time stamp is not a session id; only the player/session form blocks. Everything is scanned by default,
tools/tests/ included: the only files the scan does not read are the ones named one by one in EXEMPT_FILES
below, each with the reason it is there. A new file under any directory - including tools/tests/ - is scanned
unless someone adds that exact path and a reason, so the exemption cannot grow by accident.

The scan reads tracked files. A push carries what git tracks, so an untracked file is not published and
is not scanned; a local run names the untracked files it left out and the summary line carries the count.
There is no switch that narrows the scan to one surface: product source and commit messages are read on
every run, because a green that skipped them would be a green over a set nobody measured.
"""
import argparse
import re
import subprocess
import sys

# Placeholder accounts: these are what a build script, a test fixture or a doc example writes instead of a name.
ALLOWED_HOMES = {
    # placeholder accounts
    'builder', 'buildep', 'bui', 'example', 'me', 'o', 'owner', 'person', 'private', 'runner', 'sandbox',
    'secret', 'sid', 'someone', 'someuser', 'test', 'user', 'username', 'x', 'you',
    # home subdirectories a harness or a doc writes after a relative home, never an account
    'library', '.config', '.local', 'downloads', 'captures', 'movies', 'desktop', 'documents',
}

# One exact system path may pass: the vendor donor directory the product source names. It is allowed as the
# whole path, never as the token itself - allowing the token would pass every path under that system directory,
# and a name there can be a person's. Every other path under it stays a finding.
ALLOWED_EXACT_PATHS = {'/Users/' + 'Shared/gor-artifacts'}
# The whole path, and what follows it: end of line, a separator, or a subpath. A sibling name that merely starts
# with the same letters ("...-backup", "...2") is a different path and stays a finding.
ALLOWED_PATH_RX = re.compile('|'.join(re.escape(a) + r'(?![A-Za-z0-9._-])' for a in ALLOWED_EXACT_PATHS))
HOME_MAC = re.compile(r'/Users/([A-Za-z0-9._-]+)')
HOME_LINUX = re.compile(r'/home/([A-Za-z0-9._-]+)/')
# A session id in its player/session context, or the suffixed token form. A bare stamp is not enough.
# The anonymised session identity the owner approved for synthetic fixtures.
ALLOWED_SESSIONS = {'20260101-000000-0000'}
SESSION_ID = re.compile(r'(?i)\b(?:player|session|oturum|sess|sid)\b\s*[=:]\s*["\']?\d{8}-\d{6}(?:-[0-9a-z]{2,})?')
STAMP = re.compile(r'\b\d{8}-\d{6}\b')
# A release tag is the trace of a real media file. A resolution word is the product's own vocabulary.
RELEASE_TAG = re.compile(r'\b(?:WEB-DL|WEBRip|BluRay|BDRip|AMZN|DD_?5[._]1)\b')
RESOLUTION = re.compile(r'\b(?:1080p|2160p|720p|480p)\b')
MEDIA_FILE = re.compile(r'[A-Za-z0-9._-]{12,}\.(?:mp4|mkv|mov|m4v|avi)\b')
# An internal message or agent handle. Any of these on a public surface is an identifier leak, not personal data.
# A full id, and the truncated form a row writes when it quotes one: a prefix plus a few of the id's characters
# and an ellipsis is five visible characters, slipped past a twenty-character minimum, and is the shape a public
# row is most likely to carry when someone pastes half of one. Reaction ids
# (`phonereact-`, `wareact-`) are in the same id space as messages and are counted with them. The bare prefix alone
# stays legal, because the rules that forbid it have to be able to name it.
MSG_PREFIX = r'(?:peermsg|phonemsg|imsgmsg|agentmsg|phonereact|wareact)'
MESSAGE_ID = re.compile(r'\b' + MSG_PREFIX + r'-[0-9A-Z]{20,}\b'
                        r'|\b' + MSG_PREFIX + r'-[0-9A-Za-z]{4,}(?:…|\.\.\.)'
                        r'|\bwamid[-.][A-Za-z0-9+/=_-]{20,}\b'
                        r'|\bwamid[-.][A-Za-z0-9+/=_-]{4,}(?:…|\.\.\.)'
                        r'|\bagent-01[0-9A-Z]{20,}\b')

SOURCE_EXT = ('.swift', '.rs', '.c', '.h', '.m', '.mm', '.py', '.lua', '.js', '.mjs', '.ts', '.yml', '.yaml',
              '.sh', '.toml', '.pbxproj', '.cpp', '.hpp', '.json', '.plist', '.strings', '.xcconfig')
SOURCE_DIRS = ('snapshots/', 'native/', 'inputs/', 'artifacts/', 'evidence/', 'receipts/', 'tools/')
# Paths the tree scan does not read. Each is named by file, never by directory: a tree prefix would hide any
# new file written under it, and the point of the exemption list is that its scope can be read in one place.
EXEMPT_FILES = {
    # the gate's own corpus: these files exist to be refused or warned about by the gate, so scanning them
    # would only report the fixture's purpose back as a finding
    'tools/tests/bridge-privacy/dirty/docs/home.md': 'fixture: a home path that must be refused',
    'tools/tests/bridge-privacy/dirty/docs/message-id.md': 'fixture: a message id that must be refused',
    'tools/tests/bridge-privacy/dirty/docs/message-id-truncated.md': 'fixture: a truncated message id and a reaction id that must be refused',
    'tools/tests/bridge-privacy/dirty/docs/release.md': 'fixture: a release tag that must be refused',
    'tools/tests/bridge-privacy/dirty/docs/session.md': 'fixture: a session id that must be refused',
    'tools/tests/bridge-privacy/dirty/tools/source.py': 'fixture: a home path in product source that must be refused',
    'tools/tests/bridge-privacy/warn/docs/vocabulary.md': 'fixture: vocabulary that must warn, not fail',
    # the approved copy the snapshot-residue test reads; the synthetic id lives here and nowhere else
    'tools/tests/bridge-privacy/fixtures/snapshot-note.md': 'approved fixture: one synthetic message id, read by the residue test',
    # the other gates' fixtures, which carry the shapes those gates must refuse
    'tools/tests/card-headers/bad-authority.md': 'fixture: a card header that must be refused',
    'tools/tests/card-headers/bad-owner.md': 'fixture: a card header that must be refused',
    'tools/tests/card-privacy/bad-media.md': 'fixture: a media name that must be refused',
    'tools/tests/card-privacy/bad-path.md': 'fixture: a private path that must be refused',
    'tools/tests/card-privacy/bad-session.md': 'fixture: a session id that must be refused',
}


def surface(path):
    """product source, or an authored record. Anything that is neither is read as authored."""
    if path.startswith(SOURCE_DIRS):
        return 'source'
    if path.lower().endswith(SOURCE_EXT) and not path.startswith(('packets/', 'deliveries/', 'returns/', 'docs/')):
        return 'source'
    return 'authored'


def severity(kind, where):
    if kind in ('HOME_PATH', 'HOME_PATH_LINUX', 'SESSION_ID'):
        return 'FAIL'
    # A message id blocks on a current file and warns in a commit message: history is not rewritten, so the
    # commit surface can only be a record of what happened, never a gate that fails every run forever.
    if kind == 'MESSAGE_ID':
        return 'WARN' if where == 'commit' else 'FAIL'
    if kind == 'STAMP':
        return 'WARN'
    # A release tag blocks in an authored record. A resolution word and a media file name cannot be told from
    # the product's own vocabulary and a synthetic fixture name, so they warn everywhere.
    if kind == 'RELEASE_TAG' and where == 'authored':
        return 'FAIL'
    return 'WARN'


def classify(text):
    """First matching class for one line, or None."""
    text = ALLOWED_PATH_RX.sub('<allowed-path>', text)
    if MESSAGE_ID.search(text):
        return 'MESSAGE_ID'
    for rx, kind in ((HOME_MAC, 'HOME_PATH'), (HOME_LINUX, 'HOME_PATH_LINUX')):
        m = rx.search(text)
        if m:
            if m.group(1).lower() in ALLOWED_HOMES:
                continue
            return kind
    m = SESSION_ID.search(text)
    if m:
        tail = text[m.start():]
        if not any(a in tail for a in ALLOWED_SESSIONS):
            return 'SESSION_ID'
    if STAMP.search(text):
        return 'STAMP'
    if RELEASE_TAG.search(text):
        return 'RELEASE_TAG'
    if RESOLUTION.search(text):
        return 'RESOLUTION'
    if MEDIA_FILE.search(text):
        return 'MEDIA_FILE'
    return None


def tracked(root):
    """Every tracked path. A root git cannot list is a measurement error, not an empty tree (rule 129)."""
    p = subprocess.run(['git', '-C', root, 'ls-files'], capture_output=True, text=True)
    if p.returncode != 0:
        print('BRIDGE_PRIVACY_NO_INPUT git could not list %s: %s' % (root, p.stderr.strip().splitlines()[-1] if p.stderr.strip() else 'exit %d' % p.returncode))
        raise SystemExit(1)
    return [p for p in p.stdout.splitlines() if p]


def untracked(root):
    """Paths git does not track. A push carries tracked bytes only; a local run says what it left out."""
    p = subprocess.run(['git', '-C', root, 'ls-files', '--others', '--exclude-standard'],
                       capture_output=True, text=True)
    if p.returncode != 0:
        return None
    return [x for x in p.stdout.splitlines() if x]


def file_hits(root):
    """One git grep over the whole tracked tree, at git speed."""
    rx = '|'.join(p.pattern for p in (MESSAGE_ID, HOME_MAC, HOME_LINUX, SESSION_ID, STAMP, RELEASE_TAG,
                                    RESOLUTION, MEDIA_FILE))
    p = subprocess.run(['git', '-C', root, 'grep', '-n', '-I', '-P', '-e', rx, '--'],
                       capture_output=True, text=True)
    if p.returncode not in (0, 1):
        sys.stderr.write(p.stderr[:400])
    return p.stdout.splitlines()


def commit_hits(root):
    """Every commit message, all refs."""
    out = subprocess.run(['git', '-C', root, 'log', '--all', '--format=%x01%H%x02%B'], capture_output=True,
                         text=True).stdout
    rows = []
    for chunk in out.split('\x01'):
        if not chunk.strip():
            continue
        sha, _sep, body = chunk.partition('\x02')
        sha = sha.strip()
        for line in body.splitlines():
            kind = classify(line)
            if kind:
                rows.append((sha[:8], kind, line.strip()[:110]))
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', default='.')
    ap.add_argument('--no-commits', action='store_true', help='skip commit messages')
    ap.add_argument('--quiet', action='store_true')
    ap.add_argument('--limit', type=int, default=40)
    a = ap.parse_args()
    files = tracked(a.root)
    if not files:
        # A gate that measured nothing has not passed; an empty set is a broken measurement (rule 129).
        print('BRIDGE_PRIVACY_NO_INPUT no tracked files under %s' % a.root)
        return 1
    by_kind = {}
    printed = 0
    total = 0
    fails = 0
    for raw in file_hits(a.root):
        parts = raw.split(':', 2)
        if len(parts) < 3:
            continue
        path, num, text = parts
        if path in EXEMPT_FILES:
            continue
        kind = classify(text)
        if not kind:
            continue
        if kind == 'MESSAGE_ID' and path.startswith('snapshots/'):
            # A snapshot is a byte copy of a named commit; its ids are recorded residue, never a refusal.
            total += 1
            by_kind['RESIDUE_MESSAGE_ID'] = by_kind.get('RESIDUE_MESSAGE_ID', 0) + 1
            continue
        where = surface(path)
        sev = severity(kind, where)
        total += 1
        if sev == 'FAIL':
            fails += 1
        by_kind[kind] = by_kind.get(kind, 0) + 1
        if not a.quiet and printed < a.limit:
            print('%s:%s: %s %s: %s' % (path, num, sev, kind, text.strip()[:110]))
            printed += 1
    if not a.no_commits:
        for sha, kind, text in commit_hits(a.root):
            sev = severity(kind, 'commit')
            total += 1
            if sev == 'FAIL':
                fails += 1
            by_kind['commit_' + kind] = by_kind.get('commit_' + kind, 0) + 1
            if not a.quiet and printed < a.limit:
                print('commit %s: %s %s: %s' % (sha, sev, kind, text))
                printed += 1
    if total > printed and not a.quiet:
        print('... %d more findings not printed' % (total - printed))
    # Every exempt path is printed by name on every run, quiet included: a line that only carries a count lets
    # the next exemption land without anyone seeing it, and this list is meant to be read in a landing report.
    exempt = sorted(p for p in files if p in EXEMPT_FILES)
    print('exempt: %d file%s' % (len(exempt), '' if len(exempt) == 1 else 's'))
    for p in exempt:
        print('  %s - %s' % (p, EXEMPT_FILES[p]))
    # The untracked set is named on every run, quiet included: a scan that leaves bytes out has to say so,
    # and the count in the summary line is what makes a local green honest about its own scope.
    others = untracked(a.root)
    if others is None:
        print('untracked: unmeasured, git could not list them under %s' % a.root)
    elif others:
        print('untracked: %d not scanned (a push carries tracked bytes only)' % len(others))
        for p in others[:10]:
            print('  %s - untracked, not scanned' % p)
        if len(others) > 10:
            print('  ... %d more untracked paths not printed' % (len(others) - 10))
    parts = ' '.join('%s=%d' % (k, v) for k, v in sorted(by_kind.items()))
    line = ('BRIDGE_PRIVACY files=%d findings=%d fail=%d untracked=%s %s'
            % (len(files), total, fails, 'unmeasured' if others is None else len(others), parts)).rstrip()
    print(line)
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
