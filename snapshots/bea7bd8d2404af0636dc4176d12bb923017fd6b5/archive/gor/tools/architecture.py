"""Generated inventory, A2 checks and count-ratcheted architecture debt.

The compiler enforces product boundaries. This supplementary gate reports legacy
violations honestly; report mode preserves the architecture assessment exit status.
"""
def _threed_split():
    import importlib.util as _iu, pathlib as _pl
    _d = _pl.Path(__file__).resolve().parent
    while not (_d / 'Tests/Structure/threed_split.py').exists():
        assert _d != _d.parent, 'Tests/Structure/threed_split.py not found'
        _d = _d.parent
    _s = _iu.spec_from_file_location('threed_split', _d / 'Tests/Structure/threed_split.py')
    _m = _iu.module_from_spec(_s); _s.loader.exec_module(_m); return _m
import argparse
import fnmatch
import csv
import hashlib
import os
import json
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = 'architecture/manifest.tsv'
BASELINE = 'architecture/arch-baseline.tsv'
DELIVERY = 'architecture/delivery.tsv'
POLICY = 'architecture/policy.tsv'
UPDATE_FINDINGS = 'architecture/update-findings.tsv'
UPDATE_RUNTIME_FINDINGS = '.gor-update-findings.tsv'
HEADER = ['path', 'kind', 'current target', 'lines']
INTERNAL = ['path', 'kind', 'current target', 'planned target', 'responsibility', 'lines', 'flags']
ALLOWED = {
    'GorCore': set(), 'GorPlaybackModel': {'GorCore'},
    **{n: {'GorCore', 'GorPlaybackModel'} for n in ['GorSubtitles', 'GorStereo', 'GorFit', 'GorSources', 'GorEffectsModel', 'GorCaptureModel']},
    'GorSubtitlesUI': {'GorSubtitles', 'GorCore'}, 'GorStereoUI': {'GorStereo', 'GorCore'},
    'GorPlatformMac': {'GorCore', 'GorPlaybackModel'},
    'GorMPVBackend': {'GorCore', 'GorPlaybackModel'},
    'GorAVBackend': {'GorCore', 'GorPlaybackModel', 'GorAV'},
}
ALLOWED['GorUI'] = set(ALLOWED) - {'GorPlatformMac', 'GorMPVBackend', 'GorAVBackend'}
# GorAVEmbeddedShell: deliberate native87 embed architecture (architect verdict
# 2026-11-15); the facade re-route is a separate refactor, not gate noise.
ALLOWED['gor'] = set(ALLOWED) | {'GorUI', 'GorAVEmbeddedShell'}
# GorAVCore is the renderer-neutral lower shared contract: the gor target may import it (thin
# producer/adapter -> Core). This opens ONLY GorAVCore: GorAVMetalPresenter, GorAVPlaybackCore and
# every other backend/native module stay refused for the gor target.
ALLOWED['gor'] = ALLOWED['gor'] | {'GorAVCore', 'gorencode'}  # gorencode: deliberate provider C shim (PRODUCT_C pinned); gor links it only when GOR_EXPORT_PREFIX/LINK are set
ARCHIVED = {'work', 'deliveries', 'harness', 'harness-recovery', 'history', 'candidates', 'custody', 'test-kits', 'test-logs', 'evidence', 'research', 'studies', 'zips', 'intel-port', 'subtitle-bugs-handoff', 'src', 'var', 'wt'}
UNIT_HEADER = re.compile(r'^// MARK: - (.+\.swift)\s*$')
MPV = re.compile(r'\b(?:MPVCommand|ipcCommand|IPCClient|PersistentEventConnection)\b|mpv\.conf', re.I)

# arch-199bv Engine station: nine files moved byte-identical from their backend
# folders. This CLOSED map preserves each moved file's immediately prior source
# path for path-sensitive rule evaluation only. It grants no new import or
# token authority: ALLOWED tables, current-target derivation and all import
# checks keep evaluating the actual current path/target. An Engine file absent
# from this map inherits NO backend exemption.
ENGINE_LEGACY_PATHS = {
    'Sources/gor/Engine/MPVCommand.swift': 'Sources/gor/GorMPVBackend/MPVCommand.swift',
    'Sources/gor/Engine/GorAVAppGate.swift': 'Sources/gor/GorAVBackend/GorAVAppGate.swift',
    'Sources/gor/Engine/GorAVHostMotion.swift': 'Sources/gor/GorAVBackend/GorAVHostMotion.swift',
    'Sources/gor/Engine/GorAVHostWindow.swift': 'Sources/gor/GorAVBackend/GorAVHostWindow.swift',
    'Sources/gor/Engine/GorAVLocalOffer.swift': 'Sources/gor/GorAVBackend/GorAVLocalOffer.swift',
    'Sources/gor/Engine/GorAVNativeGate.swift': 'Sources/gor/GorAVBackend/GorAVNativeGate.swift',
    'Sources/gor/Engine/GorAVPlayerHost.swift': 'Sources/gor/GorAVBackend/GorAVPlayerHost.swift',
    'Sources/gor/Engine/GorAVPostOpenFallback.swift': 'Sources/gor/GorAVBackend/GorAVPostOpenFallback.swift',
    'Sources/gor/Engine/GorAVStreamAdmission.swift': 'Sources/gor/GorAVBackend/GorAVStreamAdmission.swift',
}
SCRIPT = {'.sh', '.py'}
# Exact product C sources of the provider-enabled gorencode target: delivered and checksummed, never inferred from a suffix.
PRODUCT_C = {'Sources/gorencode/gor_export.c', 'Sources/gorencode/include/gor_export.h'}


# whisper-cpp-src is the vendor source snapshot the whisper build reads. It was the one tree the
# repository carries, the manifest and policy already cover, and the delivery record could never
# describe, so the installer never wrote it: the owner's 2026-12-12 scan measured its two files at
# bulk digest e7fa9c1b against the reviewed 3cf976ce, which is what the repository's bytes hash to.
# In the envelope, the installed copy is the delivered copy.
DEPLOY_ROOTS = {'Sources', 'Packages', 'Tests', 'Resources', 'scripts', 'tools',
                'architecture', 'docs', 'plan', 'selftest-fixtures', 'whisper-cpp-src'}
DEPLOY_FILES = {'models/models.lock.tsv', 'Package.swift', 'build.sh', 'gor-selftest.sh', 'gor-capture-channel.py',
                'ffmpeg-provider.lock', '.swift-format'}


def deployed(path):
    return path in DEPLOY_FILES or Path(path).parts[0] in DEPLOY_ROOTS


# A generated row stays out of the update's integrity envelope unless the update itself
# reads it. The emitter and the manifest gate must agree on this set: when they disagree,
# a file the install writes is never checksummed and an added file goes unnoticed.
ENVELOPE_GENERATED_KEEP = {'docs/CHANGELOG.md', 'docs/ARCHITECTURE.md', 'docs/HANDOFF.md',
                           'docs/MEMORY.md', 'docs/VENDOR.md', 'docs/CHANGELOG-source-coverage.md',
                           '.swift-format', 'ffmpeg-provider.lock', 'Package.swift', 'Packages/.keep',
                           'Tests/Architecture/prior-installer.sh', 'models/models.lock.tsv',
                           # The build reads these and the record has carried them: dropping their rows
                           # hides a delivered file behind a "clean" record (owner order 2026-12-13).
                           'Packages/gorav/source-lock.json',
                           'Packages/gorav/Sources/hud-state-tests/hud-fixture.json',
                           'Packages/gorav/Sources/hud-state-tests/hud-vectors.json',
                           'Packages/gorav/Sources/hud-state-tests/lua-harness.lua',
                           'Packages/gorav/Sources/hud-state-tests/test_launch_state_request.lua',
                           'Packages/gorav/archive/kits/ffmpeg-configure-diff/gorav-7.1-http-redirect-crosshost.patch',
                           'Packages/gorav/archive/kits/ffmpeg-configure-diff/provider-patch.lock.json'}


def enveloped(path, kind):
    """Whether delivery.tsv must carry a row for this file."""
    if path == DELIVERY or not deployed(path):
        return False
    return kind != 'generated' or path.startswith(('architecture/', 'docs/adr/')) or path in ENVELOPE_GENERATED_KEEP


def installed_overlay(root):
    result = subprocess.run(['git', '-C', str(root), 'rev-parse', '--show-toplevel'], capture_output=True, text=True)
    return result.returncode != 0


# tracked() is called more than once in a run; the advisory names the same paths each time, so it is said once.
_OUTSIDE_REPORTED = set()


def delivery_record_state(root):
    """('ok', paths) when the record parses, ('absent', set()) when there is none, ('unreadable', set()) when it does not.

    The verdict carries this too, not only the warning line: with no record the inventory falls back to every
    file under the deploy roots, so unmapped and the policy counts describe the disk instead of the delivered
    tree, and a reader who sees only the numbers would take them for this tree's.
    """
    path = root / DELIVERY
    if not path.is_file():
        return 'absent', set()
    try:
        with path.open() as handle:
            rows = list(csv.DictReader(handle, delimiter='\t'))
    except (OSError, csv.Error):
        return 'unreadable', set()
    # A row with a path but no sha256 cannot be verified against anything, so a record carrying one is not a
    # record: a truncated write must not pass as a shorter delivery.
    paths = {row['path'] for row in rows if row.get('path') and row.get('sha256')}
    if not paths or len(paths) != sum(1 for row in rows if row.get('path')):
        return 'unreadable', set()
    return 'ok', paths


def delivered_record(root):
    """Paths the delivery record carries: the tree this install was made from."""
    return delivery_record_state(root)[1]


