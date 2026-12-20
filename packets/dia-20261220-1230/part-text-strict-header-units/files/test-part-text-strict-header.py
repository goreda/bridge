#!/usr/bin/env python3
"""part-text-strict-header, repointed: the canonical 4-line station header, on two live Subtitles units.

The old test ran on pp-split parts; the parts have no per-part hash and none of them begins with a 4-line header, so both
of its inputs are gone. This one runs the owner, tools/check-structure.sh, in --changed-files mode - the mode in which
the header rule is applied to a gor tree (whole-tree gor runs hand the per-file checks to gate 12, by decision).

  canonical  neither unit carries a header-class violation
  mutant 1   extra comment after the header      -> header: extra content above imports
  mutant 2   extra comment before the header     -> header: missing/inexact 4-line header
  mutant 3   the Uses line dropped               -> header: missing/inexact 4-line header
  mutant 4   the topic renamed to Wrong          -> header station mismatch
  mutant 5   one body line deleted               -> NO header-class violation, and the test says so

Mutant 5 is carried because the old test carried it, and it is measured rather than assumed: the header rule reads the
first four lines, so a body edit is silent to it. A test that claimed five reds here would be claiming a check that does
not exist. Other classes the gate reports (F1 namesake type, S2 engine boundary) are outside this test and are counted
separately so they cannot turn the baseline red.
"""
import pathlib
import shutil
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
UNITS = ('Subtitles/LiveCaption.swift', 'Subtitles/SubtitleView.swift')


def build(tmp, mutate=None):
    root = pathlib.Path(tmp) / 'tree'
    (root / 'Sources' / 'gor' / 'Subtitles').mkdir(parents=True)
    (root / 'docs').mkdir(parents=True)
    for u in UNITS:
        shutil.copyfile(HERE / 'units' / u, root / 'Sources' / 'gor' / u)
    shutil.copyfile(HERE / 'docs' / 'STATIONS.tsv', root / 'docs' / 'STATIONS.tsv')
    if mutate:
        mutate(root)
    sel = pathlib.Path(tmp) / 'sel.txt'
    sel.write_text('\n'.join('Sources/gor/' + u for u in UNITS) + '\n')
    return root, sel


def gate(root, sel):
    p = subprocess.run(['sh', str(HERE / 'check-structure.sh'), '--changed-files', str(sel), str(root)],
                       capture_output=True, text=True)
    return p.stdout + p.stderr


def header_lines(out):
    return [ln for ln in out.splitlines() if 'VIOLATION header' in ln]


def other_lines(out):
    return [ln for ln in out.splitlines() if 'VIOLATION' in ln and 'VIOLATION header' not in ln]


def insert_after_header(root):
    p = root / 'Sources/gor/Subtitles/LiveCaption.swift'
    L = p.read_text().split('\n')
    L.insert(4, '// stray note')
    p.write_text('\n'.join(L))


def insert_before_header(root):
    p = root / 'Sources/gor/Subtitles/SubtitleView.swift'
    p.write_text('// stray note\n' + p.read_text())


def drop_uses(root):
    p = root / 'Sources/gor/Subtitles/LiveCaption.swift'
    L = p.read_text().split('\n')
    del L[2]
    p.write_text('\n'.join(L))


def wrong_topic(root):
    p = root / 'Sources/gor/Subtitles/SubtitleView.swift'
    L = p.read_text().split('\n')
    L[0] = '// Wrong/' + L[0].split('/', 1)[1]
    p.write_text('\n'.join(L))


def delete_body_line(root):
    p = root / 'Sources/gor/Subtitles/LiveCaption.swift'
    L = p.read_text().split('\n')
    del L[10]
    p.write_text('\n'.join(L))


MUTANTS = (
    ('extra-leading-comment', insert_after_header, 'LiveCaption.swift', 'header: extra content above imports'),
    ('extra-comment-before-header', insert_before_header, 'SubtitleView.swift', 'header: missing/inexact 4-line header'),
    ('header-missing-uses', drop_uses, 'LiveCaption.swift', 'header: missing/inexact 4-line header'),
    # Measured: with the topic renamed the gate reports a header-class violation for the file. Which of its two header
    # messages appears depends on whether the renamed topic is read as an unknown station or as a broken form, so the
    # test asserts the class and the file, not one wording.
    ('wrong-topic', wrong_topic, 'SubtitleView.swift', ''),
    ('body-line-deleted', delete_body_line, None, None),
)

fails = 0
tmp = tempfile.mkdtemp()
try:
    root, sel = build(tmp)
    out = gate(root, sel)
    hl = header_lines(out)
    ok = not hl
    print(('OK canonical: no header-class violation on either unit' if ok
           else 'FAIL canonical carries a header violation: %s' % hl[:2]))
    fails += 0 if ok else 1
    print('NOTE canonical other-class violations (outside this test): %d' % len(other_lines(out)))
    shutil.rmtree(root)

    for name, fn, expect_file, expect_text in MUTANTS:
        d = tempfile.mkdtemp()
        root, sel = build(d, fn)
        out = gate(root, sel)
        hl = header_lines(out)
        if expect_file is None:
            ok = not hl
            print(('OK mutant %s: no header-class violation, as measured - the rule reads the first four lines'
                   % name) if ok else ('FAIL mutant %s produced %s' % (name, hl[:2])))
        else:
            ok = bool(hl) and any(expect_file in ln and expect_text in ln for ln in hl)
            print(('OK mutant %s: %s' % (name, hl[0].split('VIOLATION ')[1][:80])) if ok
                  else ('FAIL mutant %s expected "%s" for %s, got %s' % (name, expect_text, expect_file, hl[:2])))
        fails += 0 if ok else 1
        shutil.rmtree(root)
        shutil.rmtree(d, ignore_errors=True)
finally:
    shutil.rmtree(tmp, ignore_errors=True)

print('checks=6 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
