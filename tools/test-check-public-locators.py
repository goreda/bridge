#!/usr/bin/env python3
"""The locator gate's own proof.

Sixteen arms. The first two are the legitimate work the rule must not refuse (rule 52): a token that resolves in this
repository is a place the reader can reach, and a packet path the tree carries is the same. The rest are the refusals:
a new surface, a surface that grew, a packet path the tree does not carry, an absent ceiling, and - the one that makes
the ceiling a ceiling and not a baseline - a surface that paid debt must be able to land while its slack is named.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, 'check-public-locators.py')
fails = 0


def build(files, ceiling=None, commit=None):
    """A fixture repository: the files given, an optional ceiling, and git's index so the gate can list them."""
    d = tempfile.mkdtemp()
    for rel, text in files.items():
        p = os.path.join(d, rel)
        os.makedirs(os.path.dirname(p) or d, exist_ok=True)
        open(p, 'w').write(text)
    if ceiling is not None:
        p = os.path.join(d, 'docs/bridge/PUBLIC-LOCATOR-CEILING.tsv')
        os.makedirs(os.path.dirname(p), exist_ok=True)
        body = ['# fixture ceiling', 'surface\toccurrences\tdistinct']
        body += ['%s\t%d\t%d' % row for row in ceiling]
        open(p, 'w').write('\n'.join(body) + '\n')
    subprocess.run(['git', 'init', '-q', d], capture_output=True)
    subprocess.run(['git', '-C', d, 'add', '-A'], capture_output=True)
    return d


# The gate reads its identity list from BRIDGE_GATE_INPUT. A prepush run exports it, so the fixture arms must run
# WITHOUT it - otherwise every fixture token is 'never carried' and the arms measure the ambient environment instead of
# the rule. Only the identity arm sets it, deliberately.
ENV = {k: v for k, v in os.environ.items() if k != 'BRIDGE_GATE_INPUT'}


def run(d, env=None):
    p = subprocess.run([sys.executable, CHECK, d], capture_output=True, text=True, env=env or ENV)
    return p.returncode, p.stdout


def arm(name, d, want_rc, want_in_out):
    global fails
    rc, out = run(d)
    ok = (rc == want_rc if want_rc is not None else rc != 0) and all(w in out for w in want_in_out)
    print(('OK ' if ok else 'FAIL ') + name + ('' if ok else ': rc=%d want_rc=%s out=%s' % (rc, want_rc, out.strip()[:400])))
    if not ok:
        fails += 1
    shutil.rmtree(d, ignore_errors=True)
    return out


# 1. a token that resolves here is a place the reader CAN reach: the rule must not refuse it.
d = build({'docs/a.md': 'placeholder\n', 'docs/b.md': 'the token source\n'}, ceiling=[])
blob = subprocess.run(['git', '-C', d, 'ls-files', '-s', 'docs/b.md'], capture_output=True, text=True).stdout.split()[1]
open(os.path.join(d, 'docs/a.md'), 'w').write('see %s for the file\n' % blob)
subprocess.run(['git', '-C', d, 'add', '-A'], capture_output=True)
arm('a token that resolves in this repository passes', d, 0, ['legacy_residue=0', 'PUBLIC_LOCATORS_OK'])

# 2. a packet path the tree carries is a place the reader can reach.
d = build({'docs/a.md': 'see packets/dia-1/card/TASK.md\n', 'packets/dia-1/card/TASK.md': 'x\n'}, ceiling=[])
arm('a packet path the tree carries passes', d, 0, ['legacy_residue=0'])

# 3. a surface that is not in the ceiling is new work nobody reviewed.
d = build({'docs/new.md': 'pin deadbeef1 here\n'}, ceiling=[])
arm('a surface absent from the ceiling is refused', d, 1, ['LOCATOR_HEX', 'surfaces_new=1', 'PUBLIC_LOCATORS_RED'])

# 4. a surface above its row grew.
d = build({'docs/a.md': 'pins deadbeef1 and cafe1234\n'}, ceiling=[('docs/a.md', 1, 1)])
arm('a surface above its ceiling is refused', d, 1, ['surfaces_grew=1', 'PUBLIC_LOCATORS_RED'])

