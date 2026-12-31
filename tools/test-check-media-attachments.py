#!/usr/bin/env python3
"""The media-attachment gate's own proof: one arm that must be refused and one that must not.

The refused arm is a container with an embedded font - the exact thing a name filter reported as omitted while it
shipped. The clean arm is a container of the same kind with no attachment, so the gate is proven to tell them apart
rather than to refuse everything or nothing. Both fixtures are made here with ffmpeg; if ffmpeg is missing the test says
so and does not pretend to have run.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, 'check-media-attachments.py')
FFMPEG = shutil.which('ffmpeg')
fails = 0


def make(d, with_attachment):
    src = os.path.join(d, 'src.mkv')
    subprocess.run([FFMPEG, '-v', 'quiet', '-f', 'lavfi', '-i', 'testsrc=size=32x32:rate=1:duration=1',
                    '-c:v', 'ffv1', '-y', src], check=False, capture_output=True)
    if not with_attachment:
        return src
    font = os.path.join(d, 'NotoSansTelugu-CondensedThin.ttf')
    open(font, 'wb').write(b'\x00\x01\x00\x00' + b'FAKEFONT' * 64)
    out = os.path.join(d, 'with-attachment.mkv')
    subprocess.run([FFMPEG, '-v', 'quiet', '-i', src, '-attach', font, '-metadata:s:t', 'mimetype=font/ttf',
                    '-c', 'copy', '-y', out], check=False, capture_output=True)
    return out


def main():
    global fails
    if not FFMPEG:
        print('MEDIA_ATTACHMENTS_TEST_NOT_RUN ffmpeg is not on this box, so neither arm could be built')
        return 3
    d = tempfile.mkdtemp()
    try:
        clean = make(d, False)
        dirty = make(d, True)
        rc_clean = subprocess.run([sys.executable, CHECK, clean], capture_output=True, text=True)
        rc_dirty = subprocess.run([sys.executable, CHECK, dirty], capture_output=True, text=True)
        ok1 = rc_clean.returncode == 0 and 'clean=1' in rc_clean.stdout
        ok2 = rc_dirty.returncode == 1 and 'MEDIA_ATTACHMENT ' in rc_dirty.stdout
        print(('OK  ' if ok1 else 'FAIL') + ' a container with no attachment is clean')
        print(('OK  ' if ok2 else 'FAIL') + ' a container with an embedded font is refused and named')
        # AN UNREADABLE CONTAINER IS NOT A CLEAN ONE (main, 2026-12-31 12:31). Without this arm `unmeasured=0` is a
        # sentence nothing tests, and one day it is quietly false: a file ffprobe cannot read is exactly where an
        # attachment would hide. A truncated container is the cheapest honest way to produce one.
        broken = os.path.join(d, 'unreadable.mkv')
        open(broken, 'wb').write(b'\x1a\x45\xdf\xa3' + b'not a real matroska body' * 8)
        rc_broken = subprocess.run([sys.executable, CHECK, broken], capture_output=True, text=True)
        ok3 = ('unmeasured=1' in rc_broken.stdout) and ('clean=0' in rc_broken.stdout)
        print(('OK  ' if ok3 else 'FAIL') + ' an unreadable container is unmeasured, never clean')
        if not ok1 or not ok2 or not ok3:
            print('clean_out=%s' % rc_clean.stdout.strip()[:300])
            print('dirty_out=%s' % rc_dirty.stdout.strip()[:300])
            print('broken_out=%s' % rc_broken.stdout.strip()[:300])
            fails += 1
    finally:
        shutil.rmtree(d, ignore_errors=True)
    print('checks=3 fails=%d' % fails)
    print('MEDIA_ATTACHMENTS_TESTS_OK' if fails == 0 else 'MEDIA_ATTACHMENTS_TESTS_RED fails=%d' % fails)
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
