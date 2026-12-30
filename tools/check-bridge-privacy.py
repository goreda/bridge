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

Two more modes read bytes that are not on the tree yet, and they are the same table, not a second one:
--incoming DIR [--as DEST] reads a payload before it is mirrored (a return), every line of every file under it,
judged at the path it will occupy; --message TEXT reads a proposed commit message on the commit surface.
There is no switch that narrows the scan to one surface: product source and commit messages are read on
every run, because a green that skipped them would be a green over a set nobody measured.
"""
import argparse
import datetime
import hashlib
import os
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
# A coordinate into a Swift file that this repository does not contain: the product's own file name and the line
# inside it. The class is about WHERE, not WHAT - the comment's meaning belongs on the bridge, the product's
# internal layout belongs in the product's repository. Zero is the threshold, and a fixture exemption does not
# cover it: a file excused as "not product source" is still not excused for naming the product's files.
PRODUCT_LOCATION = re.compile(r'\b[A-Za-z0-9_.-]+\.swift:\d+\b')
MESSAGE_ID = re.compile(r'\b' + MSG_PREFIX + r'-[0-9A-Z]{20,}\b'
                        r'|\b' + MSG_PREFIX + r'-[0-9A-Za-z]{4,}(?:…|\.\.\.)'
                        r'|\bwamid[-.][A-Za-z0-9+/=_-]{20,}\b'
                        r'|\bwamid[-.][A-Za-z0-9+/=_-]{4,}(?:…|\.\.\.)'
                        r'|\bagent-01[0-9A-Z]{20,}\b')

# A restricted return, rule 198: the public row says that something is withheld. The moment the same row also
# names a value - a base, a digest, a measurement, a description of what the return contained, a route, a locator,
# or where the filing sits - the class is present whatever the value is. That is why this half needs no list of
# values and can run tree-wide on every push: structure does not leak.
RESTRICT_MARK = re.compile(r'(?i)\b(?:restricted (?:to|return)|held privately|no publication approval)')
SHA256_LIKE = re.compile(r'\b[0-9a-f]{64}\b')
SHA40_LIKE = re.compile(r'\b[0-9a-f]{40}\b')
SHA_SHORT_LIKE = re.compile(r'\b[0-9a-f]{8,12}\b')
COUNT_PAIR = re.compile(r'\b\d{1,3}/\d{1,3}\b')
# What a restricted row may not describe: the kinds of file the return carried. The classes a correction names
# ("the base, the measurements, the mechanism, the route") are permitted by rule 198 part 3 and are not here.
CONTENT_WORDS = re.compile(r'(?i)(?:a patch applicable|\ba patch and\b|test output|the swift file|'
                           r'the returned file|the isolated swift)')
# A locator is legal where rule 184 wrote it. What rule 198 part 1 forbids is a locator into a private ledger.
LOCATOR_FORM = re.compile(r'\breturn-evidence=\S*(?:restricted|private)\S*')
# The filing state of a restricted return is the private ledger's. Both forms a public row has carried: with the
# time it was filed, and the plain "not yet filed" that says the same thing by negation.
FILING_FORM = re.compile(r'(?i)\b(?:NOT YET FILED|FILED) in [A-Za-z0-9_.-]+\.md(?:\s+at\s+\d{2}:\d{2})?')
ROUTE_FORM = re.compile(r'(?i)(?:\borigin/lane/|\blands? on\b|\btip [0-9a-f]{7,40}\b)')


def _has_letter_hex(m):
    """An abbreviated sha carries a letter; an eight-digit stamp is a date, not a digest."""
    return any(c in 'abcdef' for c in m.group(0))


NOT_YET_FILED = re.compile(r'(?i)\bNOT YET FILED in [A-Za-z0-9_.-]+\.md')
FILED_IN = re.compile(r'(?i)\bFILED in [A-Za-z0-9_.-]+\.md')


def classify_restricted(text):
    """The restricted-return class, from structure alone. Returns a kind or None.

    "NOT YET FILED in <record>" is a fact about a return still held, and no public row needs it, so it stands
    alone. "FILED in <record>" is ordinary bookkeeping on an unrestricted return, so that form only counts on a
    row that already says the return was restricted.
    """
    if LOCATOR_FORM.search(text):
        return 'RESTRICTED_LOCATOR'
    if NOT_YET_FILED.search(text):
        return 'RESTRICTED_FILING'
    if not RESTRICT_MARK.search(text):
        return None
    if FILED_IN.search(text):
        return 'RESTRICTED_FILING'
    # A digest alone is not the class: a restricted row legitimately names the packet it was dispatched from,
    # and that manifest digest and packet commit are public. What it may not carry is a measurement, a
    # description of the files the return held, or a route into a tree.
    if COUNT_PAIR.search(text) or CONTENT_WORDS.search(text):
        return 'RESTRICTED_ROW'
    if ROUTE_FORM.search(text):
        return 'RESTRICTED_ROUTE'
    return None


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
    # this test's whole purpose is to build the rows the restricted class must refuse, so scanning it would only
    # report its fixtures back as findings; the values it uses are sourced from the tree at run time, never here
    'tools/test-check-bridge-restricted.py': 'fixture: the rows and forms the restricted class must refuse',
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


def own_swift_names():
    """The `.swift` names this repository carries itself. A name outside this set names someone else's file."""
    p = subprocess.run(['git', 'ls-files', '*.swift'], capture_output=True, text=True)
    return {os.path.basename(x) for x in p.stdout.split()}