def tracked(root, include_untracked=True):
    """The delivered inventory, enumerated identically in every shape.

    A git checkout used to enumerate every tracked file (14115 on the 2026-12-10 delivery) while a plain
    extraction enumerated only the record's deployed rows (2689): the same bytes produced two inventories,
    two rule sets and two verdicts. Both shapes now enumerate the delivery record plus any new product
    file the record does not list yet, so a file cannot be invisible in one shape and unreviewed in the
    other."""
    def skip(name):
        # Finder and archive droppings are not source and can never carry a reviewed policy row:
        # the owner's 2026-12-11 13:09 scan reported three .DS_Store files as unreviewed policy.
        if Path(name).name in {'.DS_Store', '.localized', 'Thumbs.db', 'desktop.ini'}:
            return True
        return '__pycache__' in name or name.endswith('.pyc') or '.build' in Path(name).parts or Path(name).parts[0].startswith('.gor-')
    known = set()
    if (root / MANIFEST).is_file():
        with (root / MANIFEST).open() as handle:
            known = {row['path'] for row in csv.DictReader(handle, delimiter='\t')}
    def visible(name):
        return name in known or deployed(name)
    # include_untracked=False is what emit uses (owner 2026-12-17 10:43): a file that is in the working tree
    # but not in the index is a scratch file, and recording a delivery row for it wrote a row the tree could
    # not carry - the row then read "not committed" and broke the delivery check, and deleting the row by hand
    # hid the cause. Emission records the index; the caller names what it left out, and push-gate still reports
    # a committed file that has no row.
    listing = ['git', '-C', str(root), 'ls-files', '-z', '--cached', '.'] if not include_untracked else \
        ['git', '-C', str(root), 'ls-files', '-z', '--cached', '--others', '--exclude-standard', '.']
    result = subprocess.run(listing, capture_output=True)
    if result.returncode == 0:
        return sorted({n for n in result.stdout.decode().split('\0')
                       if n and visible(n) and not skip(n) and ((root / n).is_file() or (root / n).is_symlink())})
    # Installed overlay: the declared record is authoritative, and a new product file is added so that it
    # is reviewed instead of silently ignored (the installed tree carries private logs and local models).
    names = {n for n in known if (root / n).is_file() or (root / n).is_symlink()}
    # An installed tree carries files the delivery never shipped: leftovers of earlier installs, files a
    # previous update wrote, anything dropped under a deploy root by hand. Inventorying them made the
    # comparison describe the disk instead of the delivered tree - the owner's 2026-12-12 run reported
    # unmapped=21333 with files=12665 against a delivery of 2647 rows - and it buried a real install gap in
    # that noise: a delivered file missing from disk cost one path among ten thousand. The comparison is the
    # manifest against the delivered deploy roots, so a path the record does not carry is not inventoried; it
    # is counted and named once, outside the verdict.
    record = delivered_record(root)
    outside = []
    for base in sorted(DEPLOY_ROOTS):
        top = root / base
        if not top.is_dir():
            continue
        for path in top.rglob('*'):
            rel = path.relative_to(root).as_posix()
            if rel in names or skip(rel) or not deployed(rel):
                continue
            if not (path.is_file() or path.is_symlink()):
                continue
            if record and rel not in record:
                outside.append(rel)
                continue
            names.add(rel)
    for rel in sorted(DEPLOY_FILES):
        if rel not in names and (root / rel).is_file() and not (record and rel not in record):
            names.add(rel)
    if outside and str(root.resolve()) not in _OUTSIDE_REPORTED:
        _OUTSIDE_REPORTED.add(str(root.resolve()))
        print('installed, not delivered (not inventoried, so not compared): %d path(s) under the deploy roots the delivery record does not carry; first %d:' % (len(outside), min(5, len(outside))))
        for rel in sorted(outside)[:5]:
            print('  %s' % rel)
    return sorted(names)


def kind(path):
    p = Path(path)
    if p.parts[0] in ARCHIVED or p.parts[0] in {'docs', 'design', 'engine', 'plan', 'manifests'}:
        return 'generated'
    if 'vendor' in p.parts or p.parts[0] == 'whisper-cpp-src':
        return 'vendor'
    # The vendored engine is the same kind of payload as Resources/vendor: a refresh owns its bytes and
    # the pin/lock check them. Classifying it as our source asked for a reviewed policy row per file, so
    # a restructure inside Packages/gorav (2026-12-17: BridgeDemux moved out of Tests/labs) came out as
    # "unreviewed policy" for files nobody reviewed and nobody should.
    if len(p.parts) > 1 and p.parts[0] == 'Packages' and p.parts[1] == 'gorav':
        return 'vendor'
    if path in PRODUCT_C:
        return 'product-c'
    if path == 'build.sh':
        return 'updater'
    if p.parts[0] in {'tools', 'scripts'} or path == 'gor-capture-channel.py':
        return 'gate' if ('arch' in path or 'model-tests' in path) else 'build-tool'
    if p.parts[0] == 'Tests':
        return 'dev-tool'
    if p.suffix == '.swift':
        return 'swift'
    if p.suffix in SCRIPT:
        return 'script'
    if p.parts[0] in {'Resources', 'selftest-fixtures', 'fixtures'}:
        return 'runtime-asset'
    return 'generated'


def destination(path):
    name = Path(path).stem
    if name in {'PlayerProtocol', 'MPVCommand'}:
        return ('GorPlaybackModel' if name == 'PlayerProtocol' else 'GorMPVBackend', 'M2' if name == 'PlayerProtocol' else 'M5')
    if '/Stereo/' in path:
        return 'GorStereo', 'M3'
    if name in {'GorFit', 'SourcePixelCrop'}:
        return 'GorFit', 'M3'
    if 'Subtitle' in name or name == 'LiveCaptionController':
        return ('GorSubtitlesUI' if name == 'SubtitleView' else 'GorSubtitles', 'M4')
    if name in {'IPTV', 'CDPSession', 'ArchiveLibrary', 'ArchiveRandom', 'MagnetBrowser', 'MegaStreamManager', 'MusicController', 'TorrentManager', 'TransferResolver'}:
        return 'GorSources', 'M7'
    if name == 'AdaptiveColor':
        return 'GorEffectsModel', 'M7'
    if name in {'ScreenCaptureEngine', 'Diag', 'MenuActions', 'GORResources', 'PanelFocus', 'PanelFocusTraversal', 'QuitChildKiller'}:
        return 'GorPlatformMac', 'M6'
    return ('gor' if name in {'main', 'BuildID', 'AppDelegate'} else 'GorUI'), 'M6'


class TargetGraph(dict):
    """Display target paths plus package-scoped compiler membership, never privileges by directory."""
    def __init__(self):
        super().__init__()
        self.members = []
        self.complete = True

    def excluded_by(self, path):
        """Targets whose manifest `exclude:` lists this exact path or a parent dir of it.
        Seen as an 'excluded source' class only: not a compiler member, not test/build
        coverage, not a live owner."""
        result = []
        if Path(path).suffix != '.swift':
            return result
        for target in self.members:
            prefix = target['path']
            if not path.startswith(prefix + '/'):
                continue
            relative = path[len(prefix) + 1:]
            if any(relative == item or relative.startswith(item.rstrip('/') + '/') for item in target['exclude']):
                result.append(target)
        return result

    def standalone_package(self, root, path):
        """Nested standalone SwiftPM package that owns this source in the exact standalone registry
        (architecture/standalone-ownership.json). Fail-closed: the file bytes must hash to the recorded
        candidate sha and the package manifest must hash to the recorded manifest sha. Never a root
        graph member, never compiler/test coverage. Root ownership of the same file is rejected by the
        existing overlap rule (owners is non-empty there)."""
        if Path(path).suffix != '.swift':
            return None
        registry = getattr(self, '_standalone', None)
        if registry is None:
            registry = {}
            try:
                doc = json.loads((Path(root) / 'architecture/standalone-ownership.json').read_text())
                for rec in doc.get('packages', []):
                    if rec.get('status') != 'DUMP_TARGET_LIST_MATCH' or not isinstance(rec.get('package_path'), str):
                        continue
                    manifest = Path(root) / rec['package_path'] / 'Package.swift'
                    if not manifest.is_file() or hashlib.sha256(manifest.read_bytes()).hexdigest() != rec.get('manifest_sha256'):
                        continue
                    for cand in rec.get('declared_source_candidates', []):
                        file = Path(root) / str(cand.get('path'))
                        if file.is_file() and hashlib.sha256(file.read_bytes()).hexdigest() == cand.get('sha256'):
                            registry[cand['path']] = rec['package_path']
            except (OSError, ValueError, TypeError, AttributeError):
                registry = {}
            self._standalone = registry
        return registry.get(path)

    def standalone_runner(self, root, path):
        """Standalone source whose registry record is RUNNER_VERIFIED and exact: source/compiled_with
        file sha, runner sha, runner source list == source + compiled_with, every runner path resolves,
        coverage NOT_RUN. COMMAND UNVERIFIED stays true: this is a runner-exists class, never coverage,
        never a root owner (root overlap is rejected earlier). Any drift or load error returns None."""
        if Path(path).suffix != '.swift':
            return None
        cache = getattr(self, '_standalone_runner', None)
        if cache is None:
            cache = {}
            try:
                import importlib.util as _ilu
                spec = _ilu.spec_from_file_location('standalone_ownership_for_arch', Path(__file__).resolve().parent / 'standalone_ownership.py')
                so = _ilu.module_from_spec(spec); spec.loader.exec_module(so)
                doc = json.loads((Path(root) / 'architecture/standalone-ownership.json').read_text())
                def sha_ok(rel, want):
                    f = Path(root) / str(rel)
                    return f.is_file() and hashlib.sha256(f.read_bytes()).hexdigest() == want
                for rec in doc.get('standalone', []):
                    if rec.get('status') != 'RUNNER_VERIFIED' or rec.get('coverage') != {'state': 'NOT_RUN', 'receipt': None}:
                        continue
                    srcs = rec.get('source_files', []); comp = rec.get('compiled_with', [])
                    if not srcs or not rec.get('runner_path') or not rec.get('runner_root'):
                        continue
                    if not all(sha_ok(f.get('path'), f.get('sha256')) for f in srcs + comp):
                        continue
                    if not sha_ok(rec['runner_path'], rec.get('runner_sha256')):
                        continue
                    known = sorted(f['path'] for f in srcs + comp)
                    if sorted(rec.get('runner_sources', [])) != known:
                        continue
                    ok, bad, unknown = so.runner_refs(Path(root), rec)
                    if bad or unknown or sorted(ok) != known:
                        continue
                    for f in srcs:
                        cache[f['path']] = rec['id']
            except Exception:
                cache = {}
            self._standalone_runner = cache
        return cache.get(path)

    def owners(self, path):
        result = []
        if Path(path).suffix != '.swift':
            return result
        for target in self.members:
            prefix = target['path']
            if not path.startswith(prefix + '/'):
                continue
            relative = path[len(prefix) + 1:]
            def inside(item):
                return relative == item or relative.startswith(item.rstrip('/') + '/')
            if any(inside(item) for item in target['exclude'] + target['resources']):
                continue
            if target['sources'] is not None and not any(inside(item) for item in target['sources']):
                continue
            result.append(target)
        return result


# Target-declaring build configuration. Package.swift:28-58 appends gorencode, gorLibavTests and
# gorExportE2ETests to the root package only when the provider is enabled through these variables, so a
# graph read with them set has three targets more than the delivered default - the same tree, a different
# answer, depending on the caller's shell. The assessment reads the delivered default and says so.
PROVIDER_ENV = ('GOR_EXPORT_PREFIX', 'GOR_EXPORT_LINK')