# 5. a surface below its row paid debt: it lands, and the slack is named.
d = build({'docs/a.md': 'pin deadbeef1\n'}, ceiling=[('docs/a.md', 2, 2)])
arm('a surface below its ceiling lands and names its slack', d, 0, ['CEILING_SLACK', 'PUBLIC_LOCATORS_OK'])

# 6. a packet path this tree does not carry points at something the reader cannot open.
d = build({'docs/a.md': 'see packets/dia-9/nowhere/files/x.swift\n'}, ceiling=[])
arm('a packet path the tree does not carry is refused', d, 1, ['LOCATOR_PACKET', 'PUBLIC_LOCATORS_RED'])

# 7a. a 64-hex digest of a file this tree carries is a public artefact digest and passes.
import hashlib
body = 'the artefact the digest names\n'
dg = hashlib.sha256(body.encode()).hexdigest()
d = build({'docs/a.md': 'digest %s\n' % dg, 'packets/p/card/MANIFEST.tsv': body}, ceiling=[])
arm('a 64-hex digest of a file this tree carries passes', d, 0, ['legacy_residue=0'])

# 7b. a 64-hex digest of something the reader cannot reach is a locator, and this is the arm that would have caught
# the returns row that published a patch checksum while every gate said green.
d = build({'docs/a.md': 'digest ' + 'a' * 64 + '\n'}, ceiling=[])
# 2026-12-30 (main, 10:24): a sha256 is a fingerprint and leads nowhere, so it is a bucket of its own and not a
# refusal. This arm used to demand a refusal; the rule changed and the arm states the rule that stands.
arm('a 64-hex digest of nothing in this tree is a digest, not a refusal', d, 0, ['locators_digest=1'])

# 8. the ceiling absent is not a green over nothing.
d = build({'docs/a.md': 'pin deadbeef1\n'}, ceiling=None)
arm('an absent ceiling is refused', d, 1, ['NO_CEILING', 'PUBLIC_LOCATORS_RED'])

# 9. the dispatch pin columns are bridge commits by design and are skipped by name.
d = build({'docs/DISPATCH.tsv': 'card\tpacket_commit\nc1\tdeadbeef1\n'}, ceiling=[])
arm('a dispatch pin column is skipped by name', d, 0, ['legacy_residue=0'])

# 10. the identity tier: a surface at exactly its ceiling that swapped one token for another is refused, because the
# count cannot tell a swap from the truth and the identity list can.
d = build({'docs/a.md': 'pin deadbeef1\n'}, ceiling=[('docs/a.md', 1, 1)])
ident = os.path.join(tempfile.mkdtemp(), 'public-locator-tokens.tsv')
open(ident, 'w').write('docs/a.md\tcafe1234\n')
p = subprocess.run([sys.executable, CHECK, d], capture_output=True, text=True,
                   env=dict(ENV, BRIDGE_GATE_INPUT=os.path.dirname(ident)))
ok = p.returncode != 0 and 'IDENTITY_CHECKED' in p.stdout and 'never carried' in p.stdout
print('OK a swapped token is refused by the identity tier' if ok
      else 'FAIL the identity tier let a swapped token through: rc=%d %s' % (p.returncode, p.stdout.strip()[:300]))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)

# 11. the declaration marker: a row may declare an unresolved hex with its date and its reason, and the declared ones
# sit outside the ceiling - the rule main set at 11:14 so the undeclared count can only fall.
d = build({'docs/a.md': 'pin deadbeef1 unresolved-hex(2026-12-28: a product commit from a tree this repository cannot '
                        'open)\n'}, ceiling=[])
arm('a declared unresolved hex passes and is counted', d, 0, ['declared_hex=1', 'legacy_residue=0', 'PUBLIC_LOCATORS_OK'])

d = build({'docs/a.md': 'pin deadbeef1 unresolved-hex(no date)\n'}, ceiling=[])
arm('a declaration without a date does not count', d, 1, ['declared_hex=0', 'LOCATOR_HEX', 'PUBLIC_LOCATORS_RED'])

# 12. the short-hex class is "resolves in a product tree", not "is 64 characters long": a token that resolves in a
# product tree is labelled apart from one that resolves nowhere, and the three counts are printed separately.
prod = tempfile.mkdtemp()
subprocess.run(['git', 'init', '-q', prod], capture_output=True)
subprocess.run(['git', '-C', prod, '-c', 'user.email=p@l', '-c', 'user.name=p', 'commit', '-q', '--allow-empty', '-m', 'p'],
               capture_output=True)