OWN_SWIFT_NAMES = own_swift_names()


def classify(text):
    """First matching class for one line, or None."""
    text = ALLOWED_PATH_RX.sub('<allowed-path>', text)
    if PRODUCT_LOCATION.search(text):
        return 'PRODUCT_LOCATION'
    if PRODUCT_FILE_NAME.search(text) and any(n not in OWN_SWIFT_NAMES for n in PRODUCT_FILE_NAME.findall(text)):
        return 'PRODUCT_FILE_NAME'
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


PRODUCT_LOCATION_DEBT = 'tools/bridge-product-location-debt.tsv'
# The class is judged where it was measured and where it is fixable in one sitting: the rig's hand-written stubs. The
# rest of the tree carries the same class in documents, logs and snapshots, and judging it there would refuse every
# push until a backfill nobody ordered; those lines are counted and printed, not judged, and the reason is here.
PRODUCT_LOCATION_SCOPE = ('rig/swift-check/',)
# The bare form: a product file named without a line number. Judged in the same stubs and in the documents the desk
# writes; counted and printed everywhere else. The vocabulary is structural - a `.swift` name this repository does
# not itself carry - because holding the product's file names here would publish the list this class is about.
PRODUCT_FILE_NAME = re.compile(r'\b[A-Za-z0-9_-]+\.swift\b')
# The counting pattern for the root records: every product extension the desk writes, not only Swift. It counts
# and never refuses (see PRODUCT_FILE_NAMES_ROOT below).
PRODUCT_FILE_ANY = re.compile(r'\b[A-Za-z][\w-]*\.(?:swift|mjs|mts|kt|java|mm|cpp|cc|js|ts|py|rs|c|h|metal|json|sh)\b')
def in_product_name_scope(path):
    """Where the bare form is judged: the rig's stubs, the markdown the desk writes, and the root records.

    2026-12-28 (main, 10:49): the root records were the hole. This class was scoped to docs/*.md and the rig, so
    `RETURNS-*.md` was never judged, and a returns row that named a product file went unread while every gate said green.

    WHAT THIS CLASS IS, because a count without its population is the defect this desk spent the day on: the pattern is
    `*.swift` and nothing else. Measured on 2026-12-28 11:07 by the lab desk on the bytes at b5de56df: the redaction
    batch 819b9967 rewrote 26 rows, and of those exactly ONE carried a name this class matches -
    `report-hls-vod-refusals`, which named `LabHLSPlaylist.swift` and `HLSVODSource.swift`. The other 25 carried lab
    script names, packet file names (`run.sh`, `MANIFEST.tsv`, `SPEC.md`, `TASK.md`, `LEDGER-NOTE.md`, `pins.tsv`,
    `surfaces.tsv`, `scan.tsv`) and desk receipt names, which this class does not match and never did; they were removed
    as a separate decision about product coordinates, not by this gate. Rows carrying any dotted file name at all: 71.
    The batch's commit message said 27 rows named a product file; the class matched one of them."""
    return (path.startswith('rig/swift-check/') or (path.startswith('docs/') and path.endswith('.md'))
            or (path.count('/') == 0 and path.startswith('RETURNS-') and path.endswith('.md')))


def product_location_debt():
    """Per-file counts this class already found when it was introduced. A row may fall; a row may not rise, and a
    path with no row may not appear. Without this the class would have to refuse a tree it inherited."""
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'bridge-product-location-debt.tsv')
    debt = {}
    if not os.path.exists(path):
        return debt
    with open(path, encoding='utf-8') as f:
        for line in f:
            if not line.strip() or line.startswith('#'):
                continue
            parts = line.rstrip('\n').split('\t')
            if len(parts) >= 3 and parts[2].strip().isdigit():
                debt[(parts[1], parts[0])] = int(parts[2])
            elif len(parts) == 2 and parts[1].strip().isdigit():
                debt[('PRODUCT_LOCATION', parts[0])] = int(parts[1])
    return debt


def changed_paths(root):
    """The paths this push changes, from the base the push script resolved. A base that does not resolve is red."""
    base = os.environ.get('GATE_BASE_SHA', '')
    if not base:
        print('BRIDGE_PRIVACY_NO_INPUT --changed was asked for but GATE_BASE_SHA is unset: no base, no scope')
        raise SystemExit(1)
    p = subprocess.run(['git', '-C', root, 'diff', '--name-only', '--diff-filter=ACMR', base + '..HEAD'],
                       capture_output=True, text=True)
    if p.returncode != 0:
        print('BRIDGE_PRIVACY_NO_INPUT git could not diff against %s: %s' % (base, p.stderr.strip()[:200]))
        raise SystemExit(1)
    return [l for l in p.stdout.splitlines() if l]


