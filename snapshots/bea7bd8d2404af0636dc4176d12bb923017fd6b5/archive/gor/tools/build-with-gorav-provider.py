#!/usr/bin/env python3
"""Build using the locked private FFmpeg provider, never system/Homebrew headers.
Invoked by the normal updater and by the native gate. No downloads or app install.
"""
import fcntl
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import platform
import shlex
import subprocess
import sys
import tarfile
import time

ROOT = Path(__file__).resolve().parents[1]
PROVIDER = ROOT / 'Packages/gorav-provider'
LIBRARIES = ['libavformat', 'libavcodec', 'libswscale', 'libswresample', 'libavutil']
# native87 A0: provider archives must target the app's macOS floor. Without an
# explicit pin the host default leaks in (minos 26.0 members on a macOS 26
# builder) and the archives cannot link into a 13.0 deployment target.
DEPLOYMENT_TARGET = '13.0'
# native88: kill the X11/XCB/xlib autodetect probes at configure level. On a
# Homebrew macOS builder they pick up 26.0/15.0 dylibs, leak -lX11 into
# EXTRALIBS-avutil, and trip the audit gate. These names are exactly the
# EXTERNAL_AUTODETECT_LIBRARY_LIST entries of the locked FFmpeg configure
# (xlib, libxcb, libxcb_shm, libxcb_shape, libxcb_xfixes).
# The Swift build phase writes its own log so a stall leaves a record of how far
# it got. Fixed name under the package's .build (the scratch/product path) so the
# whole-update ticker can watch it without being told the scratch path.
BUILD_LOG = Path('.build/gorav-provider-build.log')
# Policy bound, not a measurement: the slowest cold run seen on the owner's Mac
# passed 520s without finishing, so the stop is set well above it.
# The provider build is the long pole: a cold build on the runner exceeded 1800 s (run 50427445438,
# 2026-12-19 05:29) and the step then reported failure with no code error in the log. The limit is
# now overridable, and the default is long enough for a cold build; a warm cache finishes far sooner.
BUILD_LIMIT_SECONDS = int(os.environ.get("GOR_PROVIDER_BUILD_LIMIT", "3600"))
DISABLE_AUTODETECT = ['--disable-xlib', '--disable-libxcb',
                      '--disable-libxcb-shm', '--disable-libxcb-shape',
                      '--disable-libxcb-xfixes']


# U1 (arch-196y): the provider of record is ffmpeg-7.1-full-codec per the engine
# ffmpeg-provider.lock (goreda/gorav@8786bfe3); the 8.0.1 cache is LEGACY, do
# not mix. Rollback stays intact: GORAV_PROVIDER=legacy-8.0.1 selects the old
# pinned inputs and reproduces the pre-U1 build exactly.
PROVIDERS = {
    '7.1-full-codec': ('ffmpeg-provider-source-lock-7.1.json',
                       'ffmpeg-7.1.tar.xz', 'ffmpeg-7.1-flags.txt'),
    'legacy-8.0.1': ('ffmpeg-provider-source-lock.json',
                     'ffmpeg-894da5ca-refetch.tar.xz', 'ffmpeg-flags.txt'),
}
PROVIDER_NAME = os.environ.get('GORAV_PROVIDER', '7.1-full-codec')
if PROVIDER_NAME not in PROVIDERS:
    raise RuntimeError('unknown GORAV_PROVIDER: ' + PROVIDER_NAME)


def output(args):
    return subprocess.check_output(args, text=True).strip()