ptok = subprocess.run(['git', '-C', prod, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
d = build({'docs/a.md': 'pin %s\n' % ptok}, ceiling=[('docs/a.md', 1, 1)])
p = subprocess.run([sys.executable, CHECK, d], capture_output=True, text=True,
                   env=dict(ENV, BRIDGE_PRODUCT_REPOS=prod))
ok = 'LOCATOR_PRODUCT-HEX' in p.stdout.replace('_', '-') or 'product-hex' in p.stdout.lower() or 'HEX_CLASSES' in p.stdout
ok = ok and 'product=1' in p.stdout
print('OK a token resolving in a product tree is counted apart' if ok
      else 'FAIL the product-tree class did not appear: rc=%d %s' % (p.returncode, p.stdout.strip()[:300]))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)
shutil.rmtree(prod, ignore_errors=True)

# 13. THE SEVEN CORRUPTED LOCATORS (2026-12-28 12:05). A substitution that replaced a name inside a packet path
# produced seven locators naming files the tree does not carry - files/base-inbox-file-30 and the like. The gate
# caught them as new tokens and refused the push twice; these fixtures are that failure, so the shape is checked
# rather than remembered. Synthetic names only: a fixture that carries a real product name is a second copy of it.
seven = '\n'.join('carries packets/dia-20260101-0000/1ns-1/files/base-fixture-%02d' % i for i in range(1, 8))
d = build({'docs/a.md': seven + '\n'}, ceiling=[])
out = arm('a locator naming a file the tree does not carry is refused, and the path is named', d, 1,
          ['LOCATOR_PACKET', 'files/base-fixture-01', 'PUBLIC_LOCATORS_RED'])

# 14. and the legitimate work beside it (rule 52): the same path, when the packet really carries the file, passes.
d = build({'docs/a.md': 'carries packets/dia-20260101-0000/1ns-1/files/base-fixture-01\n',
           'packets/dia-20260101-0000/1ns-1/files/base-fixture-01': 'bytes\n'}, ceiling=[])
arm('the same locator passes when the packet carries the file', d, 0, ['PUBLIC_LOCATORS_OK'])


# 15/16. THE CEILING DOES NOT RISE BY ITSELF (main, 2026-12-29). A row that rose in this push must carry a
# `# growth:` line with the same old and new numbers and the reason, and the gate prints the rise on every run of
# that push; a rise nobody stated is refused. The base is the commit the ceiling stood at, so the arm compares two
# ceilings rather than one.
def rise_fixture(stated):
    d = build({'docs/a.md': 'pin deadbeef1\npin cafe1234\n'}, ceiling=[('docs/a.md', 1, 1)])
    subprocess.run(['git', '-C', d, '-c', 'user.email=f@f', '-c', 'user.name=f', 'commit', '-qm', 'base'],
                   capture_output=True, env=ENV)
    base = subprocess.run(['git', '-C', d, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    body = ['# fixture ceiling', 'surface\toccurrences\tdistinct', 'docs/a.md\t2\t2']
    if stated:
        body.append('# growth: docs/a.md old=1/1 new=2/2 reason=the fixture carries a second pin and says so')
    open(os.path.join(d, 'docs/bridge/PUBLIC-LOCATOR-CEILING.tsv'), 'w').write('\n'.join(body) + '\n')
    return d, base


d, base = rise_fixture(True)
rc, out = run(d, env=dict(ENV, LOCATOR_BASE=base))
ok = rc == 0 and 'PUBLIC_LOCATOR_GROWTH surface=docs/a.md old=1/1 new=2/2 reason=the fixture' in out
print('OK a stated rise passes and the gate prints it' if ok
      else 'FAIL a stated rise did not print its growth line: rc=%d %s' % (rc, out.strip()[:300]))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)

d, base = rise_fixture(False)
rc, out = run(d, env=dict(ENV, LOCATOR_BASE=base))
ok = rc != 0 and 'PUBLIC_LOCATOR_GROWTH' in out and 'GROWTH_UNSTATED' in out
print('OK a rise with no statement is refused' if ok
      else 'FAIL a rise with no statement passed: rc=%d %s' % (rc, out.strip()[:300]))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)

checks = 18

# The certificate exemption (main, 2026-12-30): a manifest hash in the certificate file names the bytes this commit
# publishes, so the locator rule has no subject there. An exemption without arms is a hole with the gate's name on it,
# so the two arms below are the ones that keep it to one file and one column.
DIGEST = 'a' * 64
d = build({'docs/bridge/PRIVACY-CERTIFICATES.tsv':
           'manifest_sha256\tlist_version\tvalues_checked\tclasses\tresult\tissued_at\tissued_by\tpaths\n'
           '%s\t1\t12\tnone\tclean\t2026-12-30T00:00:00Z\tdesk\t3\n' % DIGEST},
          ceiling=[('docs/bridge/PRIVACY-CERTIFICATES.tsv', 0, 0)])
out = arm('a manifest hash in the certificate file is not a locator', d, 0, ['PUBLIC_LOCATORS_OK'])
checks += 1
# The exemption is not needed for a digest any more: every sha256 is classified as a digest before any exemption is
# asked for, so this arm now states that - a certificate row is a digest like any other, and the gate says so.
ok = 'locators_digest=1' in out
checks += 1
print('OK a certificate digest is counted as a digest' if ok else 'FAIL a certificate digest was not counted: %s' % out.strip()[:200])
if not ok:
    fails += 1

d = build({'docs/bridge/OTHER.md': 'a record naming %s\n' % DIGEST},
          ceiling=[('docs/bridge/OTHER.md', 0, 0)])
out = arm('the same digest in another file is a digest too, wherever it sits', d, 0, ['locators_digest=1'])
checks += 1
ok = 'PUBLIC_LOCATORS_CERTIFICATE_EXEMPT' not in out
checks += 1
print('OK another file gets no exemption' if ok else 'FAIL another file was exempted too')
if not ok:
    fails += 1

d = build({'docs/bridge/PRIVACY-CERTIFICATES.tsv':
           'manifest_sha256\tlist_version\tvalues_checked\tclasses\tresult\tissued_at\tissued_by\tpaths\n'
           'b\t1\t12\tnone\t%s\t2026-12-30T00:00:00Z\tdesk\t3\n' % DIGEST},
          ceiling=[('docs/bridge/PRIVACY-CERTIFICATES.tsv', 0, 0)])
out = arm('a digest in another column is a digest, and needs no certificate exemption', d, 0, ['locators_digest=1'])
checks += 1
ok = 'PUBLIC_LOCATORS_CERTIFICATE_EXEMPT' not in out
checks += 1
print('OK another column gets no exemption' if ok else 'FAIL another column was exempted too')
if not ok:
    fails += 1

# 2026-12-30 (main, 10:23): a token that belongs to a PRIVATE repository the row names is a citation, not an address.
# The rule must not refuse the legitimate work - a record naming its own base in a private product tree - and it must
# still refuse the same token in a row that names nothing, because then nobody can tell which base it speaks from.
VIS = ('repo\tvisibility\twhy\n'
       'goreda/bridge\tpublic\tthe gate runs here\n'
       'goreda/gorav\tprivate\tproduct tree, never published\n')
d = build({'docs/a.md': 'the base is goreda/gorav at abc1234def\n',
           'docs/bridge/REPO-VISIBILITY.tsv': VIS},
          ceiling=[('docs/a.md', 0, 0), ('docs/bridge/REPO-VISIBILITY.tsv', 0, 0)])
out = arm('a token in a private repository the row names is a citation, not a finding', d, 0,
          ['PUBLIC_LOCATORS_CITATION', 'citation_repo=goreda/gorav', 'verified=unverified-by-gate'])
checks += 1
ok = 'locators_citation=1' in out and 'locators_unresolved=0' in out
print('OK the citation is counted on its own line' if ok else 'FAIL the citation was not counted apart: %s' % out.strip()[:300])
if not ok:
    fails += 1

d = build({'docs/a.md': 'the base is abc1234def\n', 'docs/bridge/REPO-VISIBILITY.tsv': VIS},
          ceiling=[('docs/a.md', 0, 0), ('docs/bridge/REPO-VISIBILITY.tsv', 0, 0)])
arm('the same token in a row that names no repository is still refused', d, 1, ['LOCATOR_HEX', 'PUBLIC_LOCATORS_RED'])

print('checks=%d fails=%d' % (checks, fails))
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