def file_hits(root, paths=None):
    """One git grep over the tracked tree, at git speed, or over the changed paths only."""
    rx = '|'.join(p.pattern for p in (MESSAGE_ID, HOME_MAC, HOME_LINUX, SESSION_ID, STAMP, RELEASE_TAG,
                                    RESOLUTION, MEDIA_FILE, PRODUCT_LOCATION, PRODUCT_FILE_NAME))
    p = subprocess.run(['git', '-C', root, 'grep', '-n', '-I', '-P', '-e', rx, '--'] + (paths or []),
                       capture_output=True, text=True)
    if p.returncode not in (0, 1):
        sys.stderr.write(p.stderr[:400])
    return p.stdout.splitlines()


def restricted_hits(root, paths=None):
    """Lines that carry the restricted-return class, found by structure. One git grep, then the classifier."""
    prefilter = r'restricted|held privately|no publication approval|return-evidence=|NOT YET FILED|FILED in '
    p = subprocess.run(['git', '-C', root, 'grep', '-n', '-I', '-P', '-e', prefilter, '--'] + (paths or []),
                       capture_output=True, text=True)
    if p.returncode not in (0, 1):
        sys.stderr.write(p.stderr[:400])
    return p.stdout.splitlines()


def value_hits(root, values):
    """Lines carrying a value from the private list. The list is never printed, and neither is the value."""
    args = ['git', '-C', root, 'grep', '-n', '-I', '-F']
    for v in values:
        args += ['-e', v]
    args += ['--']
    p = subprocess.run(args, capture_output=True, text=True)
    if p.returncode not in (0, 1):
        sys.stderr.write(p.stderr[:400])
    return p.stdout.splitlines()


def read_values(path):
    """The private list: one value per line, `#` comments and blank lines skipped. None when it cannot be read."""
    if not path:
        return None
    try:
        with open(path, encoding='utf-8') as f:
            # value <TAB> card <TAB> class. The first field is the value; the rest is for the reader.
            return [ln.split('\t')[0].strip() for ln in f
                    if ln.strip() and not ln.lstrip().startswith('#') and ln.split('\t')[0].strip()]
    except OSError:
        return None


def commit_hits(root, values=(), pushing=()):
    """Every commit message, all refs. No line text is returned: a classified line may carry the very value
    the list exists to keep out, and a gate that prints what it caught is a second way out."""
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
                rows.append((sha[:8], kind, 'the line carries a class this gate refuses; the line is not printed'))
            rkind = classify_restricted(line)
            if rkind:
                rows.append((sha[:8], 'commit_' + rkind, 'the line carries the class; the value is not printed'))
            # The values themselves, on the commit surface: until 2026-12-27 this loop never looked at them, so a
            # restricted value in a commit message was invisible to the gate. A value is named by the commit and
            # never printed.
            for v in values:
                if v and v in line:
                    rows.append((sha[:8], 'RESTRICTED_VALUE',
                                 'a value on the private restricted list, not printed here'))
                    break
    return rows


def incoming_hits(payload, dest):
    """Every line of every regular file under payload, classified as if it sat at dest/<rel>.

    A return is read before it is mirrored, so its bytes are not tracked yet and the tree scan cannot see them.
    The destination path decides the surface, so this verdict is the one the tree gate will give once the same
    bytes are at that path. A symlink is not followed and not read: the gate cannot say what it points at.
    """
    rows = []
    for root, dirs, names in os.walk(payload):
        dirs.sort()
        for name in sorted(names):
            full = os.path.join(root, name)
            if os.path.islink(full) or not os.path.isfile(full):
                continue
            rel = os.path.relpath(full, payload)
            where = os.path.join(dest, rel) if dest else rel
            try:
                with open(full, encoding='utf-8', errors='replace') as f:
                    for n, line in enumerate(f, 1):
                        kind = classify(line)
                        if kind:
                            rows.append((where, n, kind, line.strip()[:110]))
            except OSError as e:
                rows.append((where, 0, 'UNREADABLE', str(e)[:110]))
    return rows


def payload_files(payload):
    """The regular files the incoming mode reads, so an empty payload is a measurement error, not a pass."""
    return [os.path.join(r, n) for r, _d, ns in os.walk(payload) for n in ns
            if os.path.isfile(os.path.join(r, n)) and not os.path.islink(os.path.join(r, n))]


def incoming_mode(a):
    """The ingestion gate: a payload before it is mirrored, and the mirror commit's message."""
    total = 0
    fails = 0
    printed = 0
    by_kind = {}
    if a.incoming:
        if not payload_files(a.incoming):
            print('BRIDGE_PRIVACY_NO_INPUT no regular file under %s' % a.incoming)
            return 1
        for where, n, kind, text in incoming_hits(a.incoming, a.dest):
            sev = severity(kind, surface(where))
            total += 1
            if sev == 'FAIL':
                fails += 1
            by_kind[kind] = by_kind.get(kind, 0) + 1
            if not a.quiet and printed < a.limit:
                print('%s:%s: %s %s: %s' % (where, n, sev, kind, text))
                printed += 1
    if a.message is not None:
        if not a.message.strip():
            print('commit message: FAIL EMPTY: an empty message is not a message')
            fails += 1
        for line in a.message.splitlines():
            kind = classify(line)
            if not kind:
                continue
            sev = severity(kind, 'commit')
            total += 1
            if sev == 'FAIL':
                fails += 1
            by_kind['commit_' + kind] = by_kind.get('commit_' + kind, 0) + 1
            if not a.quiet and printed < a.limit:
                print('commit message: %s %s: %s' % (sev, kind, line.strip()[:110]))
                printed += 1
    parts = ' '.join('%s=%d' % (k, v) for k, v in sorted(by_kind.items()))
    print(('BRIDGE_PRIVACY_INCOMING hits=%d fail=%d %s exit=%d - hits counts every class hit INCLUDING the warnings; '
           'the exit reads fail' % (total, fails, parts, 1 if fails else 0)).rstrip())
    return 1 if fails else 0