# G-050j: the guard is proven in the source by the digest chain above; these three reads say
# whether it also reached the object the app links. They are evidence, not a gate: the source
# digest is the structural proof, so a miss prints loudly without failing the build.
def report_guard_in_object(source, lock):
    needle = lock.get('patch_guard_string')
    symbol = lock.get('patch_guard_symbol')
    if not needle:
        return
    library = source / 'libavformat' / 'libavformat.a'
    tag = bytes.fromhex(lock.get('patch_guard_byte_tag', '08ada7b7').replace(' ', ''))
    text = subprocess.run(['strings', '-a', str(library)], text=True,
                          capture_output=True).stdout
    table = subprocess.run(['nm', '-a', str(library)], text=True,
                           capture_output=True).stdout
    found = {'string': needle in text,
             'symbol': bool(symbol) and any(line.split()[-1:] == [symbol]
                                            for line in table.splitlines()),
             'bytes': tag in library.read_bytes()}
    for name, ok in sorted(found.items()):
        print('gorav private FFmpeg: guard in object: %-6s %s' % (name, 'yes' if ok else 'NO'),
              flush=True)
    if not all(found.values()):
        print('gorav private FFmpeg: WARNING guard not fully visible in %s; source digest %s and '
              'the source guard are the structural proof'
              % (library.name, lock.get('http_c_sha256', '')[:16]), flush=True)


def provision():
    lock_name, tar_name, flags_name = PROVIDERS[PROVIDER_NAME]
    lock = json.loads((PROVIDER / lock_name).read_text())
    tar = PROVIDER / tar_name
    flags = PROVIDER / flags_name
    for path, key in [(tar, 'tarball_sha256'), (flags, 'flags_sha256')]:
        if hashlib.sha256(path.read_bytes()).hexdigest() != lock[key]:
            raise RuntimeError('locked private FFmpeg input mismatch: ' + path.name)
    source_id = lock.get('source_commit') or ('ffmpeg-' + lock['source_version'])
    identity = {'provider': PROVIDER_NAME,
                'source': source_id, 'tar': lock['tarball_sha256'],
                'flags': lock['flags_sha256'], 'arch': platform.machine(),
                'system': platform.system(), 'clang': output(['clang', '--version']),
                'swift': output(['swift', '--version']),
                # G-050j: the provider patch is part of what this cache holds. Without these two
                # keys a fixed provider would keep hitting the old, unpatched cache entry.
                'patch': lock.get('patch_sha256', ''),
                'http_c': lock.get('http_c_sha256', '')}
    if platform.system() == 'Darwin':
        identity.update(sdk=output(['xcrun', '--show-sdk-version']),
                        sdk_path=output(['xcrun', '--show-sdk-path']),
                        deployment_target=DEPLOYMENT_TARGET,
                        disable_autodetect=DISABLE_AUTODETECT)
    key = hashlib.sha256(json.dumps(identity, sort_keys=True).encode()).hexdigest()[:24]
    # Build artifacts are deliberately outside delivered Packages and rollback snapshots.
    cache = ROOT / '.build/gorav-provider' / key
    cache.mkdir(parents=True, exist_ok=True)
    with (cache / 'build.lock').open('a') as mutex:
        fcntl.flock(mutex, fcntl.LOCK_EX)
        with tarfile.open(tar) as archive:
            members = archive.getmembers()
            for member in members:
                name = PurePosixPath(member.name)
                if name.is_absolute() or '..' in name.parts:
                    raise RuntimeError('unsafe provider tar path')
                if member.issym() or member.islnk():
                    link = PurePosixPath(member.linkname)
                    if link.is_absolute() or '..' in link.parts:
                        raise RuntimeError('unsafe provider tar link')
            tops = {PurePosixPath(m.name).parts[0] for m in members if PurePosixPath(m.name).parts}
            if len(tops) != 1:
                raise RuntimeError('provider tar must have one top-level directory')
            source = cache / tops.pop()
            if not source.exists():
                archive.extractall(cache)
        # G-050j: the provider patch is applied by the ONE shared step, carried into this tree by
        # tools/sync-gorav-vendor.py, and this build refuses to configure a source that does not
        # carry the guard. Two gates before configure: the two locks agree, and the source has the
        # marker. A build path that skips either fails here instead of shipping an unpatched provider.
        if PROVIDER_NAME == '7.1-full-codec':
            subprocess.run([str(ROOT / 'tools/check-provider-patch-lock.sh')], check=True)
            shared = ROOT / 'Packages/gorav/archive/kits/ffmpeg-configure-diff/apply-provider-patch.sh'
            if not shared.is_file():
                raise RuntimeError('provider patch step missing: ' + str(shared))
            # Exit 4 is the script's "guard already present": the extracted tree is reused whenever
            # the cache key matches, so the second build in the same cache must not fail here.
            applied = subprocess.run([str(shared), str(source), str(PROVIDER / lock_name)])
            if applied.returncode not in (0, 4):
                raise RuntimeError('provider patch step failed: %s (exit %d)'
                                   % (shared.name, applied.returncode))
            if 'gorav G-050j' not in (source / 'libavformat/http.c').read_text():
                raise RuntimeError('provider source has no G-050j guard: refusing to build')
        configure = shlex.split(next(line for line in flags.read_text().splitlines()
                                     if line.startswith('./configure ')))
        configure = [arg.replace('--cc=gcc', '--cc=clang') for arg in configure]
        env = os.environ.copy()
        if platform.system() == 'Darwin':
            env['MACOSX_DEPLOYMENT_TARGET'] = DEPLOYMENT_TARGET
            configure += ['--extra-cflags=-mmacosx-version-min=' + DEPLOYMENT_TARGET,
                          '--extra-ldflags=-mmacosx-version-min=' + DEPLOYMENT_TARGET]
            configure += DISABLE_AUTODETECT
        # G-050j: the provider step must say which of the two it did. A green build that never
        # ran this script reads exactly like a green build that proved the guard; on 2026-12-13
        # the receipt was green on a commit whose merge-queue build failed the guard check.
        print('provider: %s' % ('cache-hit' if (source / 'ffbuild/config.mak').exists() else 'rebuilt'),
              flush=True)
        if not (source / 'ffbuild/config.mak').exists():
            print('gorav private FFmpeg: configure pinned source', flush=True)
            subprocess.run(configure, cwd=source, check=True, env=env)
        print('gorav private FFmpeg: build/cache check', flush=True)
        subprocess.run(['make', '-j2'], cwd=source, check=True, env=env)
        assert (source / 'libavformat/avformat.h').is_file()
        assert all((source / name / (name + '.a')).is_file() for name in LIBRARIES)
        report_guard_in_object(source, lock)
        (cache / 'identity.json').write_text(json.dumps(identity, indent=2) + '\n')
        (cache / 'ready.json').write_text(json.dumps({name: hashlib.sha256(
            (source / name / (name + '.a')).read_bytes()).hexdigest() for name in LIBRARIES}, indent=2) + '\n')
    return source


