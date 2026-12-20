#!/usr/bin/env python3
"""Read the shipped mpv's version line and warn when it is older than the option floor.

Why: Resources/vendor/mpv/mpv.conf line 67 sets sub-line-spacing=-15, and that option only exists from
mpv 0.40.0. Below the floor mpv does not know the option, logs "Error parsing option" and the value
never reaches libass, so the line goes dead silently. The shipped binary
(Resources/vendor/mpv/bin/mpv) is not tracked in this repository and no file pins its version
(docs/VENDOR.md), so a vendor swap can drop below the floor with nothing else noticing.

This step prints exactly one line and never blocks a build (build.sh calls it with || true).
Exit 0: at or above the floor, or the version line cannot be read (unknown is not a failure).
Exit 1: below the floor, so a caller that wants the verdict can see it.
usage: gor_mpv_version.py "<first line of mpv --version>" [--min 0.40.0]
"""
import re
import sys

FLOOR = (0, 40, 0)


def parse(line):
    match = re.match(r'^mpv\s+v?(\d+(?:\.\d+)*)', (line or '').strip())
    if match is None:
        return None
    return tuple(int(part) for part in match.group(1).split('.'))


def at_least(version, floor):
    width = max(len(version), len(floor))
    padded = version + (0,) * (width - len(version))
    return padded >= floor + (0,) * (width - len(floor))


def main(argv):
    args = list(argv)
    if not args or args[0] in ('-h', '--help'):
        print(__doc__.strip().splitlines()[-1])
        return 2
    floor = FLOOR
    if '--min' in args:
        index = args.index('--min')
        floor = tuple(int(part) for part in args[index + 1].split('.'))
        del args[index:index + 2]
    line = ' '.join(args)
    floor_text = '.'.join(str(part) for part in floor)
    version = parse(line)
    if version is None:
        print('mpv version unreadable from %r: cannot tell whether mpv.conf sub-line-spacing=-15 is '
              'recognized, and it needs %s or newer' % (line, floor_text))
        return 0
    text = '.'.join(str(part) for part in version)
    if at_least(version, floor):
        print('mpv version %s is at or above the %s floor that mpv.conf sub-line-spacing=-15 needs'
              % (text, floor_text))
        return 0
    print('mpv version %s is older than %s: mpv.conf sub-line-spacing=-15 is not recognized, the value '
          'never reaches libass, and no file pins this version' % (text, floor_text))
    return 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