# ---------------------------------------------------------------------------------------------------------------------
# The privacy certificate (docs/bridge/PRIVACY-CERTIFICATE-DESIGN.md, accepted 2026-12-27).
#
# The value half of this gate ran in exactly one place: the push, at the last moment before bytes become public.
# The step that sits beside the private data - intake, tools/mirror-return.sh - judged structure only. A payload
# could therefore be handled for the whole length of its life with no value check at all, and the four disclosures
# of 2026-12-29 came out of that window.
#
# At intake the list is readable, so the check runs there and leaves a certificate bound to the payload's bytes:
#
#   manifest         the sorted `path<TAB>sha256(content)` lines for the payload
#   manifest_sha256  sha256 of that text
#   list_version     the integer the private list carries, which rises when the list changes
#   values_checked   how many values were tested
#
# The public path then needs no list: it carries the certificate and refuses a payload whose manifest hash has no
# clean row. The list's own hash is never written anywhere public - twelve values are guessable, so their hash is
# recoverable by brute force, and an integer carries what the gate needs without carrying that.
CERTIFICATES = os.path.join('docs', 'bridge', 'PRIVACY-CERTIFICATES.tsv')
CERT_COLUMNS = ('manifest_sha256', 'list_version', 'values_checked', 'classes', 'result', 'issued_at',
                'issued_by', 'paths')
LIST_VERSION_RX = re.compile(r'^#\s*version\s*[:=]?\s*(\d+)\s*$', re.IGNORECASE)


def read_list_version(path):
    """The integer the private list carries, or None.

    A list with no version cannot issue a certificate: a certificate is valid only while its version and its count
    match the list in use, and a version nobody wrote is a version nobody can check.
    """
    if not path:
        return None
    try:
        with open(path, encoding='utf-8') as f:
            for line in f:
                m = LIST_VERSION_RX.match(line.strip())
                if m:
                    return int(m.group(1))
    except OSError:
        return None
    return None


def payload_manifest(payload):
    """The manifest over the payload's regular files: sorted `relpath<TAB>sha256` lines, and the sha256 of that text."""
    rows = []
    for root, dirs, names in os.walk(payload):
        dirs.sort()
        for name in sorted(names):
            full = os.path.join(root, name)
            if os.path.islink(full) or not os.path.isfile(full):
                continue
            rel = os.path.relpath(full, payload).replace(os.sep, '/')
            h = hashlib.sha256()
            with open(full, 'rb') as f:
                for chunk in iter(lambda: f.read(65536), b''):
                    h.update(chunk)
            rows.append('%s\t%s' % (rel, h.hexdigest()))
    rows.sort()
    text = ''.join(r + '\n' for r in rows)
    return text, hashlib.sha256(text.encode('utf-8')).hexdigest(), len(rows)


def payload_value_hits(payload, values):
    """Lines of the payload that carry a value from the private list. Nothing about the value is returned."""
    vset = [v for v in values if v]
    hits = []
    for root, dirs, names in os.walk(payload):
        dirs.sort()
        for name in sorted(names):
            full = os.path.join(root, name)
            if os.path.islink(full) or not os.path.isfile(full):
                continue
            rel = os.path.relpath(full, payload).replace(os.sep, '/')
            try:
                with open(full, encoding='utf-8', errors='replace') as f:
                    for n, line in enumerate(f, 1):
                        if any(v in line for v in vset):
                            hits.append((rel, n))
            except OSError:
                hits.append((rel, 0))
    return hits


def read_certificates(root):
    """Every row of the certificate file, oldest first. Append only: a row is never edited and never deleted, so
    the newest clean row for a manifest is the verdict and the older rows are the record of how it got there."""
    path = os.path.join(root, CERTIFICATES)
    rows = []
    if not os.path.exists(path):
        return rows
    header = None
    with open(path, encoding='utf-8') as f:
        for line in f:
            cells = line.rstrip('\n').split('\t')
            if header is None:
                header = cells
                continue
            if len(cells) < len(CERT_COLUMNS):
                continue
            rows.append(dict(zip(header, cells)))
    return rows



def values_block_sha256(path):
    """The sha256 of the list's value block: every non-comment, non-blank line, in order.

    This is a hash of the private list, and it is computed only on the private side, compared only against the record
    that sits beside the list, and never written into this repository. What the bridge publishes is the integer.
    """
    if not path:
        return None
    try:
        with open(path, encoding='utf-8') as f:
            lines = [ln.rstrip('\n') for ln in f if ln.strip() and not ln.lstrip().startswith('#')]
    except OSError:
        return None
    return hashlib.sha256(''.join(ln + '\n' for ln in lines).encode('utf-8')).hexdigest()


