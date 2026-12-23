#!/usr/bin/env python3
"""A packet carries repo-relative paths only (rule 152).

Usage: check-packet-paths.py [--ignore-baseline] [packets dir, default packets]
"""
import pathlib, sys

# A scratch filename in a launcher (/tmp/redarm.out) is not the cutting machine; a checkout or home path is.
PREFIXES = ('/tmp/bridge', '/tmp/seq', '/tmp/np', '/tmp/mx', '/tmp/tool-async', '/home/', '/Users/', '/private/var/', '/root/', 'C:\\Users\\')
BASELINE = pathlib.Path('tools/packet-path-baseline.txt')
# An argument this gate does not understand is refused, never ignored. `--ref HEAD` was read as a cut
# directory named HEAD and printed CUT_QUEUED_OK with cards=0, and a typo like `--change` for `--changed`
# would run the whole-tree mode in silence. A gate that reports success about an argument it never
# understood is worse than one that fails, because the green is the thing people act on (main, 2026-12-23 13:06).
_known = {'--ignore-baseline'}
_unknown = [a for a in sys.argv[1:] if a.startswith("--") and a.split("=")[0] not in _known]
if _unknown:
    print("BAD_ARG %s: this gate does not understand %s, so it did not run"
          % (__file__.rsplit("/", 1)[-1], ", ".join(_unknown)))
    sys.exit(2)
args = [a for a in sys.argv[1:] if not a.startswith('--')]
ignore = '--ignore-baseline' in sys.argv
root = pathlib.Path(args[0] if args else 'packets')
base = set()
if BASELINE.exists() and not ignore:
    for line in BASELINE.read_text(encoding='utf-8').splitlines():
        if line.strip() and not line.startswith('#'):
            base.add(line.split('\t')[0].strip())
findings, packets = [], 0
for d in sorted(m.parent for m in root.rglob('MANIFEST.tsv')):
    packets += 1
    for f in sorted(x for x in d.rglob('*') if x.is_file()):
        rel = str(f)
        try:
            text = f.read_text(encoding='utf-8')
        except UnicodeDecodeError:
            continue
        for i, line in enumerate(text.split('\n'), 1):
            for pre in PREFIXES:
                if pre in line:
                    findings.append((rel, i, pre, rel in base))
                    break
new = [f for f in findings if not f[3]]
for rel, i, pre, known in findings:
    print('%s %s:%d %s' % ('BASELINED' if known else 'PATH', rel, i, pre))
print('PACKET_PATHS_%s packets=%d findings=%d baselined=%d' % ('FAIL' if new else 'OK', packets, len(findings), len(findings) - len(new)))
sys.exit(1 if new else 0)