def provider_configuration():
    """The provider variables this shell sets, in a stable order."""
    return [name for name in PROVIDER_ENV if os.environ.get(name)]


def graph_environment():
    """The environment the package manifests are read in: this shell minus the provider variables."""
    return {k: v for k, v in os.environ.items() if k not in PROVIDER_ENV}


def graph(root, stray=()):
    root = root.resolve()
    stray = {Path(p).as_posix() for p in stray}
    targets, errors = TargetGraph(), []
    # Follow only declared in-tree local packages. Unrelated manifests cannot
    # lend their target identities or dependencies to a source file.
    pending, packages = [root / 'Package.swift'], {}
    while pending:
        package = pending.pop(0).resolve()
        if package in packages:
            continue
        try:
            package.relative_to(root)
        except ValueError:
            errors.append('local package outside scan root: ' + str(package))
            targets.complete = False
            continue
        if package.relative_to(root).as_posix() in stray:
            continue   # leftover package the delivery record does not carry: advisory, not a finding
        if not package.is_file():
            errors.append('declared local Package.swift missing: ' + str(package.relative_to(root)))
            targets.complete = False
            continue
        try:
            proc = subprocess.run([os.environ.get('ARCH_SWIFT', 'swift'), 'package', '--package-path', str(package.parent), 'dump-package'],
                                  capture_output=True, text=True, env=graph_environment())
        except OSError as error:
            errors.append('swift unavailable: ' + type(error).__name__ + '; compiler graph NOT_RUN')
            targets.complete = False
            continue
        if proc.returncode:
            errors.append('Package.swift graph unavailable: ' + str(package.relative_to(root)))
            targets.complete = False
            continue
        try:
            data = json.loads(proc.stdout)
        except (ValueError, TypeError):
            errors.append('Package.swift graph invalid JSON: ' + str(package.relative_to(root)))
            targets.complete = False
            continue
        if not isinstance(data, dict) or not isinstance(data.get('targets'), list) or not isinstance(data.get('dependencies', []), list):
            errors.append('Package.swift graph malformed metadata: ' + str(package.relative_to(root)))
            targets.complete = False
            continue
        valid = True
        for target in data['targets']:
            if not isinstance(target, dict) or not isinstance(target.get('name'), str) or not isinstance(target.get('type'), str):
                valid = False; break
            if target.get('path') is not None and not isinstance(target['path'], str):
                valid = False; break
            for field in ['sources', 'exclude']:
                value = target.get(field)
                if value is not None and (not isinstance(value, list) or not all(isinstance(item, str) and not Path(item).is_absolute() and '..' not in Path(item).parts for item in value)):
                    valid = False
            if not isinstance(target.get('dependencies', []), list) or not isinstance(target.get('resources', []), list):
                valid = False
                continue
            for dep in target.get('dependencies', []):
                if not isinstance(dep, dict) or not dep or any(key not in {'target', 'byName', 'product'} or not isinstance(value, list) or not value or not isinstance(value[0], str) for key, value in dep.items()):
                    valid = False
            for resource in target.get('resources', []):
                if not isinstance(resource, dict) or not isinstance(resource.get('path'), str):
                    valid = False
        if not valid:
            errors.append('Package.swift graph malformed target metadata: ' + str(package.relative_to(root)))
            targets.complete = False
            continue
        if not all(isinstance(dep, dict) and isinstance(dep.get('fileSystem', []), list) and all(isinstance(local, dict) and isinstance(local.get('path'), str) for local in dep.get('fileSystem', [])) for dep in data.get('dependencies', [])):
            errors.append('Package.swift graph malformed package dependencies: ' + str(package.relative_to(root)))
            targets.complete = False
            continue
        packages[package] = data
        for dep in data.get('dependencies', []):
            for local in dep.get('fileSystem', []):
                pending.append(Path(local['path']) / 'Package.swift')
    for package, data in packages.items():
        local_names = {target['name'] for target in data['targets']}
        package_id = package.parent.relative_to(root).as_posix()
        for target in data['targets']:
            name = target['name']
            prefix = package.parent / (target.get('path') or (('Tests/' if target['type'] == 'test' else 'Sources/') + name))
            try:
                prefix = prefix.resolve().relative_to(root).as_posix()
            except ValueError:
                errors.append('target path outside scan root: ' + package_id + ':' + name)
                targets.complete = False
                continue
            key = name if name not in targets else package_id + ':' + name
            targets[key] = prefix
            deps = {value[0] for d in target.get('dependencies', []) for kind, value in d.items() if kind in {'target', 'byName', 'product'}}
            resources = [resource['path'] for resource in target.get('resources', [])]
            member = dict(key=key, name=name, module=re.sub(r'[^A-Za-z0-9_]', '_', name), package=package_id, path=prefix,
                          sources=target.get('sources'), exclude=target.get('exclude', []), resources=resources,
                          dependencies=deps, local_names=local_names, type=target['type'])
            targets.members.append(member)
            if package_id != 'Packages/gorav':
                # Keep the established production host policy. Test membership
                # is recorded, but test dependencies were never production edges.
                if target['type'] != 'test':
                    for dependency in deps - ALLOWED.get(name, set()):
                        errors.append(name + ' forbidden dependency: ' + dependency)
            else:
                # An internal import needs an actual same-package target and a
                # direct declaration, not a union of every module in the package.
                for dependency in deps - local_names:
                    errors.append(package_id + ':' + name + ' unresolved nonlocal dependency: ' + dependency)
    return targets, errors

def policy_rows(root):
    if not (root / POLICY).exists():
        return []
    with (root / POLICY).open() as handle:
        return list(csv.DictReader(handle, delimiter='\t'))


def reviewed(path, policy):
    exact = next((p for p in policy if p['path'] == path), None)
    if exact:
        return exact
    # Archive wildcards cannot approve new executable/product material.
    if Path(path).suffix.lower() in {'.swift', '.sh', '.py', '.lua', '.js', '.mjs', '.metal', '.c', '.h', '.png', '.jpg', '.jpeg', '.webp', '.ttf', '.otf', '.wav', '.mp4', '.metallib'}:
        return None
    matches = [p for p in policy if fnmatch.fnmatchcase(path, p['path'])]
    return max(matches, key=lambda p: len(p['path'])) if matches else None


def policy_assignment(policy, names):
    exact = {row['path']: row for row in policy if not any(c in row['path'] for c in '*?[')}
    bulk = sorted((row for row in policy if row['path'] not in exact), key=lambda row: len(row['path']), reverse=True)
    return {name: exact.get(name) or reviewed(name, bulk) for name in names}


def bulk_measure(root, entry, policy, names, assignment=None):
    # Count/hash only files classified by this exact bulk row. Explicit reviewed
    # file rows supersede it, so adding a real review can remove a bulk member.
    if assignment is None:
        assignment = policy_assignment(policy, names)
    selected = [name for name in names if assignment.get(name) is entry]
    digest = hashlib.sha256()
    # Canonical UTF-8 JSON-lines [path,kind,lowercase-sha256,exec-flag].
    # Paths sorted bytewise (UTF-8); JSON escapes tabs/newlines unambiguously.
    # Regular bytes hashed raw; symlinks hash os.readlink bytes, never targets.
    # No dirs/FIFO/socket entries. Empty listing hashes SHA256(empty).
    for name in sorted(selected, key=lambda value: value.encode('utf-8')):
        path = root / name
        link = path.is_symlink()
        content = os.fsencode(os.readlink(path)) if link else path.read_bytes()
        record = [name, 'symlink' if link else 'file', hashlib.sha256(content).hexdigest(),
                  '-' if link else ('x' if path.stat().st_mode & 0o111 else '-')]
        digest.update((json.dumps(record, ensure_ascii=True, separators=(',', ':')) + '\n').encode('utf-8'))
    return str(len(selected)), digest.hexdigest()


def bulk_errors(root, policy, names):
    errors = []
    product = ('Sources/', 'Packages/', 'Resources/', 'Tests/', 'scripts/')
    assignment = policy_assignment(policy, names)
    for entry in policy:
        if not any(char in entry['path'] for char in '*?['):
            continue
        prefix = entry['path'].split('*')[0]
        if prefix.startswith(product) or prefix.startswith(('build.sh', 'gor-')):
            errors.append('product root forbids bulk policy: ' + entry['path'])
        # A bulk row describes a directory that exists in the tree it was reviewed in. The installed
        # overlay carries only the deployed envelope, so a repo-only root (candidates/, custody/,
        # deliveries/, design/, engine/, evidence/, manifests/ ...) is absent there and counting it as
        # changed reported 22 failures on the owner's 2026-12-11 13:09 scan. Absent root: not measured.
        bulk_root = entry['path'].split('*')[0].rstrip('/')
        if bulk_root and not (root / bulk_root).exists():
            continue
        count, digest = bulk_measure(root, entry, policy, names, assignment)
        if entry.get('bulk_file_count') != count or entry.get('bulk_tree_sha256') != digest:
            errors.append('bulk classification changed: ' + entry['path'] + ' count=' + count + ' sha256=' + digest)
    return errors


def inventory(root, targets, include_untracked=True):
    rows = []
    policy = policy_rows(root)
    names = tracked(root, include_untracked)
    assignment = policy_assignment(policy, names)
    for path in names:
        p = root / path
        entry = assignment.get(path)
        k = (entry['vendor class'] if entry and entry['vendor class'] else kind(path))
        owners = targets.owners(path) if isinstance(targets, TargetGraph) else []
        current = owners[0]['key'] if len(owners) == 1 else '-' 
        planned = entry['planned target'] if entry else '-'
        responsibility = entry['responsibility'] if entry else 'UNREVIEWED'
        flags = ('allowed-small: ' + entry['allowed-small reason'] if entry and entry['allowed-small reason'] else '')
        if entry and entry['baseline id']:
            flags += '; baseline: ' + entry['baseline id']
        lines = len(p.read_bytes().splitlines())
        if path in {MANIFEST, BASELINE, DELIVERY, POLICY}:
            lines = 0
        rows.append([path, k, current, planned, responsibility, str(lines), flags])
    return rows