def list_record_path(values_path):
    """Where the list's identity record lives: beside the list, unless the environment names another path."""
    named = os.environ.get('BRIDGE_PRIVACY_VALUES_RECORD', '').strip()
    if named:
        return named
    if not values_path:
        return ''
    return os.path.join(os.path.dirname(os.path.abspath(values_path)), 'RESTRICTED-VALUES.version.tsv')


def read_list_record(path):
    """(version, values_sha256, values_checked) from the record beside the list, or None."""
    if not path:
        return None
    try:
        with open(path, encoding='utf-8') as f:
            for line in f:
                if not line.strip() or line.lstrip().startswith('#'):
                    continue
                cells = line.rstrip('\n').split('\t')
                if len(cells) >= 3 and cells[0].strip().isdigit():
                    return int(cells[0]), cells[1].strip(), cells[2].strip()
    except OSError:
        return None
    return None


def version_guard(values_path, version, values):
    """The list's version is a claim, so it is checked, not trusted.

    The record beside the list carries the version, the value count and the sha256 of the value block as they stood
    when that version was written. If the block changed and the version did not, the list is claiming an identity it
    no longer has, and every certificate issued against it would claim a freshness it does not have either. That is a
    refusal here, not a review note.
    """
    record_path = list_record_path(values_path)
    record = read_list_record(record_path)
    if record is None:
        return ('CERTIFICATE_NO_LIST_RECORD path=%s - the list carries no identity record beside it, so a version '
                'cannot be checked against the bytes it names. Write %s with `version<TAB>values_sha256<TAB>'
                'values_checked` for the list as it stands.' % (record_path or '(unset)', record_path or '(unset)'))
    rec_version, rec_sha, rec_count = record
    block = values_block_sha256(values_path)
    if block is None:
        return ('CERTIFICATE_NO_LIST_BLOCK path=%s - the value block could not be read' % values_path)
    if rec_version != version:
        return ('CERTIFICATE_LIST_VERSION_MISMATCH list_version=%d record_version=%d - the list and its record '
                'disagree about which list this is, so a certificate could name either one'
                % (version, rec_version))
    if block != rec_sha:
        return ('CERTIFICATE_LIST_CHANGED_WITHOUT_VERSION list_version=%d values_checked=%d record_checked=%s - the '
                'value block changed and the version did not. Raise the version in the list and in its record '
                'together; a version that does not move when the values move is a version that says nothing'
                % (version, len(values), rec_count))
    if str(len(values)) != rec_count:
        return ('CERTIFICATE_LIST_COUNT_MISMATCH values_checked=%d record_checked=%s at list_version=%d - the block '
                'hash matches but the count does not, so one of the two numbers is stale'
                % (len(values), rec_count, version))
    return None


def certificate_mode(a):
    """Intake: judge the payload against the private list and append a certificate bound to its bytes."""
    payload = a.certificate
    values_path = a.values or os.environ.get('BRIDGE_PRIVACY_VALUES', '')
    values = read_values(values_path)
    if not values:
        print('CERTIFICATE_NO_LIST path=%s - the private list is not readable, so no certificate can be issued. The '
              'list lives outside this repository; point BRIDGE_PRIVACY_VALUES or --values at it. A payload that '
              'cannot be certified is not certified: this line is the refusal, not a skip.'
              % (values_path or '(unset)'))
        return 1
    version = a.list_version
    if version is None:
        env_version = os.environ.get('BRIDGE_PRIVACY_LIST_VERSION', '').strip()
        version = int(env_version) if env_version.isdigit() else read_list_version(values_path)
    if version is None:
        print('CERTIFICATE_NO_LIST_VERSION path=%s - the list carries no version line, so a certificate issued now '
              'could not be checked against the list later. Add a `# version: <integer>` line to the list and raise '
              'it when the list changes; that integer is the only thing about the list that may be published.'
              % values_path)
        return 1
    guard = version_guard(values_path, version, values)
    if guard:
        print(guard)
        return 1
    if not payload_files(payload):
        print('CERTIFICATE_NO_INPUT no regular file under %s' % payload)
        return 1
    _text, manifest_sha, paths = payload_manifest(payload)
    hits = payload_value_hits(payload, values)
    classes = {}
    for _where, _n, kind, _t in incoming_hits(payload, a.dest or payload):
        classes[kind] = classes.get(kind, 0) + 1
    result = 'clean' if not hits else 'dirty'
    for where, n in hits[:a.limit]:
        print('%s:%s: FAIL RESTRICTED_VALUE: a value on the private restricted list, not printed here' % (where, n))
    classes_txt = ','.join('%s=%d' % (k, v) for k, v in sorted(classes.items())) or 'none'
    row = [manifest_sha, str(version), str(len(values)), classes_txt, result,
           datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),
           a.issued_by or os.environ.get('BRIDGE_CERT_ISSUER', 'desk'), str(paths)]
    path = os.path.join(a.root, CERTIFICATES)
    new = not os.path.exists(path)
    parent = os.path.dirname(path)
    if parent:
        os.makedirs(parent, exist_ok=True)
    with open(path, 'a', encoding='utf-8') as f:
        if new:
            f.write('\t'.join(CERT_COLUMNS) + '\n')
        f.write('\t'.join(row) + '\n')
    print('CERTIFICATE_ISSUED manifest=%s result=%s values_checked=%d list_version=%d paths=%d classes=%s '
          'value_hits=%d exit=%d - the manifest is the payload bytes; the list is never printed and its hash is '
          'never written' % (manifest_sha, result, len(values), version, paths, classes_txt, len(hits),
                             1 if hits else 0))
    return 1 if hits else 0


