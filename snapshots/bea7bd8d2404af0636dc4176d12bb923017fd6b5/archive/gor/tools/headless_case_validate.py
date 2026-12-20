#!/usr/bin/env python3
"""Validate the file the headless export driver produced against the fixture it was given.

Why this file exists (owner decision 2026-12-19 02:10, relayed by main): a compile receipt could not see
an export breakage. The start fence landed on 2026-11-26 and nothing measured the export path for three
weeks. The workflow now runs the app's own headless driver (`GOR_EXPORT_HEADLESS_DRIVER`, Sources/gor/
Export/UI.swift:1881) on a fixture made in the same run; this script decides the colour of that run.

The rule it enforces: an exit code is not evidence. A run that exits 0 with a truncated, empty, wrong-
raster or silent file fails here, and every check prints its own measured number so the receipt carries
what was compared instead of a verdict word.

Checks, all measured on both files rather than typed in from the fixture's recipe:
  container      the produced file is a QuickTime/MOV container
  video stream   exactly one video stream, h264
  raster         width and height equal to the fixture's
  audio stream   an audio stream is present
  duration       within 0.25 s of the fixture's
  frames         the produced file decodes at least as many frames as the fixture (minus one)
  flash count    the number of bright frames matches the fixture's
  flash position each bright frame lands within one frame of the fixture's
  contrast       max-min luma is at least 100 (a washed-out or frozen file fails)
  audio present  max_volume above -50 dB

Usage:
  headless_case_validate.py --fixture F --produced P [--ffmpeg FFMPEG] [--ffprobe FFPROBE]

Exit 0 when every check passes, 1 otherwise, 2 when a tool or a file is missing (a setup miss, which the
caller must report as its own failure rather than as a product verdict).
"""
import argparse
import json
import os
import re
import subprocess
import sys


def find_tool(name, explicit):
    if explicit:
        return explicit
    for candidate in (name, '/opt/homebrew/bin/' + name, '/usr/local/bin/' + name):
        if os.path.sep in candidate:
            if os.access(candidate, os.X_OK):
                return candidate
            continue
        found = subprocess.run(['/usr/bin/env', 'sh', '-c', 'command -v %s' % candidate],
                               capture_output=True, text=True).stdout.strip()
        if found:
            return found
    return None


def probe(ffprobe, path):
    out = subprocess.run([ffprobe, '-v', 'error', '-show_format', '-show_streams', '-of', 'json', path],
                         capture_output=True, text=True)
    if out.returncode != 0:
        raise SystemExit('EXPORT_CASE FAIL ffprobe cannot read %s: %s' % (path, out.stderr.strip()[:300]))
    return json.loads(out.stdout)


def luma(ffmpeg, path):
    """Per-frame mean luma, read back from the decoded file."""
    out = subprocess.run([ffmpeg, '-hide_banner', '-nostats', '-i', path, '-an',
                          '-vf', 'signalstats,metadata=mode=print:file=-', '-f', 'null', '-'],
                         capture_output=True, text=True)
    return [float(m) for m in re.findall(r'lavfi\.signalstats\.YAVG=([0-9.]+)', out.stdout + out.stderr)]


def peak(ffmpeg, path):
    out = subprocess.run([ffmpeg, '-hide_banner', '-nostats', '-i', path, '-vn', '-af', 'volumedetect',
                          '-f', 'null', '-'], capture_output=True, text=True)
    m = re.search(r'max_volume:\s*(-?[0-9.]+) dB', out.stdout + out.stderr)
    return float(m.group(1)) if m else None


def flashes(values, threshold=128.0):
    return [i for i, v in enumerate(values) if v > threshold]