def violations(root, rows, targets=None, stray_roots=(), not_measured=None):
    if targets is None:
        targets, _ = graph(root)
    found = Counter()
    # Rules the target graph decides cannot be measured on a host that could not read it. They are
    # collected here, never in `found`: a NOT_RUN graph must not contribute a finding count, because a
    # reader takes that count as a property of the tree and the tree was not measured. The caller reports
    # them as not measured, with their own count and their own line.
    unmeasured = Counter() if not_measured is None else not_measured
    for path, k, current, planned, responsibility, length, flags in rows:
        if k in {'vendor', 'generated'}:
            continue
        if stray_roots and path.startswith(stray_roots):
            # Files under a package the delivery record does not carry are not part of the delivered tree:
            # the graph did not read their targets, so it cannot call them unassigned. Advisory line only.
            continue
        p = root / path
        text = p.read_text(errors='replace')
        # 199u: the report counts lines as inventory only. The 199u structure rule (new Swift files: station folder, 150-4000 lines,
        # no Gor twin) is enforced at push time by tools/push_gate.py B6 (new files only; existing files are baseline), because a
        # per-row violation here would turn every existing small file into a new red row for the ratchet.
        # Station ownership is tested independently from physical placement.
        if k != 'swift' or Path(path).name == 'Package.swift':
            continue
        imports = re.findall(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|internal|private|fileprivate|package)\s+)?import\s+(?:(?:class|struct|enum|protocol|func|let|var|typealias)\s+)?(\w+)', text, re.M)
        owners = targets.owners(path) if isinstance(targets, TargetGraph) else []
        owner = owners[0] if len(owners) == 1 else None
        if not targets.complete:
            unmeasured[path, 'membership:graph-not-run'] += 1
        if owner is None and targets.complete:
            if owners:
                found[path, 'membership:overlap'] += 1
            elif targets.complete and isinstance(targets, TargetGraph) and targets.excluded_by(path):
                # Visible, non-clean class: excluded by a manifest, owned by nothing.
                found[path, 'membership:excluded-source'] += 1
            elif targets.complete and isinstance(targets, TargetGraph) and targets.standalone_package(root, path):
                # Visible, non-clean class: owned only by a nested standalone package record.
                found[path, 'membership:standalone-package'] += 1
            elif targets.complete and isinstance(targets, TargetGraph) and targets.standalone_runner(root, path):
                # Visible, non-clean class: a verified standalone runner exists; its command is UNVERIFIED.
                found[path, 'membership:standalone-runner'] += 1
            else:
                found[path, 'membership:unassigned'] += 1
        gorav_member = targets.complete and owner is not None and owner['package'] == 'Packages/gorav'
        direct = owner['dependencies'] if owner else set()
        local = owner['local_names'] if owner else set()
        allowed_internal = direct & local if gorav_member else set()
        # Narrow root-Core exception: only the canonical root package gor target (single owner,
        # complete graph) that directly depends on GorAVCore and has it in ALLOWED['gor'].
        root_core_edge = bool(targets.complete and owner is not None and current == 'gor'
                              and owner['package'] == '.' and owner.get('name', owner['key']) == 'gor'
                              and 'GorAVCore' in direct and 'GorAVCore' in ALLOWED.get('gor', set()))
        for imported in imports:
            if imported.startswith('Gor') and imported not in (allowed_internal if gorav_member else ALLOWED.get(current, set())):
                (found if targets.complete else unmeasured)[path, 'edge:' + imported] += 1
            if '/GorKit/' in '/' + path and imported in {'AppKit', 'Metal', 'CoreAudio', 'MetalKit'}:
                (found if targets.complete else unmeasured)[path, 'platform:' + imported] += 1
            if imported in {'CFFmpeg', 'GorAVCAtomics', 'GorAVAudioClock', 'GorAVDVRPU'} and imported not in allowed_internal:
                (found if targets.complete else unmeasured)[path, 'gorav-cmodule:' + imported] += 1
            if imported.startswith('GorAV') and not (imported in allowed_internal or (current == 'GorAVBackend' and imported == 'GorAV') or (root_core_edge and imported == 'GorAVCore')):
                (found if targets.complete else unmeasured)[path, 'gorav-internal:' + imported] += 1
        legacy = ENGINE_LEGACY_PATHS.get(path, path)
        if current != 'GorMPVBackend' and not legacy.startswith('Sources/gor/GorMPVBackend/'):
            unit = None
            for line in text.splitlines():
                # arch-199u: a unit keeps the backend exemption of its pre-station path. ENGINE_LEGACY_PATHS names the former
                # Engine file; the unit's own `// MARK: - <File>.swift` header says which unit a line belongs to inside a station file.
                mark = UNIT_HEADER.match(line)
                if mark:
                    unit = mark.group(1)
                    continue
                if unit and ENGINE_LEGACY_PATHS.get('Sources/gor/Engine/' + unit, '').startswith('Sources/gor/GorMPVBackend/'):
                    continue
                if not line.lstrip().startswith('//') and MPV.search(line):
                    found[path, 'mpv:' + hashlib.sha256(line.strip().encode()).hexdigest()[:16]] += 1
    return +found


def compare_tsv(path, header, derived):
    """The rows a committed record and the tree disagree on. Empty means the record already says what the tree says."""
    committed = []
    if path.exists():
        with path.open() as handle:
            committed = [[r.get(h, '') or '' for h in header] for r in csv.DictReader(handle, delimiter='\t')]
    if committed == derived:
        return []
    recorded = {r[0]: r for r in committed}
    differing = [r[0] for r in derived if recorded.get(r[0]) != r]
    fresh = {r[0] for r in derived}
    differing += [p + ' (recorded, not derived)' for p in recorded if p not in fresh]
    return differing


def write_tsv(path, header, rows):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open('w', newline='') as handle:
        writer = csv.writer(handle, delimiter='\t', lineterminator='\n')
        writer.writerow(header)
        writer.writerows(rows)


def manifest_rows(rows, previous, graph_complete):
    """(the manifest rows to write, the state of the graph-derived column, paths with no recorded value).

    The 'current target' column is a measurement: `swift package dump-package` decides which target owns a
    file. A run whose graph is NOT_RUN has no such measurement, and the placeholder it used to write ('-')
    is not one either - writing it overwrote a measured value with an unmeasured one in every row, so the
    record stopped meaning what it said. Same class as a stale pin, one layer up. A run without the graph
    therefore leaves the column exactly as the file carries it and reports the state beside the data; a row
    the record does not carry has no value to keep and stays unmeasured."""
    generated = [[r[0], r[1], r[2], r[5]] for r in rows]
    if graph_complete:
        return generated, 'measured', []
    unrecorded = []
    for row in generated:
        recorded = previous.get(row[0])
        if recorded is None or 'current target' not in recorded:
            unrecorded.append(row[0])
            continue
        row[2] = recorded['current target']
    return generated, 'carried-forward', unrecorded


def changed_package_manifests(root, names):
    """The delivered package manifests whose bytes the record does not carry.

    Carrying the recorded target column forward is honest only while the inputs that decide target
    membership are the ones that produced the record. A Package.swift the record carries, whose bytes have
    changed, can move a file between targets without changing the file itself, so the recorded column would
    be a guess wearing a measurement's clothes. There is no honest value to write then, and the caller
    refuses instead of inventing one. No record at all means nothing is being contradicted."""
    hashes = delivery_hashes(root)
    if not hashes:
        return []
    changed = []
    for path in names:
        # Only a manifest the record carries is one the graph reads: a Package.swift the record does not
        # carry is a stray (stray_package_files), the graph skips it, and it cannot move a delivered file
        # between targets.
        if Path(path).name != 'Package.swift' or path not in hashes:
            continue
        p = root / path
        actual = hashlib.sha256(p.read_bytes()).hexdigest() if p.is_file() else None
        if hashes.get(path) != actual:
            changed.append(path)
    return changed


def same_git_mode(path, declared):
    # Git trees preserve executable-vs-nonexecutable, not writable/group bits.
    # macOS checkout/umask/ACL tooling may legally produce0444/0664 for100644.
    return bool(path.stat().st_mode & 0o111) == bool(int(declared, 8) & 0o111)


def integrity(root, changed=None):
    """Every delivery row's bytes and executable bit against the tree. When `changed` is given it collects
    the paths that no longer match the versioned delivery manifest, missing files included."""
    errors = []
    if not (root / DELIVERY).is_file():
        return ['release manifest missing']
    with (root / DELIVERY).open() as handle:
        for item in csv.DictReader(handle, delimiter='\t'):
            p = root / item['path']
            if not p.is_file():
                errors.append('delivery file missing: ' + item['path'])
                if changed is not None: changed.add(item['path'])
                continue
            actual = hashlib.sha256(p.read_bytes()).hexdigest()
            if actual != item['sha256']:
                errors.append('delivery checksum mismatch: ' + item['path'] + ' expected=' + item['sha256'] + ' actual=' + actual)
                if changed is not None: changed.add(item['path'])
            if not same_git_mode(p, item['mode']):
                errors.append('delivery executable-bit mismatch: ' + item['path'] + ' expected=' + item['mode'] + ' actual=' + oct(p.stat().st_mode & 0o777))
                if changed is not None: changed.add(item['path'])
    return errors


# Rules whose count is a function of the target graph rather than of the file's own bytes.
GRAPH_RULES = ('edge:', 'gorav-internal:', 'gorav-cmodule:', 'membership:', 'platform:')


def delivery_hashes(root):
    """path -> sha256 from the versioned delivery manifest, the record that travels with the tree."""
    if not (root / DELIVERY).is_file():
        return {}
    with (root / DELIVERY).open() as handle:
        return {item['path']: item['sha256'] for item in csv.DictReader(handle, delimiter='\t')}


def stray_package_files(root, names):
    """(names as given, package manifests the delivery record does not carry).

    A Package.swift on disk that the versioned delivery record does not carry is a leftover from an earlier
    install, not part of the delivered tree: the target graph does not read it and its files are not
    inventoried, so it can neither lend targets to the architecture assessment nor show up as unlisted
    sources. The caller prints one advisory line per stray manifest - the leftover stays visible, and the
    update path, which owns what is on disk, keeps its own gate."""
    hashes = delivery_hashes(root)
    if not hashes:
        return names, []
    stray = sorted({p for p in names if Path(p).name == 'Package.swift' and p not in hashes})
    if not stray:
        return names, []
    roots = tuple(Path(p).parent.as_posix().rstrip('/') + '/' for p in stray)
    return names, stray


def graph_input_state(root, paths, changed, packages):
    """(delivered byte-for-byte paths, whether every package manifest the graph read is among them).

    The manifests are the ones the target graph was actually read from - one per package the graph walked -
    not every file called Package.swift: a tree can carry copies of the tree that the delivery does not ship."""
    hashes = delivery_hashes(root)
    unchanged = {p for p in paths if p in hashes and p not in changed}
    manifests = [('Package.swift' if pkg in ('.', '') else pkg.rstrip('/') + '/Package.swift') for pkg in packages]
    return unchanged, bool(manifests) and all(p in unchanged for p in manifests)


