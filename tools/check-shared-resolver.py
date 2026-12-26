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
# A second field, for the same reason: the clearance state was derived by two tools, one testing the shape of a ref
# and one testing membership, and 1ns found the column still accepting a ref that was never the row's pin
# (2026-12-26 22:17). Main's rule, 22:18: a fix to a field is not made until it is made in every tool that reads or
# derives that field.
FIELDS = [
    {'field': 'verdict_source', 'shared': 'verdict_source',
     'exempt': 'docs/bridge/SHARED-RESOLVER-EXEMPT.tsv'},
    {'field': 'not-asked', 'shared': 'clearance_state',
     'exempt': 'docs/bridge/SHARED-CLEARANCE-EXEMPT.tsv'},
]
EXEMPT = ROOT / 'docs' / 'bridge' / 'SHARED-RESOLVER-EXEMPT.tsv'
# A file that answers "does this cell point at something" carries one of these.
RESOLVING = re.compile(r"rpartition\(':'\)|NAMED_ROW|named_row|PEER_SOURCE|NAMED_MEASUREMENT|PRIVATE_SRC")


def exemptions(path=EXEMPT):
    if not path.is_file():
        return None
    out = {}
    for line in path.read_text(encoding='utf-8').split('\n')[1:]:
        if not line.strip():
            continue
        f = line.split('\t')
        if len(f) >= 2 and f[1].strip():
            out[f[0].strip()] = f[1].strip()
    return out


def main():
    total_bad = []
    rows = shared = exempted = 0
    for spec in FIELDS:
        ex = exemptions(ROOT / spec['exempt'])
        if ex is None:
            print('SHARED_RESOLVER_EXEMPT_UNREADABLE %s' % (ROOT / spec['exempt']))
            return 2
        for path in sorted(HERE.glob('*.py')):
            name = path.name
            if name in (spec['shared'] + '.py', pathlib.Path(__file__).name):
                continue
            text = path.read_text(encoding='utf-8')
            if spec['field'] not in text:
                continue
            rows += 1
            if re.search(r'^\s*(from %s import|import %s)' % (spec['shared'], spec['shared']), text, re.M):
                shared += 1
                continue
            if name in ex:
                exempted += 1
                continue
            if spec['field'] == 'verdict_source' and not RESOLVING.search(text):
                total_bad.append((name, spec['shared'], 'reads the field and is not in %s with a reason' % spec['exempt']))
                continue
            if spec['field'] == 'verdict_source':
                total_bad.append((name, spec['shared'], 'resolves the field with its own rule'))
            else:
                total_bad.append((name, spec['shared'], 'derives the clearance state with its own rule'))
    for name, shared_mod, why in total_bad:
        print('SHARED_RESOLVER_SPLIT %s: %s - import tools/%s.py or record why it does not derive this field'
              % (name, why, shared_mod))
    print('SHARED_RESOLVER fields=%d rows=%d shared=%d exempt=%d split=%d'
          % (len(FIELDS), rows, shared, exempted, len(total_bad)))
    if total_bad:
        print('SHARED_RESOLVER_RED split=%d' % len(total_bad))
        return 1
    print('SHARED_RESOLVER_OK split=0')
    return 0


if __name__ == '__main__':
    sys.exit(main())