def frame_md5(ffmpeg, path):
    """The md5 of every decoded video frame. Two files with the same list are the same picture, frame by frame."""
    out = subprocess.run([ffmpeg, '-hide_banner', '-nostats', '-i', path, '-an', '-f', 'framemd5', '-'],
                         capture_output=True, text=True)
    rows = []
    for line in (out.stdout + out.stderr).splitlines():
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        parts = [p for p in line.split(',') if p.strip()]
        if len(parts) >= 6:
            rows.append(parts[-1].strip())
    return rows


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--fixture', required=True)
    ap.add_argument('--produced', required=True)
    ap.add_argument('--ffmpeg', default='')
    ap.add_argument('--ffprobe', default='')
    ap.add_argument('--label', default='export case')
    ap.add_argument('--compare-against', default='',
                    help='a second produced file (the other frame path) to compare the picture against')
    a = ap.parse_args(argv)

    ffmpeg = find_tool('ffmpeg', a.ffmpeg)
    ffprobe = find_tool('ffprobe', a.ffprobe)
    for name, tool in (('ffmpeg', ffmpeg), ('ffprobe', ffprobe)):
        if not tool:
            print('EXPORT_CASE FAIL tools no %s (looked on PATH, /opt/homebrew/bin, /usr/local/bin)' % name)
            return 2
    for path in (a.fixture, a.produced):
        if not os.path.isfile(path) or os.path.getsize(path) == 0:
            print('EXPORT_CASE FAIL input %s is missing or empty' % path)
            return 2

    fails = []

    def check(name, ok, detail):
        print(('EXPORT_CASE PASS ' if ok else 'EXPORT_CASE FAIL ') + name + ' ' + detail)
        if not ok:
            fails.append(name)

    f = probe(ffprobe, a.fixture)
    p = probe(ffprobe, a.produced)
    f_video = [s for s in f['streams'] if s['codec_type'] == 'video']
    p_video = [s for s in p['streams'] if s['codec_type'] == 'video']
    p_audio = [s for s in p['streams'] if s['codec_type'] == 'audio']

    check('container', 'mov' in p['format'].get('format_name', ''),
          'format=%s' % p['format'].get('format_name', 'none'))
    check('video stream', len(p_video) == 1, 'count=%d' % len(p_video))
    if p_video and f_video:
        check('codec', p_video[0]['codec_name'] == 'h264', 'codec=%s' % p_video[0]['codec_name'])
        check('raster', p_video[0]['width'] == f_video[0]['width'] and p_video[0]['height'] == f_video[0]['height'],
              'produced=%sx%s fixture=%sx%s' % (p_video[0]['width'], p_video[0]['height'],
                                                f_video[0]['width'], f_video[0]['height']))
    else:
        check('codec', False, 'no video stream to compare')
        check('raster', False, 'no video stream to compare')
    check('audio stream', len(p_audio) >= 1,
          'count=%d codec=%s' % (len(p_audio), p_audio[0]['codec_name'] if p_audio else 'none'))

    try:
        f_dur = float(f['format']['duration'])
        p_dur = float(p['format']['duration'])
    except (KeyError, ValueError):
        check('duration', False, 'a duration is missing from one of the two files')
        f_dur = p_dur = 0.0
    else:
        check('duration', abs(p_dur - f_dur) <= 0.25,
              'produced=%.3fs fixture=%.3fs delta=%+.3fs' % (p_dur, f_dur, p_dur - f_dur))

    f_luma = luma(ffmpeg, a.fixture)
    p_luma = luma(ffmpeg, a.produced)
    f_flash = flashes(f_luma)
    p_flash = flashes(p_luma)
    check('frames', len(p_luma) >= max(len(f_luma) - 1, 1), 'produced=%d fixture=%d' % (len(p_luma), len(f_luma)))
    check('flash count', len(p_flash) == len(f_flash),
          'produced=%d fixture=%d at %s' % (len(p_flash), len(f_flash), p_flash[:8]))
    check('flash position', len(p_flash) == len(f_flash) and all(abs(x - y) <= 1 for x, y in zip(p_flash, f_flash)),
          'produced=%s fixture=%s' % (p_flash[:8], f_flash[:8]))
    contrast = (max(p_luma) - min(p_luma)) if p_luma else 0.0
    f_contrast = (max(f_luma) - min(f_luma)) if f_luma else 0.0
    check('contrast', contrast >= 100.0, 'produced max-min=%.2f fixture max-min=%.2f' % (contrast, f_contrast))
    peak_db = peak(ffmpeg, a.produced)
    check('audio present', peak_db is not None and peak_db > -50.0,
          'max_volume=%s dB' % ('unreadable' if peak_db is None else '%.1f' % peak_db))

    produced_bytes = os.path.getsize(a.produced)
    print('EXPORT_CASE %s %s produced=%s bytes=%d frames=%d' %
          ('OK' if not fails else 'RED', a.label, a.produced, produced_bytes, len(p_luma)))
    # The only per-frame bytes this path leaves on disk: the encoded output. Printed as a measurement so a
    # claim about per-frame cost never has to be extrapolated from a model.
    if p_luma:
        print('EXPORT_CASE measured output bytes=%d frames=%d bytes_per_frame=%.1f' %
              (produced_bytes, len(p_luma), produced_bytes / float(len(p_luma))))

    # The picture comparison the frame-path change is judged on: same container, same duration and the same
    # flash positions are already checked above for each file against the fixture; here the two files are
    # compared with each other frame by frame, and the measured PSNR is printed rather than a word.
    if a.compare_against:
        other = a.compare_against
        if not os.path.isfile(other) or os.path.getsize(other) == 0:
            print('EXPORT_CASE FAIL picture the comparison file is missing or empty: %s' % other)
            return 1
        # The owner's bar for a change to the frame path: the picture does not change at all. Not a threshold,
        # not a PSNR: every decoded frame's md5 is compared, and one differing frame holds the change.
        mine = frame_md5(ffmpeg, a.produced)
        theirs = frame_md5(ffmpeg, other)
        differing = [i for i in range(min(len(mine), len(theirs))) if mine[i] != theirs[i]]
        print('EXPORT_CASE measured picture frames=%d other_frames=%d differing=%d first_differing=%s' %
              (len(mine), len(theirs), len(differing), differing[:5] if differing else 'none'))
        check('picture frame count', len(mine) == len(theirs) and len(mine) > 0,
              'produced=%d other=%d' % (len(mine), len(theirs)))
        check('picture identical', not differing and len(mine) == len(theirs),
              'differing frames=%d of %d (bar: zero)' % (len(differing), min(len(mine), len(theirs))))
        print('EXPORT_CASE %s %s picture compare against %s' % ('OK' if not fails else 'RED', a.label, other))

    return 0 if not fails else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