def graph_reference_holds(path, state):
    """True when the bytes behind a graph-derived rule are the delivered bytes: the file itself and the
    package manifests the target graph is read from. Anything else takes the ratchet."""
    unchanged, manifests_unchanged = state
    return manifests_unchanged and path in unchanged


def _vendored_drift(root, vendored_rel):
    """The vendored files whose bytes neither the import lock nor the pin's declared adaptations describe.

    The rule is imported from tools/sync-gorav-vendor.py rather than reimplemented here: two copies of
    one rule drift apart exactly the way the record did. 2026-12-17: 22 vendored paths (11 modified, 11
    local additions) disagreed with the lock and the pin, and this gate said 'provider-pin: MATCH'
    because it compared the declared revision and never the bytes. A revision match is a claim about
    what was imported, not about what is in the tree."""
    tool = root / 'tools' / 'sync-gorav-vendor.py'
    dest = root / vendored_rel
    if not tool.is_file() or not (dest / 'source-lock.json').is_file():
        return []
    import importlib.util
    try:
        spec = importlib.util.spec_from_file_location('sync_gorav_vendor', tool)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        return module.drift(dest)
    except (OSError, ValueError, SyntaxError, AttributeError) as error:
        # A check that cannot measure must say so, never pass quietly.
        return [('<unmeasured>', 'vendored drift could not be measured: ' + type(error).__name__)]


def provider_errors(root):
    path = root / 'ffmpeg-provider.lock'
    if not path.exists():
        return []  # fixtures without a provider integration
    data = path.read_bytes()
    marker = b'gorav_lock_source: '
    if marker not in data:
        return ['FFmpeg provider source missing; pin bump/M2b prohibited']
    upstream, source = data.rsplit(marker, 1)
    match = re.fullmatch(rb'goreda/gorav@([0-9a-f]{40}):ffmpeg-provider.lock ([0-9a-f]{40})\n', source)
    if not match:
        return ['FFmpeg provider source malformed']
    blob = hashlib.sha1(b'blob ' + str(len(upstream)).encode() + b'\0' + upstream).hexdigest()
    errors = []
    if blob != match[2].decode():
        errors.append('FFmpeg upstream lock blob mismatch; pin bump/M2b prohibited')
    pins = []
    for package in [root / 'Package.swift', root / 'Packages/GorKit/Package.swift']:
        if not package.exists():
            continue
        # Match a complete declaration, including ordinary multiline manifests.
        for declaration in re.findall(r'\.package\s*\((.*?)\)', package.read_text(), re.S):
            if re.search(r'gorav', declaration, re.I):
                pin = re.search(r'revision:\s*"([0-9a-f]+)"', declaration)
                pathdep = re.search(r'path:\s*"([^"]+)"', declaration)
                if pin:
                    pins.append(('pin', pin[1]))
                elif pathdep:
                    # Vendored path dependency (architect verdict 2026-11-15,
                    # option A): the verified marker revision must equal the
                    # vendored revision recorded in <path>/source-lock.json.
                    pins.append(('path', pathdep[1]))
                else:
                    pins.append(('unpinned', None))
    if not pins:
        print('provider-pin: ABSENT (no gorav dependency declared); lock-bytes checked only; pin bump/M2b BLOCKED until exact pin is declared and verified')
    else:
        for kind, value in pins:
            if kind == 'pin':
                if value != match[1].decode():
                    errors.append('gorav dependency pin differs from verified provider lock revision')
            elif kind == 'path':
                lock = root / value / 'source-lock.json'
                if not lock.exists():
                    errors.append('gorav path dependency without source-lock.json; pin bump/M2b prohibited')
                    continue
                try:
                    vendored = json.loads(lock.read_text()).get('revision')
                except (ValueError, OSError):
                    vendored = None
                if vendored != match[1].decode():
                    errors.append('vendored gorav revision differs from verified provider lock revision')
                drift = _vendored_drift(root, value)
                if drift:
                    errors.append('vendored gorav bytes disagree with their records: %d path(s) (%s%s); the lock and the pin describe other bytes than the tree, so the revision match proves nothing about what ships'
                                  % (len(drift), ', '.join(p for p, _ in drift[:4]), ', ...' if len(drift) > 4 else ''))
            else:
                errors.append('gorav dependency declares neither revision pin nor vendored path; pin bump/M2b prohibited')
        stale = any(e.startswith('vendored gorav bytes disagree') or e.startswith('vendored gorav bytes') for e in errors)
        if stale:
            print('provider-pin: STALE; the declared revision equals the lock source, but the vendored bytes do not match the import lock plus the pin\'s declared adaptations - a revision match is not a byte match, so this is not a pass')
        else:
            print('provider-pin: ' + ('MISMATCH; pin bump/M2b BLOCKED' if errors else 'MATCH; exact declared revision equals lock source and every vendored byte matches the lock or a declared adaptation'))
    return errors


def _menu_class_text(text):
    """arch-199u: the live ThreeD stations carry no BEGIN/END markers, so the menu code is the balanced-brace body of `final class ThreeDMenu`.
    Brace counting is lexical (strings/comments not parsed), the same convention as the harness block() helpers. None when absent or unbalanced."""
    lines=text.split('\n');start=next((i for i,l in enumerate(lines) if re.match(r'^(?:@\w+ )*(?:final )?class ThreeDMenu\b',l)),None)
    if start is None:return None
    depth=0;seen=False
    for i in range(start,len(lines)):
        for ch in lines[i]:
            if ch=='{':depth+=1;seen=True
            elif ch=='}':
                depth-=1
                if seen and depth==0:return '\n'.join(lines[start:i+1])+'\n'
    return None


# RATCHET DOCTRINE (2026-12-11, owner decision; three failures bought this).
#
# 1. One inventory. tracked() enumerates the delivery record plus any new product file the record does not
#    list yet, in every shape. A git checkout used to count 14115 files and a plain extraction 2689 for the
#    same bytes, which produced two rule sets and two verdicts; the parent scan, the comparison and
#    --seed-baseline must all look at one tree.
# 2. One reference chain, in this order: the parent tree (HEAD^) when it carries the key, then the reviewed
#    arch-baseline.tsv, then the delivered graph record (delivery.tsv, only for graph-derived rules whose
#    bytes are unchanged), then zero. The baseline sits ahead of the delivered record so that a rule the
#    baseline counts still fails when its count rises; the delivered record sits ahead of zero because a
#    rule the delivered bytes produce cannot be new debt when neither the parent nor the baseline ever
#    enumerated the file. A key in none of them still fails at zero, which is what keeps the ratchet a
#    ratchet rather than a silencer.
# 3. The verdict may not depend on the shape of the clone: the same bytes must read the same assessment
#    and the same counts in a clone with history and in a plain extraction. Any measurement that does not
#    name its shape (and, for a clone, what HEAD^ resolved to) is not evidence.
#    The chain itself is the `limit = ...` sequence in main()'s ratchet loop - one place, deliberately.
#    If a second reference chain ever appears anywhere, move this block beside it; a comment that
#    describes a chain the code no longer has is worse than no comment.
# 4. arch-baseline.tsv is written by --seed-baseline alone, never by a passing or a failing run: an
#    automatic write on failure grandfathers new debt, an automatic write on pass rewrites a versioned
#    record on every run, and a record has to describe the tree that carries it.
def update_path_findings(root):
    """Rows build.sh wrote when an update-path check failed without blocking, plus the reviewed registry count.

    build.sh keeps every `||`, never exits 1 and never rolls back for these steps: the row is the only trace
    the failure leaves, so --report prints it as a finding instead of leaving it in an echo nobody reads.
    A registry row (architecture/update-findings.tsv, one per mapped site with the reason it is mapped
    rather than counted) is not a finding; only a fired row is. A fired site the registry does not list is
    still reported, and says so, because an unmapped site is exactly the drift this mechanism exists to stop.
    """
    mapped = set()
    registry = root / UPDATE_FINDINGS
    if registry.exists():
        with registry.open() as handle:
            mapped = {r['site'] for r in csv.DictReader(handle, delimiter='\t') if r.get('site')}
    errors = []
    runtime = root / UPDATE_RUNTIME_FINDINGS
    if runtime.exists():
        for line in runtime.read_text(errors='replace').splitlines():
            parts = line.split('\t')
            if not parts or not parts[0]:
                continue
            site = parts[0]
            message = parts[1] if len(parts) > 1 and parts[1] else 'failed'
            when = parts[2] if len(parts) > 2 and parts[2] else 'unknown time'
            errors.append('update-path:' + site + ': ' + message + ' (recorded ' + when + ')' +
                          ('' if site in mapped else ' [site not in ' + UPDATE_FINDINGS + ']'))
    return errors, len(mapped)


def _scan_parent(top, rel, parent):
    """Debt counts and graph completeness of one resolved parent commit, read out of git's own objects."""
    import tarfile
    import tempfile
    prefix = '' if rel == '.' else rel + '/'
    with tempfile.TemporaryDirectory(prefix='arch-parent-') as work:
        try:
            proc = subprocess.Popen(['git', '-C', top, 'archive', parent] + ([prefix] if prefix else []),
                                    stdout=subprocess.PIPE)
            with tarfile.open(fileobj=proc.stdout, mode='r|') as archive:
                # filter='data' arrived in 3.12 and was backported into some 3.9/3.10 builds; Apple's
                # /usr/bin/python3 does not carry the backport, so on the Mac runner this raised
                # TypeError, the bare except below turned it into None, and the ratchet reported 'no
                # HEAD^ in this clone' for a tree that had just committed a parent. The fallback keeps
                # the same extraction where the argument is not accepted.
                try:
                    archive.extractall(path=work, filter='data')
                except TypeError:
                    archive.extractall(path=work)
            if proc.wait() != 0:
                return None
            base = Path(work) / (prefix or '')
            if not (base / 'Package.swift').exists() and not (base / 'Sources').exists():
                return None
            parent_targets, parent_errors = graph(base)
            parent_rows = inventory(base, parent_targets)
            graph_ok = bool(parent_targets) and not any('swift unavailable' in e or 'graph' in e.lower() for e in parent_errors)
            return violations(base, parent_rows, parent_targets), graph_ok, parent
        except Exception:
            return None