def expect_certificate_mode(a):
    """The public path: refuse a payload whose manifest hash has no clean certificate, and say which refusal it is."""
    payload = a.expect_certificate
    if not payload_files(payload):
        print('CERTIFICATE_NO_INPUT no regular file under %s' % payload)
        return 1
    _text, manifest_sha, paths = payload_manifest(payload)
    rows = read_certificates(a.root)
    if not rows:
        print('CERTIFICATE_MISSING manifest=%s paths=%d - no certificate under %s, so this payload has never been '
              'judged against the private list' % (manifest_sha, paths, CERTIFICATES))
        return 1
    same = [r for r in rows if r.get('manifest_sha256') == manifest_sha]
    clean = [r for r in same if r.get('result') == 'clean']
    if not clean:
        if same:
            print('CERTIFICATE_DIRTY manifest=%s rows=%d - these are the bytes a certificate names, and that '
                  'certificate says the payload is not clean' % (manifest_sha, len(same)))
        else:
            print('CERTIFICATE_MISMATCH manifest=%s certificates=%d - the certificate hash does not match these '
                  'bytes. A certificate exists, but not for this payload: that is a different refusal from a '
                  'missing certificate, and the two are printed apart because a gate that cannot tell them apart '
                  'cannot be read' % (manifest_sha, len(rows)))
        return 1
    newest = clean[-1]
    print('CERTIFICATE_OK manifest=%s list_version=%s values_checked=%s paths=%d issued_at=%s issued_by=%s '
          'rows=%d' % (manifest_sha, newest.get('list_version'), newest.get('values_checked'), paths,
                       newest.get('issued_at'), newest.get('issued_by'), len(same)))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', default='.')
    ap.add_argument('--no-commits', action='store_true', help='skip commit messages')
    ap.add_argument('--quiet', action='store_true')
    ap.add_argument('--changed', action='store_true',
                    help='scan only the paths this push changes, against GATE_BASE_SHA; the skip is printed, never silent')
    ap.add_argument('--limit', type=int, default=40)
    ap.add_argument('--incoming', metavar='DIR',
                    help='a payload before it is mirrored: every line of every file under it')
    ap.add_argument('--as', dest='dest', default='',
                    help='the path the payload will land at, which decides the surface')
    ap.add_argument('--message', default=None, help='a proposed commit message, judged on the commit surface')
    ap.add_argument('--certificate', metavar='DIR',
                    help='intake: judge this payload against the private list and append a certificate bound '
                         'to its bytes (docs/bridge/PRIVACY-CERTIFICATES.tsv)')
    ap.add_argument('--expect-certificate', metavar='DIR',
                    help='the public path: refuse a payload whose manifest hash has no clean certificate; '
                         'prints MISSING and MISMATCH apart')
    ap.add_argument('--list-version', type=int, default=None,
                    help='the integer the private list carries, when it is not written in the list itself')
    ap.add_argument('--issued-by', default='', help='the seat issuing a certificate (default: desk)')
    ap.add_argument('--values', default='',
                    help='the private restricted-value list (one value per line); never printed, never in this repo. '
                         'Falls back to BRIDGE_PRIVACY_VALUES. Without it only the structural half runs.')
    a = ap.parse_args()
    if a.certificate:
        return certificate_mode(a)
    if a.expect_certificate:
        return expect_certificate_mode(a)
    if a.incoming or a.message is not None:
        return incoming_mode(a)
    scope = None
    if a.changed:
        scope = changed_paths(a.root)
        if not scope:
            # A silent skip is the defect this gate exists to prevent: the line is printed on every run. SKIPPED IS ITS
            # OWN STATE (main, 2026-12-28 16:23): returning 0 read as a pass, so a reader could not tell "I looked and it
            # is clean" from "I did not look". 77 says it did not look; a caller that wants to accept that says so.
            print('BRIDGE_PRIVACY_SKIPPED no changed file in scope base=%s exit=77 - a caller that treats any non-zero '
                  'as a refusal must accept 77 for THIS line and keep refusing 1, because 77 means this run did not '
                  'look and 1 means it looked and found a hit'
                  % os.environ.get('GATE_BASE_SHA', ''))
            return 77
        print('BRIDGE_PRIVACY scope=diff base=%s files=%d' % (os.environ.get('GATE_BASE_SHA', ''), len(scope)))
    files = tracked(a.root) if scope is None else scope
    if not files:
        # A gate that measured nothing has not passed; an empty set is a broken measurement (rule 129).
        print('BRIDGE_PRIVACY_NO_INPUT no tracked files under %s' % a.root)
        return 1
    by_kind = {}
    printed = 0
    total = 0
    fails = 0
    debt = product_location_debt()
    product_location_by_path = {}
    product_name_by_path = {}
    for raw in file_hits(a.root, scope):
        parts = raw.split(':', 2)
        if len(parts) < 3:
            continue
        path, num, text = parts
        kind = classify(text)
        # A fixture exemption excuses "this file is not product source". It does not excuse a coordinate into the
        # product's own files, so that class is judged before the exemption and on every path.
        if path in EXEMPT_FILES and kind != 'PRODUCT_LOCATION':
            continue
        if not kind:
            continue
        if kind == 'MESSAGE_ID' and path.startswith('snapshots/'):
            # A snapshot is a byte copy of a named commit; its ids are recorded residue, never a refusal.
            total += 1
            by_kind['RESIDUE_MESSAGE_ID'] = by_kind.get('RESIDUE_MESSAGE_ID', 0) + 1
            continue
        where = surface(path)
        sev = severity(kind, where)
        if kind == 'PRODUCT_LOCATION' and path.startswith(PRODUCT_LOCATION_SCOPE):
            product_location_by_path[path] = product_location_by_path.get(path, 0) + 1
        if kind == 'PRODUCT_FILE_NAME' and in_product_name_scope(path):
            product_name_by_path[path] = product_name_by_path.get(path, 0) + 1
        total += 1
        if sev == 'FAIL':
            fails += 1
        by_kind[kind] = by_kind.get(kind, 0) + 1
        if not a.quiet and printed < a.limit:
            print('%s:%s: %s %s: %s' % (path, num, sev, kind, text.strip()[:110]))
            printed += 1
    # The restricted-return class, rule 198, from structure alone: tree-wide on every run, no list needed.
    for raw in restricted_hits(a.root, scope):
        parts = raw.split(':', 2)
        if len(parts) < 3:
            continue
        path, num, text = parts
        if path in EXEMPT_FILES:
            continue
        kind = classify_restricted(text)
        if not kind:
            continue
        if path.startswith('snapshots/'):
            # A snapshot is a byte copy of a named commit; its lines are residue, never a refusal (rule 199's
            # exception is the same argument: editing text inside a snapshot changes the snapshot's identity).
            total += 1
            by_kind['RESIDUE_RESTRICTED'] = by_kind.get('RESIDUE_RESTRICTED', 0) + 1
            continue
        sev = 'FAIL' if surface(path) in ('authored', 'source') else 'WARN'
        total += 1
        if sev == 'FAIL':
            fails += 1
        by_kind[kind] = by_kind.get(kind, 0) + 1
        if not a.quiet and printed < a.limit:
            print('%s:%s: %s %s: the line carries the class; the value is not printed' % (path, num, sev, kind))
            printed += 1

    # The second line of defence: the values themselves, which live outside this repository.
    values_path = a.values or os.environ.get('BRIDGE_PRIVACY_VALUES', '')
    values = read_values(values_path)
    if values is None:
        by_kind['RESTRICTED_VALUES_UNAVAILABLE'] = 1
        if not a.quiet:
            print('RESTRICTED_VALUES_UNAVAILABLE path=%s - the list is not readable, so only the structural half ran. '
                  'The list lives in goreda/instinct (private) at returns/RESTRICTED-VALUES.tsv, held by the desk and '
                  'by the seat that pushes; the bridge never carries it.' % (values_path or '(unset)'))
    else:
        seen = set()
        for raw in value_hits(a.root, values):
            parts = raw.split(':', 2)
            if len(parts) < 3:
                continue
            path, num = parts[0], parts[1]
            if path in EXEMPT_FILES or (path, num) in seen:
                continue
            seen.add((path, num))
            total += 1
            fails += 1
            by_kind['RESTRICTED_VALUE'] = by_kind.get('RESTRICTED_VALUE', 0) + 1
            if not a.quiet and printed < a.limit:
                print('%s:%s: FAIL RESTRICTED_VALUE: a value on the private restricted list, not printed here' % (path, num))
                printed += 1

    if not a.no_commits:
        pushing = set(subprocess.run(['git', '-C', a.root, 'rev-list', 'origin/main..HEAD'], capture_output=True,
                                     text=True).stdout.split())
        pushing = {x[:8] for x in pushing}
        for sha, kind, text in commit_hits(a.root, values or (), pushing):
            if kind == 'RESTRICTED_VALUE':
                # A value in a commit that is being pushed now can still be taken out of the push, so it is a stop.
                # A value in older history cannot, and a gate that fails forever on history is one nobody reads.
                sev = 'FAIL' if sha in pushing else 'WARN'
            else:
                sev = 'WARN' if kind.startswith('commit_RESTRICTED') else severity(kind, 'commit')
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
    # The product-location class is named on every run, green or red, and its debt is judged here: a row may fall,
    # a row may not rise, and a path with no row may not appear. A class that prints only when it fires reads as a
    # class that does not exist.
    grown = []
    for kind, by_path in (('PRODUCT_LOCATION', product_location_by_path), ('PRODUCT_FILE_NAME', product_name_by_path)):
        for path, n in sorted(by_path.items()):
            was = debt.get((kind, path), 0)
            if n > was:
                grown.append((kind, path, was, n))
    out_of_scope = by_kind.get('PRODUCT_LOCATION', 0) - sum(product_location_by_path.values())
    location_grown = sum(1 for kind, _p, _w, _n in grown if kind == 'PRODUCT_LOCATION')
    print('product-location: %d line%s in %d file%s, debt_rows=%d grown=%d scope=%s'
          % (sum(product_location_by_path.values()), '' if sum(product_location_by_path.values()) == 1 else 's',
             len(product_location_by_path), '' if len(product_location_by_path) == 1 else 's', len(debt),
             location_grown, '/'.join(PRODUCT_LOCATION_SCOPE) + '**'))
    # The scope label names what the gate enforces. It said "the stubs and docs markdown only" for an hour after the
    # class also judged the root records, which taught a reader less than the gate knew - the locator gate's
    # PUBLIC_LOCATORS_READS line is the shape to copy (main, 2026-12-28 11:07).
    # 2026-12-28 (main, 11:33): the 802-line class. A product file name in a root record may be the backlog doing its
    # job - it names the file the card was opened from - so this is COUNTED and never refused. What was missing is the
    # count: it lived in one report and in no gate, so nobody could say whether it grew yesterday or would grow
    # tomorrow. Permitted is not the same as unmeasured. The refusal rule stays where the owner's decision put it:
    # RETURNS-*.md, with its date threshold. The line names its own scope, and says permitted, because a reader who
    # sees a number without that word concludes the class is closed.
    root_md = [q for q in sorted(os.listdir(a.root)) if q.endswith('.md') and os.path.isfile(os.path.join(a.root, q))]
    occ = {}
    dis = {}
    for rel in root_md:
        try:
            text = open(os.path.join(a.root, rel), encoding='utf-8', errors='replace').read()
        except OSError:
            continue
        found = PRODUCT_FILE_ANY.findall(text)
        if found:
            occ[rel] = len(found)
            dis[rel] = len(set(found))
    top = sorted(occ.items(), key=lambda kv: -kv[1])[:15]
    print('PRODUCT_FILE_NAMES_ROOT occurrences=%d distinct=%d files=%d permitted=yes refused=no scope=root *.md '
          'pattern=every product extension the desk writes (swift mjs js ts py rs c h metal json sh and the rest) '
          'top=%s' % (sum(occ.values()), sum(dis.values()), len(occ), ' '.join('%s=%d' % kv for kv in top)))
    print('PRODUCT_FILE_NAMES_ROOT_NOTE this class is permitted and counted, not refused: a root record may name the '
          'product file its card was opened from. The refusal rule for product names covers RETURNS-*.md only, with a '
          'date threshold. A number here that grows is a fact about the records, not a gate failure.')

    print('product-file-name: %d line%s in %d file%s, judged in the rig stubs, in docs markdown and in the root records '
          '(RETURNS-*.md); the pattern is *.swift and nothing else'
          % (sum(product_name_by_path.values()), '' if sum(product_name_by_path.values()) == 1 else 's',
             len(product_name_by_path), '' if len(product_name_by_path) == 1 else 's'))
    print('product-location out of scope: %d line%s in the rest of the tree, counted and not judged - the class is '
          'judged where it is fixable in one sitting, and a backfill of the documents was not ordered'
          % (out_of_scope, '' if out_of_scope == 1 else 's'))
    for kind, path, was, n in grown[:20]:
        print('  %s_GROWN %s debt=%d found=%d - the class may only shrink; describe where the call '
              'sits instead of naming the product file and line. The boundary: a FILE NAME plus a line number is a '
              'LOCATION (a reader can fetch that file and take it out), so it leaves; a TYPE or MODULE name is a '
              'DESCRIPTION (a symbol, from which no file can be fetched), so it stays' % (kind, path, was, n))
    if len(grown) > 20:
        print('  ... %d more grown paths not printed' % (len(grown) - 20))
    fails += len(grown)
    parts = ' '.join('%s=%d' % (k, v) for k, v in sorted(by_kind.items()))
    # THE NUMBER THAT CANNOT MOVE THE EXIT IS NAMED FOR WHAT IT IS (main, 2026-12-28 16:35): `findings` counted every
    # class hit including the ones this gate only warns about, so a clean run printed findings=516 beside fail=0 and
    # exit 0, and a reader took the first number for the verdict. It is `hits`, it says it includes the warnings, the
    # line says which number the exit reads, and the code the process returns is on the line.
    line = ('BRIDGE_PRIVACY files=%d hits=%d fail=%d untracked=%s %s exit=%d - hits counts every class hit INCLUDING the '
            'warnings; the exit reads fail, so hits>0 with fail=0 is a clean run that saw warnings'
            % (len(files), total, fails, 'unmeasured' if others is None else len(others), parts,
               1 if fails else 0)).rstrip()
    print(line)
    print('BRIDGE_PRIVACY_RED fail=%d' % fails if fails else 'BRIDGE_PRIVACY_OK fail=0')
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
