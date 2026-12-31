#!/usr/bin/env python3
"""Every tool here that builds an archive must call the credential stripper, or the push stops.

Measured 2026-12-31: tools/strip-archive-credentials.py landed with its arms green and nothing called it - `ref=0f94bc8f69
path=tools/bridge-prepush.sh result=absent`. A stripper nobody calls is a step that exists in someone's memory, and the
archive that started this (a live token in .git/config, sent to another seat) was cut by hand for exactly that reason.

So this gate reads the tools that can produce an archive - `tar -c`, `tarfile.open(..., 'w:gz')`, `zipfile.ZipFile(...,
'w')` - and refuses when one of them does not name the stripper. It reads the tree, not the diff, so a tool written today
and called by nobody tomorrow is caught on the next push either way.

Allowed to build archives without calling the stripper: the stripper itself (it reads one and writes a clean one) and its
test (it builds fixtures to prove the stripper refuses).
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAKERS = re.compile(r'tar\s+-c|tarfile\.open\([^)]*[\'"]w|zipfile\.ZipFile\([^)]*[\'"]w|shutil\.make_archive\(')
# cut-archive.sh is NOT exempt (main, 2026-12-31 14:04): it was, and that made the gate blind to the one tool the gate
# exists for - the archive cutter. Removing its stripper call left the gate green, measured. It names the stripper in its
# own text, so it passes on its merits like any other tool.
EXEMPT = {"strip-archive-credentials.py", "test-strip-archive-credentials.py",
          "check-archive-cut-calls-the-stripper.py"}


def main():
    makers, ok, red = [], 0, 0
    for name in sorted(os.listdir(os.path.join(ROOT, 'tools'))):
        if not (name.endswith('.py') or name.endswith('.sh')):
            continue
        path = os.path.join(ROOT, 'tools', name)
        try:
            text = open(path, encoding='utf-8', errors='replace').read()
        except OSError:
            continue
        if not MAKERS.search(text):
            continue
        makers.append(name)
        # A MENTION IS NOT A CALL (main, 2026-12-31 14:04, measured twice): the first version of this test looked for the
        # string anywhere in the file, so a cutter whose call was deleted still passed - the name survived in its header
        # comment. The call is a line that is not a comment and names the stripper.
        calls = [l for l in text.splitlines() if 'strip-archive-credentials' in l and not l.strip().startswith('#')]
        if name in EXEMPT or calls:
            ok += 1
            print("ARCHIVE_CUT_CALLS_STRIPPER %s" % name)
        else:
            red += 1
            print("ARCHIVE_CUT_NO_STRIPPER %s builds an archive and never names strip-archive-credentials.py - the "
                  "archive that leaves this box carries whatever the tree carries" % name)
    print("ARCHIVE_CUT_TOOLS makers=%d ok=%d red=%d exempt=%d" % (len(makers), ok, red, len(EXEMPT)))
    if red:
        print("ARCHIVE_CUT_RED %d archive-building tool(s) skip the stripper" % red)
        return 1
    print("ARCHIVE_CUT_OK every archive-building tool calls the stripper")
    return 0


if __name__ == '__main__':
    sys.exit(main())
