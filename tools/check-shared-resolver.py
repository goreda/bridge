#!/usr/bin/env python3
"""Two tools that read one field must read it with one resolver (main, 2026-12-26 22:07).

On 2026-12-26 the verdict_source field was red in one gate and green in another for two hours: the prepush gate had
learned the row citation, the round gate still tested for a line number, and both were answering the same question.
That is the fourth time this desk split one field between two rules in a day, so it is checked rather than
remembered.

The rule: a tool in tools/ that resolves this field imports tools/verdict_source.py. A tool that only writes the
field, or a test that plants cells in it, is exempt - and the exemption is a row with a reason, not an absence.

  docs/bridge/SHARED-RESOLVER-EXEMPT.tsv   file<TAB>why it reads the field without resolving it

Exit 0 = every reader resolves through the shared module, 1 = one does not, 2 = the exemption list is unreadable.
"""
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent
FIELD = 'verdict_source'
SHARED = 'verdict_source'
EXEMPT = ROOT / 'docs' / 'bridge' / 'SHARED-RESOLVER-EXEMPT.tsv'
# A file that answers "does this cell point at something" carries one of these.
RESOLVING = re.compile(r"rpartition\(':'\)|NAMED_ROW|named_row|PEER_SOURCE|NAMED_MEASUREMENT|PRIVATE_SRC")


def exemptions():
    if not EXEMPT.is_file():
        return None
    out = {}
    for line in EXEMPT.read_text(encoding='utf-8').split('\n')[1:]:
        if not line.strip():
            continue
        f = line.split('\t')
        if len(f) >= 2 and f[1].strip():
            out[f[0].strip()] = f[1].strip()
    return out


def main():
    ex = exemptions()
    if ex is None:
        print('SHARED_RESOLVER_EXEMPT_UNREADABLE %s' % EXEMPT)
        return 2
    shared = 0
    bad = []
    exempted = 0
    for path in sorted(HERE.glob('*.py')):
        name = path.name
        if name == SHARED + '.py' or name == pathlib.Path(__file__).name:
            continue
        text = path.read_text(encoding='utf-8')
        if FIELD not in text:
            continue
        imports = re.search(r'^\s*(from %s import|import %s)' % (SHARED, SHARED), text, re.M)
        if imports:
            shared += 1
            continue
        if name in ex:
            exempted += 1
            continue
        if RESOLVING.search(text):
            bad.append((name, 'resolves the field with its own rule'))
        else:
            bad.append((name, 'reads the field and is not in the exemption list with a reason'))
    for name, why in bad:
        print('SHARED_RESOLVER_SPLIT %s: %s - import tools/%s.py or record why it does not resolve the field'
              % (name, why, SHARED))
    print('SHARED_RESOLVER rows=%d shared=%d exempt=%d split=%d'
          % (shared + exempted + len(bad), shared, exempted, len(bad)))
    if bad:
        print('SHARED_RESOLVER_RED split=%d' % len(bad))
        return 1
    print('SHARED_RESOLVER_OK split=0')
    return 0


if __name__ == '__main__':
    sys.exit(main())