def main():
    source = provision()
    args = ['-Xcc', '-I' + str(source)]
    for name in LIBRARIES:
        args += ['-Xlinker', '-L' + str(source / name)]
    print('gorav private FFmpeg: headers+libraries verified; invoking Swift build', flush=True)
    # build.sh retains its original scratch/product/log/failure behavior.
    # Block dia-20261207-1545 D(b): the compile runs at background priority (taskpolicy -b) with at most 4 jobs, so a build cannot take the whole
    # machine; the owner's Mac reached 98.4 C at 85-90 percent load. Falls back to the plain command where taskpolicy is absent.
    cmd = ['swift', 'build'] + sys.argv[1:] + args
    if '-j' not in cmd and '--jobs' not in cmd:
        jobs = os.environ.get('GOR_BUILD_JOBS', '4')
        cmd += ['-j', jobs if jobs.isdigit() and int(jobs) > 0 else '4']
    # Default unchanged: background QoS and 4 jobs, the thermal rule of 2026-12-07 (98.4 C at 85-90 %).
    # GOR_BUILD_PRIORITY=default runs the identical build without the taskpolicy wrapper, so what that
    # throttle costs is one run away from being measured instead of argued about.
    if os.path.exists('/usr/sbin/taskpolicy') and os.environ.get('GOR_BUILD_PRIORITY', 'background') != 'default':
        cmd = ['/usr/sbin/taskpolicy', '-b'] + cmd
    return run_logged(cmd)


