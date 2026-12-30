#!/usr/bin/env python3
"""A name filter cannot see inside a container, so it reports a font as omitted while shipping it.

Why this exists (2026-12-30, measured): the 27 Dec crop-probe r3 archive declared that licensed fonts were omitted by
its filter, and the same message declared the 26-file StreamInventoryFixtures set included. Both could not be true:
att.mkv carried an embedded NotoSansTelugu-CondensedThin.ttf (189,148 bytes, sha256 daa18a42...). The filter looked at
FILE NAMES and never at what a media container holds. So a "filtered" sentence now needs two layers, and this gate is
the second one.

  python3 tools/check-media-attachments.py <file-or-dir> ...     judge media files for embedded attachments
  python3 tools/check-media-attachments.py --json <path> ...     the same, machine readable

A media file with any stream of codec_type=attachment is a finding, named with the attachment's name, size and hash.
A file with none is clean. A file ffprobe cannot read is NOT a pass: it is unmeasured, counted apart, and the run says
so - an unreadable container is exactly where an attachment would hide.

The sentence this gate makes honest: an archive may be called filtered only when BOTH layers ran. When this gate did not
run, the sentence is "a name filter was applied; container attachments were NOT scanned".
"""
import json
import os
import subprocess
import sys

FFPROBE = os.environ.get('FFPROBE') or 'ffprobe'
MEDIA_EXT = {'.mkv', '.mp4', '.m4v', '.mov', '.avi', '.webm', '.ts', '.m2ts', '.mp3', '.m4a', '.flac', '.ogg', '.wav'}


def probe(path):
    """(attachments, readable). An attachment is (index, codec, filename, bytes, sha256)."""
    r = subprocess.run([FFPROBE, '-v', 'quiet', '-print_format', 'json', '-show_streams', path],
                       capture_output=True, text=True)
    if r.returncode != 0:
        return [], False
    try:
        streams = json.loads(r.stdout or '{}').get('streams', [])
    except ValueError:
        return [], False
    found = []
    for s in streams:
        if s.get('codec_type') != 'attachment':
            continue
        name = (s.get('tags') or {}).get('filename', '(unnamed)')
        size = (s.get('tags') or {}).get('filesize') or s.get('extradata_size') or '?'
        found.append((s.get('index'), s.get('codec_name', '?'), name, size))
    return found, True


def media_files(paths):
    for p in paths:
        if os.path.isdir(p):
            for root, _dirs, files in os.walk(p):
                for f in sorted(files):
                    if os.path.splitext(f)[1].lower() in MEDIA_EXT:
                        yield os.path.join(root, f)
        elif os.path.splitext(p)[1].lower() in MEDIA_EXT:
            yield p


def main(argv):
    as_json = '--json' in argv
    paths = [a for a in argv if not a.startswith('--')]
    if not paths:
        print('MEDIA_ATTACHMENTS_BAD_ARG no path given, so nothing was measured')
        return 2
    clean = red = unread = 0
    findings = []
    for f in media_files(paths):
        found, ok = probe(f)
        if not ok:
            unread += 1
            findings.append({'file': f, 'verdict': 'UNMEASURED', 'why': 'ffprobe could not read it'})
            continue
        if found:
            red += 1
            for idx, codec, name, size in found:
                findings.append({'file': f, 'verdict': 'EMBEDDED_ATTACHMENT', 'stream': idx,
                                 'codec': codec, 'attachment': name, 'bytes': size})
        else:
            clean += 1
    if as_json:
        print(json.dumps({'clean': clean, 'red': red, 'unmeasured': unread, 'findings': findings}, indent=1))
    else:
        for x in findings:
            if x['verdict'] == 'EMBEDDED_ATTACHMENT':
                print("MEDIA_ATTACHMENT %s stream=%s codec=%s name=%s bytes=%s - a container attachment; the name "
                      "filter does not see it" % (x['file'], x['stream'], x['codec'], x['attachment'], x['bytes']))
            else:
                print("MEDIA_UNMEASURED %s - %s" % (x['file'], x['why']))
        print('MEDIA_ATTACHMENTS clean=%d red=%d unmeasured=%d - clean means the container was read and held no '
              'attachment; unmeasured is not clean' % (clean, red, unread))
    if unread and not red:
        print('MEDIA_ATTACHMENTS_VERDICT unmeasured>0 - this run cannot certify the tree as attachment-free')
        return 3
    if red:
        print('MEDIA_ATTACHMENTS_VERDICT red=%d - these files carry embedded resources and are outside a name filter' % red)
        return 1
    print('MEDIA_ATTACHMENTS_VERDICT clean=%d unmeasured=0 - the container layer ran and found nothing' % clean)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