def _local_parent(root):
    """(top, relative root, HEAD^) when this clone already carries the parent commit, else None.

    No network: this is the only way --emit reaches a parent, so a build gate can never wait on a remote
    to print a ceiling. A depth-1 clone simply has no parent here and the label says so.
    """
    try:
        top = subprocess.check_output(['git', '-C', str(root), 'rev-parse', '--show-toplevel'],
                                      stderr=subprocess.DEVNULL).decode().strip()
        rel = Path(root).resolve().relative_to(Path(top).resolve()).as_posix()
        head = subprocess.check_output(['git', '-C', top, 'rev-parse', 'HEAD'],
                                       stderr=subprocess.DEVNULL).decode().strip()
        parent = subprocess.check_output(['git', '-C', top, 'rev-parse', head + '^'],
                                         stderr=subprocess.DEVNULL).decode().strip()
    except Exception as exc:
        # A bare `return None` here made 'no parent in this clone' and 'the parent lookup itself broke'
        # the same sentence, and the Mac receipt could not tell them apart: 49342538008 reported
        # 'parent commit absent (no HEAD^ in this clone)' inside a temporary tree that had just committed
        # a parent. The reason is printed now, so the next run names which of the two it was.
        print('ratchet reference: parent leg unavailable - %s: %s' % (type(exc).__name__, exc))
        return None
    return top, rel, parent


def local_parent_debt_counts(root):
    """The parent leg for --emit: the tree HEAD^ resolves to, when the clone already has it, else None."""
    resolved = _local_parent(root)
    return _scan_parent(*resolved) if resolved else None