def build_log_path(argv):
    """Where this phase writes its log: <package-path>/.build/gorav-provider-build.log."""
    for i, arg in enumerate(argv):
        if arg == '--package-path' and i + 1 < len(argv):
            return Path(argv[i + 1]) / BUILD_LOG
        if arg.startswith('--package-path='):
            return Path(arg.split('=', 1)[1]) / BUILD_LOG
    return ROOT / BUILD_LOG


def register_step(entry):
    """Put this phase in the step table so its start and limit are visible.

    Best effort on purpose: a broken state file must never stop a build.
    """
    try:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import gor_step
        gor_step.state_update(os.getpid(), entry)
    except Exception:
        pass


def step_plan():
    """(typical_seconds, hard_limit, basis) for this step, learned from this Mac's own history.

    The heartbeat said 'usual no timing yet' on every run: the step table and the history file
    already existed, and this phase never filled them in. A build that goes quiet for ten minutes
    then reads exactly like a hang, which is how the owner read it on 2026-12-19.
    Never raises: a missing history or a broken seed file just means no estimate."""
    try:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import gor_step
        typical, limit, basis = gor_step.plan('gorav provider build')
        return typical, int(max(BUILD_LIMIT_SECONDS, limit)), basis
    except Exception:
        return None, BUILD_LIMIT_SECONDS, 'no history readable; the policy limit stands'


def run_logged(cmd):
    """Run the Swift build with every output line going to a log file.

    Until now this output went to the caller's stdout and nowhere else, and a
    caller that discards it leaves no record: a build stuck at 40 percent looks
    exactly like a build that never started. Each line is written to the log and
    flushed immediately, then echoed to stdout so the caller keeps its behavior.
    The phase is registered in the step table with its start and limit; past the
    limit the child is stopped and the caller gets a non-zero status instead of
    a silent wait.
    """
    log = build_log_path(sys.argv[1:])
    try:
        log.parent.mkdir(parents=True, exist_ok=True)
        out = open(log, 'a', encoding='utf-8', errors='replace')
    except OSError:
        return subprocess.run(cmd).returncode
    started = time.time()
    typical, limit, basis = step_plan()
    out.write('=== %s gorav provider build start: %s (limit %ds; usual %s: %s) ===\n'
              % (time.strftime('%Y-%m-%dT%H:%M:%S'), ' '.join(cmd), limit,
                 (str(int(typical)) + 's') if typical else 'unknown', basis))
    out.flush()
    register_step({'label': 'gorav provider build', 't0': started,
                   'typical': typical, 'limit': limit})
    child = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                             text=True, bufsize=1, errors='replace')
    stopped = False
    code = 1
    for line in child.stdout:
        out.write(line)
        out.flush()
        sys.stdout.write(line)
        sys.stdout.flush()
        if time.time() - started > BUILD_LIMIT_SECONDS:
            child.kill()
            stopped = True
            code = 124
            break
    child.wait()
    if not stopped:
        code = child.returncode
    register_step(None)
    if stopped:
        out.write('=== stopped at the %ds limit ===\n' % BUILD_LIMIT_SECONDS)
        out.flush()
        sys.stderr.write('gorav provider build: stopped at the %ds limit; log: %s\n'
                         % (BUILD_LIMIT_SECONDS, log))
        sys.stderr.flush()
    else:
        out.write('=== exit %d after %ds ===\n' % (code, int(time.time() - started)))
        out.flush()
    try:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import gor_step
        gor_step.record('gorav provider build', time.time() - started, code)
    except Exception:
        pass
    out.close()
    return code


if __name__ == '__main__':
    raise SystemExit(main())
