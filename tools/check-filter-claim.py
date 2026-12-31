#!/usr/bin/env python3
"""A document may call something filtered only when it names BOTH layers the filter had to look at.

The class, measured 2026-12-30 and never closed: an archive declaration said "licensed fonts ... omitted" and the same
message said the fixture set was included. Both could not be true - att.mkv carried an embedded
NotoSansTelugu-CondensedThin.ttf (189,148 bytes, sha256 daa18a42...) - because the filter looked at FILE NAMES and
never inside a media container. The sentence was not a small error: it told a reader that a validated archive had been
checked for something nobody checked it for.

So the rule this gate holds (main, 2026-12-31 12:31):
  - a sentence that says content was omitted/removed/excluded by a filter must ALSO name the container layer - the
    scan itself (check-media-attachments / codec_type=attachment / container attachments), or, when that scan did not
    run, the words that say so: "container attachments were NOT scanned";
  - "filtered" alone is not allowed: it claims a scope it did not have.

Scope, stated rather than implied: this gate reads the documents in THIS tree (top-level *.md and docs/**). The
declaration that failed on 2026-12-30 travelled WITH the archive and is not in this tree; for those the mechanism is
the archive step's required line, which is a separate item. A gate that claimed to cover them would be claiming a
surface it cannot read - the same defect one level up.

Usage: check-filter-claim.py [FILE...]   (default: top-level *.md and docs/**/*.md)
Exit 0 green, 1 a claim that does not name both layers, 2 a file that could not be read.
"""
from __future__ import annotations

import glob
import os
import re
import sys

# The claim, not the word: "a cell that holds free text cannot be filtered" is not a claim about an archive, and a
# detector that reads the verb alone makes the population a fact about its regex.
CLAIM = re.compile(
    r"(?:(?:filter|filtered|filtering|filtre)\w*[^.\n]{0,90}?\b(?:omitted|removed|excluded|stripped|left out)\b"
    r"|\b(?:omitted|removed|excluded|stripped|left out)\b[^.\n]{0,60}?\b(?:by|after|behind) (?:a |the )?filter)",
    re.I)

# The two layers, named. The container layer counts whether the scan RAN (named) or is declared NOT to have run.
NAME_LAYER = re.compile(r"(file ?names?|name[- ]based|name filter|ad filtresi)", re.I)
CONTAINER_LAYER = re.compile(
    r"(container attachment|codec_type=attachment|check-media-attachments|MEDIA_ATTACHMENTS|"
    r"container attachments were NOT scanned|konteyner ekleri TARANMADI)", re.I)


def default_files():
    out = sorted(glob.glob('*.md'))
    out += sorted(glob.glob('docs/**/*.md', recursive=True))
    return [p for p in out if os.path.isfile(p)]


def scan(path):
    text = open(path, encoding='utf-8', errors='replace').read()
    lines = text.split('\n')
    claims = [(i + 1, l.strip()) for i, l in enumerate(lines) if CLAIM.search(l)]
    return claims, bool(NAME_LAYER.search(text)), bool(CONTAINER_LAYER.search(text))


def main(argv):
    files = [a for a in argv[1:] if not a.startswith('-')] or default_files()
    if not files:
        print('FILTER_CLAIM_NO_INPUT no documents in scope, so this gate measured nothing')
        return 2
    red = 0
    judged = 0
    for path in files:
        try:
            claims, names_layer, container_layer = scan(path)
        except OSError as exc:
            print('FILTER_CLAIM_UNREADABLE %s: %s' % (path, exc))
            return 2
        for n, line in claims:
            judged += 1
            if names_layer and container_layer:
                continue
            missing = []
            if not names_layer:
                missing.append('name layer')
            if not container_layer:
                missing.append('container layer')
            red += 1
            print('FILTER_CLAIM_ONE_LAYER %s:%d missing=%s - %r claims a scope the sentence does not have; name both '
                  'layers, or say the container scan was NOT run' % (path, n, '+'.join(missing), line[:110]))
    print('FILTER_CLAIM files=%d claims=%d red=%d - a claim is judged only when a sentence says a filter omitted, '
          'removed, excluded or stripped something; the word alone is not a claim' % (len(files), judged, red))
    if red:
        print('FILTER_CLAIM_RED red=%d' % red)
        return 1
    if judged == 0:
        print('FILTER_CLAIM_NOTHING_TO_MEASURE files=%d claims=0 - no document in scope claims a filtered scope, so '
              'this gate judged nothing' % len(files))
        return 0
    print('FILTER_CLAIM_OK claims=%d' % judged)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