def parent_debt_counts(root, deepen=True):
    """Debt counts of the tree this working tree replaces (HEAD^), whether its graph was complete, and the
    commit HEAD^ resolved to; or None when there is no parent to read.

    This is the non-emit path and it may deepen a depth-1 clone, which is a network fetch. --emit does not
    come through here: it calls local_parent_debt_counts, where the fetch is not reachable at all rather
    than merely skipped, because a conditional fetch is still a fetch in his build.
    """
    resolved = _local_parent(root)
    if resolved is None and deepen:
        try:
            top = subprocess.check_output(['git', '-C', str(root), 'rev-parse', '--show-toplevel'],
                                          stderr=subprocess.DEVNULL).decode().strip()
            # The update route acquires a depth-1 clone, so HEAD^ does not exist there and the ratchet had no
            # parent to compare against (owner run 2026-12-10 read a stale baseline row as 'exceeds the parent
            # tree count 0'). Deepen by one commit and retry.
            subprocess.check_call(['git', '-C', top, 'fetch', '--deepen', '1', '--no-tags', 'origin'],
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except Exception:
            return None
        resolved = _local_parent(root)
    return _scan_parent(*resolved) if resolved else None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--root', type=Path, default=ROOT)
    parser.add_argument('--emit', action='store_true',
                        help='compare the record with the tree and print every row that differs; writes nothing')
    parser.add_argument('--write', action='store_true',
                        help='write the record rows from the tree (the old --emit behaviour). A run that writes '
                             'also compares, so a caller can see what it changed')
    parser.add_argument('--accept-removal', action='append', default=[], metavar='PATH',
                        help='with --emit: a delivery row whose file the vendor refresh removed on purpose; '
                             'the row is dropped and the removal is printed with --removal-reason')
    parser.add_argument('--removal-reason', default='',
                        help='with --accept-removal: which reviewed merge removed the paths, recorded in the output')
    parser.add_argument('--verify', action='store_true')
    parser.add_argument('--list-violations', action='store_true', help='print every counted unresolved-violation row by name, with its rule and occurrence count')
    parser.add_argument('--report', action='store_true')
    parser.add_argument('--status-file', type=Path, help='machine-readable architecture assessment, not compiler/test success')
    parser.add_argument('--integrity-only', action='store_true')
    # The snapshot is written by this flag alone, never by a passing or a failing run: an automatic write on
    # failure would grandfather new debt by construction, and an automatic write on pass would rewrite a
    # versioned record on every run, which must describe the tree that carries it. When the comparison has
    # to fall back to the delivered graph record it prints how many rules are missing here, so the drift is
    # visible and the remedy is a deliberate re-seed, not silence.
    parser.add_argument('--accept-drop', action='append', default=[], metavar='PATH',
                        help='a delivery row whose file is gone, accepted for removal by name; requires --drop-reason')
    parser.add_argument('--drop-reason', default='', help='why those rows are being removed; written beside them')
    parser.add_argument('--seed-baseline', action='store_true', help='reviewed initial snapshot only; never run automatically in CI/update')
    args = parser.parse_args()
    # One removal rule, two flag pairs. --accept-removal/--removal-reason is the older name; the fixture and
    # the update path use --accept-drop/--drop-reason. Until 2026-12-18 the early check below honoured only
    # the older pair, so `--write --accept-drop <path> --drop-reason ...` refused there and never reached the
    # writer: measured on the fixture, the removal log was never created and the accepted path was untested.
    # Both sites read this one accepted set and this one reason.
    accepted_removals = set(args.accept_removal or ()) | set(args.accept_drop or ())
    removal_reason = (args.drop_reason or args.removal_reason or '').strip()
    root = args.root.resolve()
    # Two record modes, and only one of them writes. --emit compares the record with the tree and prints every
    # row that differs; --write writes the rows. A gate that rewrites the thing it checks measures nothing
    # (owner 2026-12-17 19:40), so the write is a separate command a derivation gate can run in a copy.
    record_mode = args.emit or args.write
    # An emit writes the record from the tree it is standing in, so it may only run where the tree IS the
    # delivery: a repository checkout. Run on an installed tree it rewrites delivery.tsv from what happens
    # to be on disk, and every delivered file that is missing there loses its row - the owner's 2026-12-11
    # 13:09 run lost 13 rows that way and the "delivery file missing" class vanished with them, which turns
    # a real install gap into a clean record. Refuse before anything is written, in one line.
    if record_mode:
        if installed_overlay(root):
            print('architecture: record mode refused: this tree is not a git checkout, so it is an installed tree; '
                  'the delivery record is written from the source checkout only, because an emit here would '
                  'rewrite delivery.tsv from what happens to be on disk and silently drop the row of every '
                  'delivered file that is missing')
            return 1
        record = root / DELIVERY
        if record.is_file():
            with record.open() as handle:
                absent = [row['path'] for row in csv.DictReader(handle, delimiter='\t')
                          if row.get('path') and not (root / row['path']).is_file()]
            if absent:
                unresolved = [p for p in absent if p not in accepted_removals]
                if unresolved:
                    print('architecture: --emit refused: %d delivery row(s) have no file in this tree (first: %s); '
                          'record %s; an emit would drop them from the record, so nothing was written'
                          % (len(unresolved), ', '.join(unresolved[:3]), record))
                    return 1
                # The refresh said these paths are gone on purpose. Dropping a row silently is how the
                # 2026-12-11 run lost 13 rows, so each removal is printed with the merge that made it.
                for p in absent:
                    print('removed by reviewed merge: %s (%s)' % (p, removal_reason or 'no reason recorded'))
    def menu_preservation_errors():
        ledger=root/'Tests/MenuStructure/required-items.json'
        if not ledger.exists():return ['menu required-items ledger missing']
        data=json.loads(ledger.read_text());result=[]
        previous=subprocess.run(['git','show','HEAD:archive/gor/Tests/MenuStructure/required-items.json'],cwd=root,capture_output=True,text=True)
        if previous.returncode==0:
            prior=json.loads(previous.stdout)
            old_ids={o['message_id'] for o in prior.get('orders',[])}
            for removed in set(prior['required'])-set(data['required']):
                if not any(r.get('item')==removed and r.get('owner_order_id') not in old_ids and any(o.get('message_id')==r.get('owner_order_id') and removed in o.get('removed_items',[]) and o.get('verbatim') for o in data['orders']) for r in data.get('removals',[])):
                    result.append('required item deleted without new named owner order: '+removed)
        for item,(path,token) in data['required'].items():
            if not (root/path).exists() or token not in (root/path).read_text():result.append('required menu item missing: '+item)
        # A missing station file is a named finding, not a traceback: the accepted-removal path deletes a
        # delivered file on purpose, and a gate that raises FileNotFoundError there reports a crash instead of
        # the removal it was asked to record (measured 2026-12-18 on the fixture, which deletes the split
        # target and then reads the removal log the run never got to write).
        station=_threed_split().path(root)
        if not station.is_file():
            result.append('ThreeD station file missing: '+station.relative_to(root).as_posix())
            return result
        menu=_menu_class_text(station.read_text())
        if menu is None:
            result.append('ThreeDMenu declaration not found in the ThreeD stations');return result
        if 'advanced: true' in menu:result.append('menu controls hidden without owner removal entry')
        if 'isHidden' in menu:
            allowed = any(o.get('message_id')=='phonemsg-01M70VCE8AZ8SH2K2ACMKKVPV1' and o.get('hidden_items')==['qualityBest','qualityFast'] and o.get('verbatim') for o in data['orders'])
            hidden = [line.strip() for line in menu.splitlines() if 'isHidden' in line]
            if not allowed or hidden != ['i.isHidden = ThreeDRunnerRegistry.runner == nil   // B4: unbuilt tiers are hidden, re-checked every menu open']:
                result.append('menu controls hidden outside191b unavailable-quality-only grant')
        return result
    if args.integrity_only:
        errors = integrity(root)+menu_preservation_errors()
        for error in errors:
            print('INTEGRITY ' + error)
        return 1 if errors else 0
    # A package manifest the delivery record does not carry is a leftover from an earlier install. It is not
    # part of the delivered tree: the graph does not read its targets and its files stay out of the inventory
    # comparison, so it cannot add targets, unassigned sources or unlisted files to this assessment. It is not
    # hidden either - one advisory line names it, marked as not an architecture finding.
    provider = provider_configuration()
    graph_configuration = 'delivered-default'
    if provider:
        print('graph configuration: provider environment present (' + ', '.join(provider) +
              '); the target graph was read in the delivered default configuration, so the target set does not depend on the caller shell')
    inventory_names = tracked(root)
    _, stray_manifests = stray_package_files(root, inventory_names)
    stray_roots = tuple(Path(p).parent.as_posix().rstrip('/') + '/' for p in stray_manifests)
    for manifest in stray_manifests:
        print('ADVISORY stray package outside the delivery record (not an architecture finding; the update path owns it): ' + manifest)
    targets, errors = graph(root, stray=stray_manifests)
    # A host that could not read the target graph is not a finding about the tree: the reason is
    # reported as the graph's own NOT_RUN state, never counted as a finding.
    graph_host_reasons = [e for e in errors if e.startswith('swift unavailable: ')]
    errors = [e for e in errors if not e.startswith('swift unavailable: ')]
    errors += menu_preservation_errors()
    errors += provider_errors(root)
    update_errors, update_mapped = update_path_findings(root)
    errors += update_errors
    print('update-path: ' + str(update_mapped) + ' mapped site(s) in ' + UPDATE_FINDINGS + '; ' +
          str(len(update_errors)) + ' fired row(s) in ' + UPDATE_RUNTIME_FINDINGS + ' (an update step that failed without blocking)')
    if record_mode:
        untracked = sorted(set(tracked(root)) - set(tracked(root, include_untracked=False)))
        if untracked:
            print('delivery rows: %d untracked file(s) not recorded (%s%s); stage a file before emit to record it'
                  % (len(untracked), ', '.join(untracked[:4]), ', ...' if len(untracked) > 4 else ''))
            # A working tree may carry an unstaged file, and that is a note. A file under Sources/ or Tests/ that is
            # still unstaged at the commit is not: it would reach the tree without a record, which is the one shape the
            # record exists to prevent. Measured 2026-12-17: a new product file passed this gate at findings=0 while it
            # was untracked and failed it the moment it was committed, so the gate was blind exactly when it mattered.
            unrecorded_source = [name for name in untracked
                                 if re.search(r'(^|/)(Sources|Tests)/', name)]
            if unrecorded_source:
                errors.append('unrecorded source: %d file(s) under Sources/ or Tests/ are not staged (%s%s); stage them '
                              'so the delivery record carries them'
                              % (len(unrecorded_source), ', '.join(unrecorded_source[:4]),
                                 ', ...' if len(unrecorded_source) > 4 else ''))
    rows = inventory(root, targets, include_untracked=not record_mode)
    previous = {}
    if (root / MANIFEST).exists():
        with (root / MANIFEST).open() as handle:
            previous = {r['path']: r for r in csv.DictReader(handle, delimiter='\t')}
    generated, graph_column, carried_unrecorded = manifest_rows(rows, previous, targets.complete)
    manifest_refused = []
    if record_mode:
        if not targets.complete:
            manifest_refused = changed_package_manifests(root, [row[0] for row in rows])
        if manifest_refused:
            errors.append('manifest not written: the target graph is NOT_RUN on this host and ' + str(len(manifest_refused)) +
                          ' package manifest(s) differ from the delivery record (' + ', '.join(manifest_refused[:3]) +
                          (', ...' if len(manifest_refused) > 3 else '') +
                          '), so the recorded current-target column cannot be carried forward: a package manifest can move a file between targets without changing the file')
        elif args.write:
            write_tsv(root / MANIFEST, HEADER, generated)
        else:
            differing = compare_tsv(root / MANIFEST, HEADER, generated)
            unmeasurable = [] if targets.complete else changed_package_manifests(root, [row[0] for row in rows])
            if differing and unmeasurable:
                print('manifest=STALE reason=graph NOT_RUN on this host: %d package manifest(s) differ from the record (%s), so the graph-derived current-target column cannot be re-derived here and the record still carries the previous run\'s column; the Mac round that has the graph must run --write and commit the record. This is a named temporary state, not a match'
                      % (len(unmeasurable), ', '.join(unmeasurable[:3])))
            elif differing:
                print('RECORD stale: %s %d row(s) differ from the tree (first: %s)' %
                      (MANIFEST, len(differing), ', '.join(differing[:5])))
                errors.append('record stale: ' + MANIFEST + ' ' + str(len(differing)) + ' row(s) differ from the tree (first: ' +
                              differing[0] + '); run --write and commit the record')
            else:
                print('RECORD manifest: %d row(s), identical to the tree' % len(generated))
            if not targets.complete:
                print('manifest: the target graph is NOT_RUN on this host, so the graph-derived current-target column is carried forward from the record (%d row(s) kept as recorded, %d row(s) have no recorded value and stay unmeasured); the column is not rewritten from an unmeasured run, and the reason is here and in the status file' % (len(generated) - len(carried_unrecorded), len(carried_unrecorded)))
    policy = policy_rows(root)
    overlay = installed_overlay(root)
    record_state, _ = delivery_record_state(root)
    if overlay and record_state != 'ok':
        errors.append('delivery record ' + record_state + ': the inventory fell back to every file under the deploy roots, so unmapped and the policy counts describe the disk and not the delivered tree')
    errors += bulk_errors(root, policy, [row[0] for row in rows])
    if overlay:
        print('installed overlay: the inventory is the record\'s deployed envelope; bulk classification is measured in both shapes')
    assignment = policy_assignment(policy, [row[0] for row in rows])
    not_measured = Counter()
    # A reviewed row is for our own source. A vendor payload (Resources/vendor/**, whisper-cpp-src/**)
    # and a generated record are not ours to review file by file: the owner's 2026-12-11 13:09 scan
    # reported 9,921 vendor files as "unreviewed policy", which is the whole vendor tree, not a gap.
    for row in rows:
        if assignment.get(row[0]):
            continue
        if kind(row[0]) in {'vendor', 'generated'}:
            continue
        errors.append('unreviewed policy: ' + row[0])
    counts = violations(root, rows, targets, stray_roots, not_measured)
    if args.seed_baseline:
        write_tsv(root / BASELINE, ['path', 'rule', 'count', 'queue id', 'removal condition'],
                  [[p, rule, n, ('M5' if rule.startswith('mpv:') else destination(p)[1]) if p.startswith('Sources/') else 'D2', 'queue item complete; remove debt row'] for (p, rule), n in sorted(counts.items())])
    baseline = {}
    if (root / BASELINE).exists():
        with (root / BASELINE).open() as handle:
            baseline = {(r['path'], r['rule']): r for r in csv.DictReader(handle, delimiter='\t')}
    queue = (root / 'plan/QUEUE.md').read_text() if (root / 'plan/QUEUE.md').exists() else ''
    # One rule for both ratchets: compare against the tree this run replaces.
    # Emit reads the parent when the local clone already carries HEAD^, through local_parent_debt_counts, where
    # no fetch is reachable: emit does not read the parent, our shipping mode is emit, therefore the ratchet
    # there has always compared against the baseline and the old message named a tree it never read (owner run
    # 2026-12-11). The deepen fetch stays in the mode where its cost is free, which is CI, not his update.
    parent_scan = local_parent_debt_counts(root) if record_mode else parent_debt_counts(root)
    parent_counts, parent_graph_ok, parent_sha = parent_scan if parent_scan else (None, False, None)
    integrity_changed = set()
    # A record that does not parse cannot be checked against, and reading it crashes on its own truncated row;
    # the verdict already carries why, so the byte check is skipped rather than pretending to pass.
    integrity_errors = integrity(root, integrity_changed) if not record_mode and record_state == 'ok' else []
    if parent_counts is not None:
        committed = {k: int(v['count']) for k, v in baseline.items()}
        if set(committed.items()) ^ set(parent_counts.items()):
            print('debt baseline: committed arch-baseline.tsv is stale by %d rows; ratcheting against the parent tree inventory (HEAD^)' % len(set(committed.items()) ^ set(parent_counts.items())))
    # The reference for a rule must not depend on the shape of the clone. A clone with history sees
    # HEAD^; a plain extraction (the owner's installed tree) and a depth-1 clone see none, and a key
    # the parent snapshot never carried - its record could not enumerate the file, or the rule is
    # graph-derived and the parent graph resolved differently - is not new debt when the reviewed
    # baseline already tolerated it, or when the delivered bytes themselves produce it. Each key is
    # measured against the first reference that carries it: parent tree, then reviewed baseline,
    # then the delivered graph record. A key in none of them still fails at zero.
    graph_state = None
    if not record_mode:
        packages = {m['package'] for m in targets.members} if isinstance(targets, TargetGraph) else set()
        graph_state = graph_input_state(root, [r[0] for r in rows], integrity_changed, packages)
    # Every ceiling names the reference it came from. The line used to print 'exceeds the parent tree count'
    # for a limit that came from the baseline or from zero, in a mode that never read the parent: emit does
    # not read the parent, our shipping mode is emit, therefore the ratchet there has always compared against
    # the baseline and the old message named a tree it never read (owner run 2026-12-11).
    if parent_counts is not None:
        print('ratchet reference' + (' (--write/--emit)' if record_mode else '') + ': parent commit present (HEAD^ ' + parent_sha[:12] + ', ' +
              str(len(parent_counts)) + ' rule keys), so ceilings come from the parent tree first; then the reviewed baseline (' +
              str(len(baseline)) + ' rows)' + ('; then zero. The delivered graph record is not consulted in record mode' if record_mode else
              '; then the delivered graph record for rules neither of them carries; then zero'))
    else:
        print('ratchet reference' + (' (--write/--emit)' if record_mode else '') + ': parent commit absent (' +
              ('record mode never fetches one, so a depth-1 clone has none' if record_mode else 'no HEAD^ in this clone') +
              '), so ceilings come from the reviewed baseline (' + str(len(baseline)) + ' rows)' +
              (', then zero. The delivered graph record is not consulted in record mode' if record_mode else
               ', then the delivered graph record for rules neither of them carries, then zero'))
    delivered_reference = 0
    for key, value in counts.items():
        old = baseline.get(key)
        closed = old and re.search(r'^##\s+' + re.escape(old['queue id']) + r'\s*\|\s*(DONE|COMPLETED|CANCELLED)\b', queue, re.M | re.I)
        # Ceiling per key: the tree this run replaces, then the reviewed baseline, then the delivered
        # graph record, then zero. The baseline comes before the graph record so that a rule the
        # baseline counts can still fail when its count rises, in every shape.
        if parent_counts is not None and key in parent_counts:
            limit = parent_counts[key]
            reference = 'the parent tree count ' + str(limit) + ' (HEAD^ ' + parent_sha[:12] + ')'
        elif old is not None:
            limit = int(old['count'])
            reference = 'the arch-baseline.tsv count ' + str(limit) + ' (queue id ' + old['queue id'] + ')'
        elif graph_state is not None and key[1].startswith(GRAPH_RULES) and graph_reference_holds(key[0], graph_state):
            # The delivered bytes produce this rule, so its count cannot exceed the delivered state.
            limit = value
            delivered_reference += 1
            reference = 'the delivered graph record count ' + str(limit) + ' (delivery.tsv)'
        else:
            limit = 0
            reference = ('the count 0: no reference carries this rule (not in ' +
                         ('the parent tree, ' if parent_counts is not None else '') + 'arch-baseline.tsv' +
                         ('' if record_mode else ', or the delivered graph record') + ')')
        if closed:
            errors.append(str(key) + ': queue item ' + old['queue id'] + ' is marked done in plan/QUEUE.md but the rule is still present (count ' + str(value) + ' against ' + reference + ')')
        elif value > limit:
            errors.append(str(key) + ': count ' + str(value) + ' exceeds ' + reference)
    if delivered_reference:
        print('ratchet: ' + str(delivered_reference) + ' graph-derived rule(s) are carried by neither the parent tree nor arch-baseline.tsv and are measured against the delivered graph record (delivery.tsv)')
    if not record_mode:
        expected = {r[0]: r for r in generated}
        if set(previous) != set(expected):
            # Named, not only counted: "unmapped=4" with no paths is a number nobody can act on, and it took a
            # hand-instrumented fixture run to learn that the four were the fixture's own record files
            # (2026-12-18). The line carries the paths; the verdict keeps its count.
            delta = sorted(set(previous) ^ set(expected))
            print('unmapped paths (%d): %s' % (len(delta), ', '.join(delta[:10]) + (', ...' if len(delta) > 10 else '')))
            errors.append('unmapped=' + str(len(delta)))
        graph_only = 0
        for path in set(previous) & set(expected):
            was, now = list(previous[path].values()), expected[path]
            if was == now:
                continue
            # The 'current target' column comes from `swift package dump-package`. An emit
            # without a Swift toolchain records '-' for every row, so a tree scanned on a Mac
            # (where the graph resolves) would report every single-owner file as stale while
            # the delivered bytes are unchanged. Content fields (kind, lines) stay compared.
            if was[1] == now[1] and was[3] == now[3]:
                graph_only += 1
                continue
            errors.append('stale manifest: ' + path)
        if graph_only:
            print('manifest graph column: %d row(s) differ only in the graph-derived current-target column (manifest emitted where the target graph could not be resolved); content fields match, not counted as a failure' % graph_only)
    if record_mode:
        delivery = []
        for path, k, *_ in rows:
            if not enveloped(path, k):
                continue
            p = root / path
            delivery.append([path, hashlib.sha256(p.read_bytes()).hexdigest(), oct(p.stat().st_mode & 0o777)])
        # A document a step READS is part of the install: the per-edge step writes NOT_RUN when its document
        # is missing from an installed tree, so the overlay has to carry it. The classifier does not envelope
        # documentation, so these rows are derived from the two things that can name one - a policy row and a
        # step script or workflow that spells the path out. No list is written into this file: a document
        # stops being delivered when nothing names it any more, and starts when something does.
        step_text = ''
        for base in ('Tests', 'tools'):
            for script in (root / base).rglob('*.py'):
                step_text += script.read_text(errors='replace')
        for workflows in (root.parents[1] / '.github' / 'workflows', root / '.github' / 'workflows'):
            if workflows.is_dir():
                for wf in workflows.glob('*.yml'):
                    step_text += wf.read_text(errors='replace')
        fresh_paths = {row[0] for row in delivery}
        # An absent policy record is a finding the policy check above already reports as 'unreviewed
        # policy'; it is not a reason to crash here. Measured 2026-12-18: emit on a tree with no
        # architecture/policy.tsv raised FileNotFoundError before the run could print that finding.
        policy_doc_rows = list(csv.DictReader((root / POLICY).open(), delimiter='\t')) if (root / POLICY).is_file() else []
        for row in policy_doc_rows:
            path = row.get('path') or ''
            if not path.endswith('.md') or path in fresh_paths or path not in step_text:
                continue
            named = root / path
            if not named.is_file():
                continue
            delivery.append([path, hashlib.sha256(named.read_bytes()).hexdigest(), oct(named.stat().st_mode & 0o777)])
            fresh_paths.add(path)
        delivery.sort(key=lambda row: row[0])
        # A row that disappears here is a deletion, not a refresh: the file is on disk and the
        # record names it, but the classifier no longer envelopes it. Refuse, the same way an
        # absent file refuses above. On 2026-12-13 an emit dropped twelve custody rows and eight
        # package rows this way, and the record read clean afterwards.
        fresh = {row[0] for row in delivery}
        dropped, gone = [], []
        accepted = accepted_removals
        if accepted and not removal_reason:
            errors.append('an accepted removal needs its reason (--drop-reason, or --accept-removal with --removal-reason): a removed row is recorded with its reason, not only its name')
        if record.is_file():
            with record.open() as handle:
                for row in csv.DictReader(handle, delimiter='\t'):
                    recorded = row.get('path')
                    if not recorded or recorded in fresh:
                        continue
                    if (root / recorded).is_file():
                        dropped.append(recorded)
                    elif recorded not in accepted:
                        # A row whose file is gone is a deletion, and the owner's 2026-12-14 rule is that a
                        # removal is refused and named, never dropped in silence. It used to be dropped here:
                        # measured 2026-12-18, the fixture's own refusal assertion failed because the write
                        # exited 0 while the row disappeared.
                        gone.append(recorded)
        if dropped or gone:
            detail = []
            if dropped:
                detail.append('%d row(s) would be dropped although their files are in this tree (first: %s)'
                              % (len(dropped), ', '.join(dropped[:3])))
            if gone:
                detail.append('%d row(s) have no file in this tree (first: %s); a removal is accepted by name with '
                              '--accept-drop and --drop-reason, never by silence'
                              % (len(gone), ', '.join(gone[:3])))
            print('architecture: --write refused: ' + '; '.join(detail) + '; nothing was written')
            return 1
        if args.write:
            write_tsv(root / DELIVERY, ['path', 'sha256', 'mode'], delivery)
            removals = [p for p in accepted if p not in fresh]
            if removals:
                log = root / 'architecture/removed-rows.tsv'
                fresh_log = not log.is_file()
                with log.open('a') as handle:
                    if fresh_log:
                        handle.write('path\treason\tdate\n')
                    for path in sorted(removals):
                        handle.write('%s\t%s\t%s\n' % (path, removal_reason.replace('\t', ' '),
                                                          __import__('datetime').date.today().isoformat()))
        else:
            differing = compare_tsv(root / DELIVERY, ['path', 'sha256', 'mode'], delivery)
            if differing:
                print('RECORD stale: %s %d row(s) differ from the tree (first: %s)' %
                      (DELIVERY, len(differing), ', '.join(differing[:5])))
                errors.append('record stale: ' + DELIVERY + ' ' + str(len(differing)) + ' row(s) differ from the tree (first: ' +
                              differing[0] + '); run --write and commit the record')
            else:
                print('RECORD delivery: %d row(s), identical to the tree' % len(delivery))
    if args.integrity_only:
        for error in integrity_errors:
            print('INTEGRITY ' + error)
        return 1 if integrity_errors else 0
    errors += integrity_errors
    edges = sum('dependency' in e or 'edge:' in e or 'internal:' in e for e in errors)
    print('arch-check: unmapped=' + str(len(set(previous) ^ {r[0] for r in rows})) + ' new-forbidden-edges=' + str(edges) + ' debt-current=' + str(sum(counts.values())) + '/baseline=' + str(sum(int(b['count']) for b in baseline.values())) + ' targets=' + str(len(targets)) + ' files=' + str(len(rows)))
    print('tests: declared-test-targets=' + str(sum(t['type'] == 'test' for t in targets.members)) + ' ran=0 skipped=not-run-by-architecture-gate; compiler/lifecycle coverage separate')
    for error in errors:
        print('FAIL ' + error)
    # Accepted debt is a recorded state, not a failure: the ratchet above already
    # fails any rule that grows past the parent tree or the accepted baseline. A run
    # with no new finding must read clean, which it could not while the grandfathered
    # count itself forced assessment=FAIL on every run.
    assessment = 'FAIL' if errors else ('NOT_RUN' if not targets.complete else 'PASS')
    graph_status = 'PASS' if targets.complete else 'NOT_RUN'
    status = dict(schema=1, assessment=assessment, graph=graph_status, graph_configuration=graph_configuration, findings=len(errors),
                  current_debt=sum(counts.values()), violation_rows=len(counts), ratchet='FAIL' if errors else 'PASS', target_count=len(targets), file_count=len(rows),
                  tests='NOT_RUN', compiler='NOT_RUN', lifecycle='NOT_RUN',
                  manifest_graph_column=graph_column if record_mode else 'not-emitted',
                  manifest_graph_unrecorded=len(carried_unrecorded) if record_mode and not manifest_refused else None,
                  manifest_written=(not manifest_refused) if args.write else None,
                  not_run_rules=sum(not_measured.values()), not_run_rule_rows=len(not_measured))
    for reason in graph_host_reasons:
        print('ARCHITECTURE graph=' + graph_status + ' reason: ' + reason)
    if not_measured:
        print('ARCHITECTURE graph=' + graph_status + ': ' + str(sum(not_measured.values())) + ' occurrence(s) in ' +
              str(len(not_measured)) + ' row(s) of target-graph rules are NOT MEASURED on this host (' +
              ', '.join(sorted({key[1].split(':')[0] for key in not_measured})) +
              '); they are not findings and not debt - the tree was not read, not found wanting')
    # findings=0 is a count of what was READ. With the target graph NOT_RUN it says nothing about the
    # rows that need the graph, and it has been read as a clean tree (owner 16:40, the sixth case today
    # of a green that measured nothing). The line says which it is.
    print('ARCHITECTURE assessment=' + assessment + ' graph=' + graph_status + ' findings=' + str(len(errors)) +
          ('' if graph_status == 'PASS' else ' (graph NOT_RUN: findings counts only what was read without it - '
           'target-graph rules were NOT measured, so findings=0 is not a clean tree)') +
          '; compiler/lifecycle/product tests NOT_RUN by this scanner')
    if graph_status != 'PASS':
        import shutil as _shutil
        _swift = os.environ.get('ARCH_SWIFT', 'swift')
        print('ARCHITECTURE graph input: ARCH_SWIFT=' + repr(os.environ.get('ARCH_SWIFT')) +
              ' resolved=' + repr(_shutil.which(_swift)) +
              ' command=' + repr([_swift, 'package', '--package-path', '<each local Package.swift dir>', 'dump-package']) +
              '; reason: ' + '; '.join(graph_host_reasons or ['target graph incomplete']))
    if args.status_file:
        args.status_file.parent.mkdir(parents=True, exist_ok=True)
        temporary = args.status_file.with_name(args.status_file.name + '.tmp')
        temporary.write_text(json.dumps(status, sort_keys=True) + '\n')
        os.replace(temporary, args.status_file)
    if counts:
        print('ARCHITECTURE unresolved-violation-rows=' + str(len(counts)) + ' occurrences=' + str(sum(counts.values())) + '; grandfathered ratchet counts are not a health PASS')
        if args.list_violations:
            # Each counted row by name, because a count a reader cannot expand is a number nobody can act on:
            # these are computed from the tree on this run, so they are current, not a stale record.
            for (path, rule), n in sorted(counts.items()):
                print('ARCHITECTURE violation ' + path + ' rule=' + rule + ' occurrences=' + str(n))
    if args.report:
        print('Architecture report preserves failure status; compilation, installation and lifecycle are separate outcomes')
    return 1 if errors else 0


if __name__ == '__main__':
    sys.exit(main())

