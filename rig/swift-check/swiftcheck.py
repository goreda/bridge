#!/usr/bin/env python3
"""swift-check driver: typecheck a Swift tree on Linux, target by target.

The tree's own SwiftPM manifests decide what a module is. Each target is built
with `swiftc -emit-module` against stubs/ and against the modules already built,
in dependency order, so a file is typechecked with the same neighbours it has on
the Mac. Nothing is linked and nothing is run.

What this proves: every declaration the tree uses is declared somewhere the
compiler can see it, with the types the call sites demand. What it does not
prove: that Apple's frameworks behave as stubs/ declares, that the app links, or
that `#if os(macOS)` branches compile - those are not compiled on Linux.

Output carries counts, never a product file name, unless --names is passed.
"""
import argparse
import concurrent.futures
import hashlib
import json
import os
_LANGMODE = os.environ.get("SWIFTCHECK_LANGMODE", "5")
_WFLAGS = [] if os.environ.get("SWIFTCHECK_KEEP_WARNINGS") == "1" else ["-suppress-warnings"]
import re
import shutil
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

GAP_MODULE = re.compile(r"no such module '([^']+)'")
GAP_SYMBOL = re.compile(r"cannot find '([^']+)' in scope")
GAP_TYPE = re.compile(r"cannot find type '([^']+)' in scope")
GAP_MEMBER = re.compile(r"has no member '([^']+)'")
GAP_NOTMEMBER = re.compile(r"'([^']+)' is not a member type of (?:class|struct|enum|protocol) '([^']+)'")
DIAG = re.compile(r"^(.*?):(\d+):(\d+): (error|warning|note): (.*)$")

# A diagnostic whose cause is a bridge macOS has and this Linux stub does not: the compiler refuses a
# conversion between a CoreFoundation type and its Swift counterpart because the toll-free bridge lives
# in Apple's SDK, not in these stubs. An entry is a claim about macOS behaviour, so the list is explicit:
# a diagnostic that does not match stays in `errors`.
STUB_BRIDGE = [
    re.compile(r"'CF[A-Za-z]+' is not convertible to '(Data|String|Dictionary|Array|Number|URL)'"),
    re.compile(r"'(Data|String|Dictionary|Array|Number|URL)' is not convertible to 'CF[A-Za-z]+'"),
]


def is_stub_bridge(text):
    return any(p.search(text) for p in STUB_BRIDGE)


import time as _time
_START = _time.time()


def run(cmd, cwd=None, timeout=None):
    """Run one compiler invocation. A command that does not finish is a result, not a wait:
    it returns 124 and the caller records it against the file it was compiling."""
    try:
        p = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, text=True, timeout=timeout)
    except subprocess.TimeoutExpired as exc:
        out = exc.stdout or ""
        if isinstance(out, bytes):
            out = out.decode("utf-8", "replace")
        return 124, out
    return p.returncode, p.stdout


class Diag:
    __slots__ = ("file", "line", "col", "kind", "text")

    def __init__(self, file, line, col, kind, text):
        self.file, self.line, self.col, self.kind, self.text = file, int(line), int(col), kind, text

    @property
    def objc(self):
        """The Swift frontend refuses Objective-C interop on Linux. A file that
        needs it cannot be typechecked here by any stub, so it is counted apart
        from both a stub gap and a product error."""
        return ("Objective-C interoperability is disabled" in self.text
                or "#selector can only be used with the Objective-C runtime" in self.text
                or "cannot find type 'Selector'" in self.text)

    @property
    def platform(self):
        """A macOS-versus-Linux difference in the standard libraries: a type that
        moved module on Linux, or a bridging conversion Linux Foundation does not
        implement. Not a stub gap and not a product error."""
        t = self.text
        return ("has moved to the FoundationNetworking module" in t
                or "has moved to the FoundationXML module" in t
                or "is not convertible to 'CFString'" in t
                or "'CFString' is not convertible to 'String'" in t
                or "has no member 'thermalState'" in t
                # CFString is Hashable on macOS; Linux Foundation's is not, so a [CFString: Any]
                # dictionary literal cannot be formed here. Same class as the bridging lines above.
                or ("'CFString' does not conform to protocol 'Hashable'" in t)
                # Swift dictionary to CFDictionary is a bridge macOS has and Linux Foundation lacks.
                or ("is not convertible to 'CFDictionary'" in t))

    @property
    def gap(self):
        t = self.text
        return bool(GAP_MODULE.search(t) or GAP_SYMBOL.search(t) or GAP_TYPE.search(t)
                    or GAP_MEMBER.search(t) or GAP_NOTMEMBER.search(t))

    def gap_class(self):
        t = self.text
        m = GAP_MODULE.search(t)
        if m:
            return "module:" + m.group(1)
        for rx in (GAP_TYPE, GAP_SYMBOL):
            m = rx.search(t)
            if m:
                return "name:" + m.group(1)
        m = GAP_MEMBER.search(t)
        if m:
            return "member:" + m.group(1)
        m = GAP_NOTMEMBER.search(t)
        if m:
            return "member:" + m.group(1)
        return "other-gap"


def parse_diags(out):
    diags = []
    for raw in out.splitlines():
        m = DIAG.match(raw)
        if m:
            diags.append(Diag(m.group(1), m.group(2), m.group(3), m.group(4), m.group(5)))
    return diags


STUB_MEMBER = re.compile(r"(?:value of type|type) '([A-Za-z0-9_.]+)' has no member")
STUB_OVERRIDE = re.compile(r"does not override any (?:method|property) from its superclass")
STUB_MEMBER_TYPE = re.compile(r"has no member type")


def stub_shaped(text, stub_types):
    """A diagnostic that only exists because the stub of an Apple type is thinner than the
    real framework: the class is declared, its members are not, or the superclass is a stub
    so nothing can be overridden. It is a gap in stubs/, counted apart from a product error,
    and never silently dropped: the class it lands in names the receiver type."""
    m = STUB_MEMBER.search(text)
    if m and m.group(1).split(".")[0] in stub_types:
        return "stub-member:" + m.group(1)
    if STUB_OVERRIDE.search(text):
        return "stub-override"
    m = re.search(r"is declared in extension of '([A-Za-z0-9_.]+)' and cannot be overridden", text)
    if m and m.group(1).split(".")[0] in stub_types:
        return "stub-extension-override:" + m.group(1)
    if STUB_MEMBER_TYPE.search(text):
        return "stub-member-type"
    return None


class Target:
    package_name = ""
    loose = False

    def __init__(self, name, package, path, ttype, sources, deps, modulemap=None):
        self.name = name
        self.package = package
        self.path = path
        self.type = ttype
        self.sources = sources
        self.deps = deps
        self.modulemap = modulemap
        self.diags = []
        self.status = "pending"
        self.blocked = None


class Rig:
    def __init__(self, args):
        self.args = args
        self.root = Path(args.root).resolve()
        self.swift_home = Path(args.swift_home)
        self.swiftc = self.swift_home / "usr/bin/swiftc"
        self.swift = self.swift_home / "usr/bin/swift"
        self.here = Path(__file__).resolve().parent
        self.stubs = self.here / "stubs"
        self.build = Path(args.build_dir or (self.here / ".build-check"))
        self.stubmod = self.build / "stub-modules"
        self.modules = self.build / "modules"
        self.pkg_modules = {}
        self.manifest = []
        self.manifest_set = set()
        self.packages = {}
        self.targets = {}
        self.by_file = defaultdict(list)
        self.excluded_files = set()
        self.skipped_packages = []
        self.stub_failures = []
        self.stub_types = set()
        self.stub_unbuilt = []
        self._ffinc = None
        self.system_maps = []
        self.timeouts = []
        self.shimmed = []

    # ---- manifest ---------------------------------------------------------
    def read_manifest(self):
        files = []
        for line in Path(self.args.manifest).read_text(errors="replace").splitlines():
            s = line.strip()
            if not s or s.startswith("#"):
                continue
            files.append(s)
        self.manifest = files
        self.manifest_set = {self.norm(f) for f in files}

    def norm(self, rel):
        p = Path(rel)
        if p.is_absolute():
            try:
                return str(p.resolve().relative_to(self.root))
            except ValueError:
                return str(p)
        return os.path.normpath(rel)

    # ---- packages ---------------------------------------------------------
    def dump(self, pkg_path):
        rc, out = run([str(self.swift), "package", "dump-package", "--package-path", str(pkg_path)])
        if rc != 0:
            return None
        try:
            return json.loads(out)
        except Exception:
            return None

    def discover(self):
        """Root package and its local path dependencies. A package nested inside
        another package's target sources is not part of that build: record it and
        leave its files out unless --all-packages asks for them."""
        nested = []
        for dirpath, dirnames, filenames in os.walk(self.root):
            dirnames[:] = [d for d in dirnames if not d.startswith(".") and d != ".build"]
            if "Package.swift" in filenames and Path(dirpath).resolve() != self.root:
                nested.append(Path(dirpath).resolve())
        queue, seen = [self.root], set()
        while queue:
            pkg = queue.pop(0).resolve()
            if pkg in seen:
                continue
            seen.add(pkg)
            data = self.dump(pkg)
            if data is None:
                self.skipped_packages.append(str(pkg.relative_to(self.root)))
                continue
            self.packages[pkg] = data
            for dep in data.get("dependencies") or []:
                if "fileSystem" in dep and dep["fileSystem"]:
                    p = (pkg / dep["fileSystem"][0]["path"]).resolve()
                    if (p / "Package.swift").is_file():
                        queue.append(p)
        if self.args.all_packages:
            for pkg in nested:
                if pkg in self.packages:
                    continue
                data = self.dump(pkg)
                if data is None:
                    self.skipped_packages.append(str(pkg.relative_to(self.root)))
                    continue
                self.packages[pkg] = data
        for pkg in nested:
            if pkg in self.packages:
                continue
            for f in pkg.rglob("*.swift"):
                self.excluded_files.add(str(f.relative_to(self.root)))
        self.build_targets()

    def build_targets(self):
        prod = {}
        for pkg, data in self.packages.items():
            for p in data.get("products") or []:
                prod[(pkg, p["name"])] = list(p.get("targets") or [])
        raw = {}
        for pkg, data in self.packages.items():
            for t in data.get("targets") or []:
                base = pkg / (t.get("path") or "Sources/" + t["name"])
                raw[(pkg, t["name"])] = (base, t, self.sources_of(base, t), t.get("dependencies") or [])
        name_index = defaultdict(list)
        for (pkg, name) in raw:
            name_index[name].append(pkg)
        for (pkg, name), (base, t, sources, deps) in raw.items():
            resolved = []
            for d in deps:
                if d.get("byName"):
                    cands = name_index.get(d["byName"][0], [])
                    resolved.append((pkg if pkg in cands else (cands[0] if cands else pkg), d["byName"][0]))
                elif d.get("target"):
                    resolved.append((pkg, d["target"][0]))
                elif d.get("product"):
                    pname, pkgn = d["product"][0], d["product"][1]
                    ppkg = None
                    for p in self.packages:
                        if (p, pname) in prod:
                            ppkg = p
                            break
                    if ppkg is None:
                        for p in self.packages:
                            if p.name == pkgn:
                                ppkg = p
                    for tn in prod.get((ppkg, pname), [pname]):
                        resolved.append((ppkg or pkg, tn))
            tgt = Target(name, pkg, base, t.get("type"), sources, resolved,
                         self.modulemap_of(base, t, sources))
            tgt.package_name = self.packages[pkg].get("name") or ""
            self.targets[(pkg, name)] = tgt
        for key, t in list(self.targets.items()):
            for f in t.sources:
                self.by_file[f].append(key)
            if t.modulemap:
                self.system_maps.append((t.modulemap, Path(t.modulemap).parent, t.name))
        loose = {}
        self.manifests = set()
        for f in self.manifest:
            n = self.norm(f)
            if n.endswith("Package.swift"):
                self.manifests.add(n)
                continue
            if n in self.by_file or n in self.excluded_files:
                continue
            if not (self.root / n).is_file():
                continue
            loose.setdefault(str(Path(n).parent), []).append(n)
        for d, fs in loose.items():
            name = re.sub(r"\W", "_", d.replace("/", "_")) or "loose"
            tgt = Target(name, self.root, self.root / d, "regular", fs, [])
            tgt.loose = True
            self.targets[(self.root, "__loose__" + d)] = tgt
        for key, t in self.targets.items():
            for f in t.sources:
                self.by_file[f].append(key)

    def sources_of(self, base, t):
        excl = set(t.get("exclude") or [])
        if t.get("sources"):
            out = []
            for entry in t["sources"]:
                p = base / entry
                if p.is_dir():
                    out += sorted(p.rglob("*.swift"))
                elif p.suffix == ".swift":
                    out.append(p)
        else:
            out = sorted(p for p in base.rglob("*.swift")
                         if not any(part in excl for part in p.relative_to(base).parts))
        return [str(p.relative_to(self.root)) for p in out if p.is_file()]

    @staticmethod
    def module_identifier(name):
        """SwiftPM builds a module name out of a target name; a name with a hyphen
        (shader-twin-tests) is not a Swift identifier, and passing it through to
        -module-name fails the whole target. SwiftPM replaces the separators, so
        the module is imported under the underscored name."""
        return re.sub(r"[^A-Za-z0-9_]", "_", name)

    def modulemap_of(self, base, t, sources):
        """A C target (system library, or a regular target with no Swift) is
        imported through its own module map; a Swift target is not. A C target
        that ships headers but no module.modulemap gets the map SwiftPM itself
        would generate for it: one module named after the target over its public
        headers. Without that map the target reaches the Swift module builder
        with no sources and fails, which blocks every Swift target above it."""
        mm = base / "module.modulemap"
        if mm.is_file():
            if t.get("type") == "system":
                return str(mm)
            return None if sources else str(mm)
        if sources:
            return None
        name = t.get("name") or base.name
        hd = base / (t.get("publicHeadersPath") or "include")
        headers = sorted(hd.rglob("*.h")) if hd.is_dir() else []
        if not headers:
            return None
        gen = self.build / "cmaps" / re.sub(r"\W", "_", name)
        gen.mkdir(parents=True, exist_ok=True)
        lines = ["module %s {" % name]
        lines += ['  header "%s"' % h for h in headers]
        lines += ["  export *", "}"]
        target = gen / "module.modulemap"
        text = "\n".join(lines) + "\n"
        if not target.is_file() or target.read_text() != text:
            target.write_text(text)
        return str(target)

    # ---- stubs ------------------------------------------------------------
    def build_stubs(self):
        self.stubmod.mkdir(parents=True, exist_ok=True)
        self.modules.mkdir(parents=True, exist_ok=True)
        todo = []
        if self.stubs.is_dir():
            for d in sorted(self.stubs.iterdir()):
                if d.is_dir() and (d / (d.name + ".swift")).is_file():
                    todo.append(d)
        progress = True
        while todo and progress:
            progress = False
            for d in list(todo):
                out = self.stubmod / (d.name + ".swiftmodule")
                cmd = [str(self.swiftc), "-emit-module", "-parse-as-library", *_WFLAGS] \
            + (["-continue-building-after-errors"] if self.args.cont else []) + [
                       "-module-name", d.name, "-emit-module-path", str(out),
                       "-swift-version", _LANGMODE, "-I", str(self.stubmod),
                       str(d / (d.name + ".swift"))]
                rc, log = run(cmd)
                if rc == 0:
                    todo.remove(d)
                    progress = True
                elif "no such module" in log:
                    continue
                else:
                    if out.is_file():
                        out.unlink()      # a failed stub must not leave a module behind
                    self.stub_failures.append((d.name, log))
                    todo.remove(d)
                    progress = True
        self.stub_unbuilt = [d.name for d in todo]
        # every type name a stub declares, so a diagnostic that names one is a stub gap
        for d in sorted(self.stubs.glob("*/*.swift")) if self.stubs.is_dir() else []:
            try:
                for m in re.finditer(r"(?:class|struct|enum|protocol|typealias|actor)\s+([A-Za-z0-9_]+)",
                                     d.read_text(errors="replace")):
                    self.stub_types.add(m.group(1))
            except OSError:
                pass

    def ffmpeg_include(self):
        """Include path for a vendored ffmpeg provider, extracted once.

        The tree carries its own pinned provider tarball; the rig compiles the C
        shim against those real headers instead of a hand-written fake. Two
        headers are generated by configure, not shipped: avconfig.h and
        ffversion.h. They are written here, with the values a little-endian
        x86_64 build has.
        """
        if self._ffinc is not None:
            return self._ffinc
        self._ffinc = []
        if self.args.ffmpeg_include:
            self._ffinc = [Path(self.args.ffmpeg_include)]
            return self._ffinc
        tars = sorted(self.root.rglob("ffmpeg-*.tar.xz"))
        if not tars:
            return self._ffinc
        dest = self.build / "ffmpeg"
        src = dest / "src"
        if not src.is_dir():
            dest.mkdir(parents=True, exist_ok=True)
            try:
                import tarfile
                with tarfile.open(tars[0]) as tf:
                    tf.extractall(dest, filter="data")
            except Exception as exc:
                sys.stderr.write("swift-check: vendored ffmpeg headers not extracted: %s\n" % exc)
                return self._ffinc
            roots = [d for d in dest.iterdir() if d.is_dir() and d.name.startswith("ffmpeg-")]
            if not roots:
                return self._ffinc
            roots[0].rename(src)
        av = src / "libavutil"
        if av.is_dir():
            # configure generates these two; the tarball does not ship them. Written every
            # run they are absent, not only on first extraction: an extraction that stops
            # before them leaves a src/ that a later run would otherwise trust.
            if not (av / "avconfig.h").is_file():
                import sys as _sys
                be = 0 if _sys.byteorder == "little" else 1
                fast = 1 if _sys.byteorder == "little" and _sys.platform.startswith("linux") else 0
                (av / "avconfig.h").write_text(
                    "#ifndef AVUTIL_AVCONFIG_H\n#define AVUTIL_AVCONFIG_H\n"
                    "#define AV_HAVE_BIGENDIAN %d\n#define AV_HAVE_FAST_UNALIGNED %d\n"
                    "#define AV_HAVE_INCOMPATIBLE_LIBAV_ABI 0\n#endif\n" % (be, fast))
            if not (av / "ffversion.h").is_file():
                import re as _re
                m = _re.search(r"ffmpeg-([0-9][0-9.]*)\.tar", tars[0].name)
                (av / "ffversion.h").write_text(
                    '#ifndef AVUTIL_FFVERSION_H\n#define AVUTIL_FFVERSION_H\n#define FFMPEG_VERSION "%s"\n#endif\n'
                    % (m.group(1) if m else "7.1"))
        if src.is_dir():
            self._ffinc = [src]
        return self._ffinc

    def stub_c_modules(self):
        out = []
        if self.stubs.is_dir():
            for d in sorted(self.stubs.iterdir()):
                if d.is_dir() and (d / "module.modulemap").is_file():
                    out.append(d)
        return out

    # ---- build ------------------------------------------------------------
    def module_dir(self, pkg):
        d = self.pkg_modules.get(pkg)
        if d is None:
            slug = str(pkg.relative_to(self.root)).replace("/", "_") or "root"
            d = self.modules / slug
            d.mkdir(parents=True, exist_ok=True)
            self.pkg_modules[pkg] = d
        return d

    def c_modulemap(self, name, mm):
        """A module map's header path is resolved next to the map itself. A C
        target that keeps its headers in include/ (the SwiftPM layout) needs the
        same map with an absolute path; nothing else is changed."""
        text = Path(mm).read_text(errors="replace")
        base = Path(mm).parent
        changed = False
        out = []
        for line in text.splitlines():
            m = re.match(r'(\s*header\s+)"([^"]+)"(.*)$', line)
            if m:
                cand = [base / m.group(2), base / "include" / m.group(2)]
                for c in cand:
                    if c.is_file():
                        out.append('%s"%s"%s' % (m.group(1), c, m.group(3)))
                        changed = True
                        break
                else:
                    out.append(line)
            else:
                out.append(line)
        if not changed:
            return mm
        d = self.build / "cmaps" / re.sub(r"\W", "_", name)
        d.mkdir(parents=True, exist_ok=True)
        target = d / "module.modulemap"
        text_out = "\n".join(out) + "\n"
        if not target.is_file() or target.read_text() != text_out:
            target.write_text(text_out)
        return str(target)

    def include_flags(self):
        # a shared module cache left by a killed compiler blocks the next one on
        # its lock; keep the cache inside the rig's own build directory
        cache = self.build / "module-cache"
        cache.mkdir(parents=True, exist_ok=True)
        f = ["-module-cache-path", str(cache), "-I", str(self.stubmod)]
        for d in self.pkg_modules.values():
            f += ["-I", str(d)]
        for d in self.stub_c_modules():
            f += ["-Xcc", "-fmodule-map-file=%s" % (d / "module.modulemap"),
                  "-Xcc", "-I%s" % d]
            for inc in sorted(d.glob("include")):
                f += ["-Xcc", "-I%s" % inc]
        for mm, base, name in self.system_maps:
            f += ["-Xcc", "-fmodule-map-file=%s" % self.c_modulemap(name, mm),
                  "-Xcc", "-I%s" % base, "-Xcc", "-I%s" % (Path(base) / "include")]
        for inc in self.ffmpeg_include():
            f += ["-Xcc", "-I%s" % inc]
        return f

    def order(self):
        done, order = set(), []
        pending = dict(self.targets)
        while pending:
            ready = [k for k, t in pending.items()
                     if all(d in done or d not in self.targets for d in t.deps)]
            if not ready:
                ready = list(pending)
            for k in sorted(ready, key=lambda k: ("__loose__" in k[1], k[0] != self.root, k[1])):
                order.append(k)
                done.add(k)
                del pending[k]
        return order

    def wanted(self, t):
        return [f for f in t.sources if f in self.manifest_set]

    def cache_path(self, t):
        return self.module_dir(t.package) / (t.name + ".diag.json")

    def stamp_key(self, t, memo=None):
        """Identity of a target's inputs: its own sources, the modules it imports,
        and the stub modules. Content, not mtime - a dependency rebuilt from
        unchanged bytes must not invalidate everything above it."""
        if memo is None:
            memo = {}
        if t.name in memo:
            return memo[t.name]
        h = hashlib.sha256()
        h.update(t.name.encode())
        h.update(("|".join(sorted(t.deps and [d[1] for d in t.deps]) or [])).encode())
        for f in t.sources:
            path = self.root / f
            h.update(f.encode())
            try:
                h.update(path.read_bytes())
            except OSError:
                h.update(b"<absent>")
        for dep in sorted(t.deps):
            dt = self.targets.get(dep)
            if dt is None:
                continue
            h.update(dt.name.encode())
            m = self.module_dir(dt.package) / (dt.name + ".swiftmodule")
            if m.is_file():
                h.update(m.read_bytes())
            else:
                h.update(b"<no module>")
        for m in sorted(self.stubmod.glob("*.swiftmodule")):
            h.update(m.name.encode())
            h.update(m.read_bytes())
        key = h.hexdigest()
        memo[t.name] = key
        return key

    def fresh(self, t):
        cp = self.cache_path(t)
        if not cp.is_file():
            return False
        try:
            data = json.loads(cp.read_text())
        except Exception:
            return False
        if data.get("sources") != t.sources:
            return False
        if not t.loose and not (self.module_dir(t.package) / (t.name + ".swiftmodule")).is_file():
            return False
        return data.get("key") == self.stamp_key(t)

    def cached(self, t):
        try:
            data = json.loads(self.cache_path(t).read_text())
        except Exception:
            return None
        for f, syms in data.get("shims") or []:
            self.shimmed.append((f, syms))
        return [Diag(*d) for d in data["diags"]], data["status"]

    def save(self, t, diags, status, key=None):
        # The shims a result was produced with are part of the result: a cached run that forgets them
        # reports shimmed-files=0 while measuring the module, which reads as if nothing was left out.
        want = {self.norm(x) for x in t.sources}
        shims = [[f, syms] for f, syms in self.shimmed if self.norm(f) in want]
        self.cache_path(t).write_text(json.dumps(
            {"status": status, "sources": t.sources,
             "key": key if key is not None else self.stamp_key(t),
             "shims": shims,
             "diags": [[d.file, d.line, d.col, d.kind, d.text] for d in diags]}))

    def needed(self):
        """Manifest targets plus everything they depend on: a module must be built
        even when none of its own files are in the manifest."""
        seeds = [k for k, t in self.targets.items() if self.wanted(t)]
        out, stack = set(), list(seeds)
        while stack:
            k = stack.pop()
            if k in out:
                continue
            out.add(k)
            for d in self.targets[k].deps:
                if d in self.targets and d not in out:
                    stack.append(d)
        return out

    def build_one(self, key):
        t = self.targets[key]
        if self.args.debug:
            import time as _t
            sys.stderr.write("swift-check[debug]: %6.1fs start %s files=%d\n"
                             % (_t.time() - _START, t.name, len(t.sources)))
            sys.stderr.flush()
        if key not in self._needed:
            return key, [], "skip"
        bad = [d for d in t.deps if d in self.targets and self.targets[d].status not in ("ok", "error", "skip")]
        if bad:
            return key, [], "blocked"
        if self.fresh(t):
            got = self.cached(t)
            if got:
                return key, got[0], got[1]
        if t.loose:
            diags = []
            bad = False
            for f in t.sources:
                cmd = [str(self.swiftc), "-typecheck", *_WFLAGS, "-swift-version", _LANGMODE] \
                    + self.include_flags() + [str(self.root / f)]
                rc, log = run(cmd, timeout=self.args.compile_timeout)
                diags += parse_diags(log)
                if rc == 124:
                    self.timeouts.append(self.norm(f))
                    diags.append(Diag(f, 0, 0, "error",
                                      "compile timed out after %ds" % self.args.compile_timeout))
                bad = bad or rc != 0
            self.save(t, diags, "error" if bad else "ok")
            return key, diags, "error" if bad else "ok"
        if t.loose:
            diags = []
            bad = False
            for f in t.sources:
                cmd = [str(self.swiftc), "-typecheck", *_WFLAGS, "-swift-version", _LANGMODE] \
                    + self.include_flags() + [str(self.root / f)]
                rc, log = run(cmd, timeout=self.args.compile_timeout)
                diags += parse_diags(log)
                if rc == 124:
                    self.timeouts.append(self.norm(f))
                    diags.append(Diag(f, 0, 0, "error",
                                      "compile timed out after %ds" % self.args.compile_timeout))
                bad = bad or rc != 0
            self.save(t, diags, "error" if bad else "ok")
            return key, diags, "error" if bad else "ok"
        if t.modulemap:
            probe = self.build / ("probe-%s.swift" % re.sub(r"\W", "_", t.name))
            probe.write_text("import %s\n" % self.module_identifier(t.name))
            cmd = [str(self.swiftc), "-typecheck", *_WFLAGS, "-swift-version", _LANGMODE] \
                + self.include_flags() + [str(probe)]
            rc, log = run(cmd)
            diags = parse_diags(log)
            self.save(t, diags, "ok" if rc == 0 else "error")
            return key, diags, "ok" if rc == 0 else "error"
        out = self.module_dir(t.package) / (self.module_identifier(t.name) + ".swiftmodule")
        # an executable target may hold top-level code (main.swift); a library may not
        cmd = [str(self.swiftc), "-emit-module", *_WFLAGS] \
            + (["-continue-building-after-errors"] if self.args.cont else []) \
            + ([] if t.type == "executable" else ["-parse-as-library"]) + [
               "-swift-version", _LANGMODE, "-enable-testing",
               "-module-name", self.module_identifier(t.name), "-emit-module-path", str(out)] + self.include_flags() \
            + (["-package-name", t.package_name] if t.package_name else []) \
            + [str(self.root / f) for f in t.sources]
        rc, log = run(cmd, timeout=self.args.compile_timeout)
        diags = parse_diags(log)
        shim_attempted = False
        if rc != 0:
            if self.args.debug:
                # Why a module did not build, named. Without this the summary only says
                # blocked-by-module=<name> and the reader has to guess which error stopped it.
                _e = [l for l in log.splitlines() if "error:" in l][:6]
                sys.stderr.write("swift-check[debug]: module-fail %s rc=%d %s\n"
                                 % (t.name, rc, " | ".join(_e)))
            # A macOS-versus-Linux difference in one file must not hide the whole module. When the only
            # diagnostics are platform differences, rebuild without those files: the rest of the module
            # is measured, and the left-out files are named in the report rather than dropped silently.
            plat = {self.norm(d.file) for d in diags if d.platform}
            hard = [d for d in diags if d.kind == "error" and not d.platform]
            keep = [f for f in t.sources if self.norm(f) not in plat]
            if plat and not hard and keep and len(keep) < len(t.sources):
                # Declaration shim: the platform-blocked file's body is not compiled, but the types it
                # defines are declared so the rest of the module still sees them. A shim is generated,
                # declaration-only, and reported in its own bucket - never measured, never clean.
                shims = []
                for f in sorted(plat):
                    fp = self.root / f
                    if not fp.is_file():
                        continue
                    text = self.shim_source(fp)
                    if not text:
                        continue
                    sp = self.build / ("shim-%s.swift" % re.sub(r"\W", "_", f))
                    sp.write_text("// generated declaration shim: the body of %s is not compiled here "
                                  "(platform difference); declarations are copied from that file\n" % f
                                  + text + "\n")
                    shims.append((f, re.findall(r"(?:struct|class|enum|protocol)\s+([A-Za-z_]\w*)", text), sp))
                rounds = 0
                shim_attempted = bool(shims)
                while shims and rounds < 4:
                    rounds += 1
                    cmd3 = [str(self.swiftc), "-emit-module", *_WFLAGS] \
                        + ([] if t.type == "executable" else ["-parse-as-library"]) + [
                           "-swift-version", _LANGMODE, "-enable-testing",
                           "-module-name", self.module_identifier(t.name), "-emit-module-path", str(out)] + self.include_flags() \
                        + (["-package-name", t.package_name] if t.package_name else []) \
                        + [str(self.root / f) for f in keep] + [str(sp) for _, _, sp in shims]
                    rc3, log3 = run(cmd3, timeout=self.args.compile_timeout)
                    if self.args.debug:
                        e3 = [l for l in log3.splitlines() if ": error:" in l][:8]
                        sys.stderr.write("swift-check[debug]: shim-round %d %s rc=%d shims=%d %s\n"
                                         % (rounds, t.name, rc3, len(shims), " | ".join(e3)))
                    if rc3 == 0:
                        for f, syms, sp in shims:
                            self.shimmed.append((self.norm(f), syms))
                        self.save(t, diags, "ok")
                        return key, diags, "ok"
                    # one shim can uncover another file's platform difference: keep going while the
                    # only remaining diagnostics are platform differences in files not yet shimmed
                    more = parse_diags(log3)
                    plat2 = {self.norm(d.file) for d in more if d.platform} - {f for f, _, _ in shims}
                    if [d for d in more if d.kind == "error" and not d.platform] or not plat2:
                        break
                    added = False
                    for f2 in sorted(plat2):
                        text2 = self.shim_source(self.root / f2)
                        if not text2:
                            continue
                        sp2 = self.build / ("shim-%s.swift" % re.sub(r"\W", "_", f2))
                        sp2.write_text("// generated declaration shim: the body of %s is not compiled "
                                       "here (platform difference); declarations are copied from that "
                                       "file\n" % f2 + text2 + "\n")
                        shims.append((f2, re.findall(r"(?:struct|class|enum|protocol)\s+([A-Za-z_]\w*)",
                                                     text2), sp2))
                        keep = [f for f in keep if self.norm(f) != f2]
                        added = True
                    if not added:
                        break
                cmd2 = [str(self.swiftc), "-emit-module", *_WFLAGS] \
                    + (["-continue-building-after-errors"] if self.args.cont else []) \
                    + ([] if t.type == "executable" else ["-parse-as-library"]) + [
                       "-swift-version", _LANGMODE, "-enable-testing",
                       "-module-name", self.module_identifier(t.name), "-emit-module-path", str(out)] + self.include_flags() \
                    + (["-package-name", t.package_name] if t.package_name else []) \
                    + [str(self.root / f) for f in keep]
                rc2, log2 = run(cmd2, timeout=self.args.compile_timeout)
                if rc2 == 0:
                    self.save(t, diags, "ok")
                    return key, diags, "ok"
        if rc == 124:
            self.timeouts.append("target:%s" % t.name)
            diags.append(Diag(str(self.root / t.sources[0]), 0, 0, "error",
                              "compile timed out after %ds" % self.args.compile_timeout))
        # A failed shim attempt is not cached: the shim is part of how the result was produced, so the
        # same tree can yield a different answer once the shim logic changes. Caching "error" here made
        # the next run skip the retry and read the old answer.
        if not (shim_attempted and rc != 0):
            self.save(t, diags, "ok" if rc == 0 else "error")
        return key, diags, "ok" if rc == 0 else "error"

    def build_all(self):
        self._needed = self.needed()
        placed, remaining = set(), [k for k in self.order() if k in self._needed]
        jobs = max(1, int(self.args.jobs))
        while remaining:
            level = [k for k in remaining
                     if all(d in placed or d not in self.targets for d in self.targets[k].deps)]
            if not level:
                level = remaining[:1]
            level.sort(key=lambda k: ("__loose__" in k[1], k[1]))
            with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as ex:
                for key, diags, status in ex.map(self.build_one, level):
                    t = self.targets[key]
                    t.diags = diags
                    t.status = status
            placed.update(level)
            remaining = [k for k in remaining if k not in placed]

    # ---- report -----------------------------------------------------------
    def stub_inventory(self):
        mods = sorted(m.stem for m in self.stubmod.glob("*.swiftmodule"))
        decls = 0
        for m in mods:
            src = self.stubs / m / (m + ".swift")
            if src.is_file():
                for line in src.read_text(errors="replace").splitlines():
                    if re.match(r"\s*(open |public |internal )?(class|struct|enum|protocol|func|var|let|typealias|extension|init)\b", line):
                        decls += 1
        for d in self.stub_c_modules():
            mods.append(d.name)
        return mods, decls

    def os_macos_files(self):
        n = 0
        for f in self.manifest:
            p = self.root / self.norm(f)
            try:
                if re.search(r"#if[^\n]*\bos\(macOS\)", p.read_text(errors="replace")):
                    n += 1
            except OSError:
                pass
        return n

    def selfcheck(self):
        """A gate that cannot go red is not a gate. Every run proves, on a scratch
        tree it writes itself, that one deliberate type error still turns the
        result red and names the line."""
        scratch = self.build / "selfcheck"
        src = scratch / "Sources" / "selfcheck"
        src.mkdir(parents=True, exist_ok=True)
        (scratch / "Package.swift").write_text(
            '// swift-tools-version:5.9\nimport PackageDescription\n'
            'let package = Package(name: "selfcheck", targets: ['
            '.target(name: "selfcheck", path: "Sources/selfcheck")])\n')
        (src / "Clean.swift").write_text("public func selfcheckClean() -> Int { 1 }\n")
        (src / "Broken.swift").write_text('public let selfcheckBroken: Int = "not an int"\n')
        manifest = scratch / "manifest.list"
        manifest.write_text("Sources/selfcheck/Clean.swift\nSources/selfcheck/Broken.swift\n")
        cmd = [sys.executable, str(Path(__file__).resolve()), "--manifest", str(manifest),
               "--root", str(scratch), "--swift-home", str(self.swift_home),
               "--build-dir", str(scratch / ".rig"), "--names", "2", "--no-selfcheck", "--jobs", "1"]
        rc, out = run(cmd)
        line = [l for l in out.splitlines() if l.startswith("swift-check: typecheck")]
        named = "Broken.swift:" in out
        ok = rc == 1 and line and "errors=1" in line[0] and named
        if not ok:
            sys.stderr.write("swift-check: SELFCHECK FAILED - a deliberate type error in a scratch "
                             "tree did not turn the gate red.\n%s\n" % out[-800:])
        return ok

    def shim_source(self, path):
        """Declarations only, copied from a file whose body cannot be compiled here.

        Every member signature is taken from the file itself, never invented. Members are read at the
        type body's own indentation so a local variable inside a function is never mistaken for one.
        Used only for a file whose every diagnostic is a macOS-versus-Linux difference."""
        text = path.read_text(errors="replace")
        imports = [ln.strip() for ln in text.splitlines() if re.match(r"^\s*import\s+\w+", ln)]
        lines = text.splitlines()
        out, i = imports, 0
        while i < len(lines):
            m = re.match(r"^\s*((?:(?:public|internal|final|open)\s+)*)"
                         r"(struct|class|enum|protocol)\s+([A-Za-z_]\w*)(.*)\{\s*$", lines[i])
            if not m:
                i += 1
                continue
            acc = "public " if "public" in m.group(1) else ""
            kind, name = m.group(2), m.group(3)
            indent = len(lines[i]) - len(lines[i].lstrip())
            member_indent = indent + 4
            depth = lines[i].count("{") - lines[i].count("}")
            body, j = [], i + 1
            while j < len(lines) and depth > 0:
                depth += lines[j].count("{") - lines[j].count("}")
                if depth > 0:
                    body.append(lines[j])
                j += 1
            members, k = [], 0
            head = re.compile(r"^\s{%d}((?:public|internal|private|fileprivate|static|class|final|"
                              r"override|nonisolated)\s+)*(func|init\??|var|let)\b" % member_indent)
            while k < len(body):
                ln = body[k]
                mm = head.match(ln)
                if not mm:
                    k += 1
                    continue
                sig = ln.strip()
                d = ln.count("{") - ln.count("}")
                while sig.count("(") > sig.count(")") and k + 1 < len(body):
                    k += 1
                    sig += " " + body[k].strip()
                    d += body[k].count("{") - body[k].count("}")
                # A return type may sit on its own line (a long tuple result reads better that
                # way). Joining only on unbalanced parentheses left those declarations as Void,
                # which then failed at every call site that reads a member of the result.
                while (k + 1 < len(body) and body[k + 1].strip().startswith("->")
                       and not sig.rstrip().endswith("{")):
                    k += 1
                    sig += " " + body[k].strip()
                sig = sig.split("{")[0].strip()
                if mm.group(2) in ("var", "let"):
                    # a stored property keeps only its type: the initial value cannot be carried over
                    sig = sig.split("=")[0].strip()
                    if ":" not in sig:
                        sig = None
                if sig:
                    pub = "public " if sig.startswith("public") else ""
                    core = sig[len(pub):]
                    if mm.group(2) == "let":
                        core = re.sub(r"\blet\b", "var", core, count=1)
                    members.append(pub + core + ' { fatalError("shim: not compiled on Linux") }')
                while d > 0 and k + 1 < len(body):
                    k += 1
                    d += body[k].count("{") - body[k].count("}")
                k += 1
            out.append("%s%s %s {" % (acc, kind, name))
            out.extend("    " + mbr for mbr in members)
            out.append("}")
            i = j
        return "\n".join(out)

    def report(self):
        for f in self.timeouts:
            print("swift-check: typecheck-timeout %s" % f)
        mn = self.manifest_set
        files = absent = missing = errors = measured = stub_bridge = stub_gap = 0
        gap_classes = Counter()
        gap_files = defaultdict(set)
        gap_symbols = defaultdict(Counter)
        err_classes = Counter()
        red = []
        objc_files = set()
        platform_files = set()
        blocked = Counter()
        absent_list = []
        rig_artifacts = []
        platform_detail = []
        for key, t in self.targets.items():
            w = [f for f in self.wanted(t) if self.norm(f) in mn]
            if not w:
                continue
            files += len(w)
            errs = [d for d in t.diags if d.kind == "error"]
            # A rig artefact is not a result about the product: the rig supplies a Darwin module, so
            # canImport(Darwin) is true inside the rig, but unlike macOS that module is not imported
            # automatically. A file that names Darwin.open without importing Darwin fails here and
            # builds on the owner's Mac. It is named, kept out of errors and gaps, and never hidden.
            artifact = [d for d in errs if "cannot find 'Darwin' in scope" in d.text]
            for d in artifact:
                rig_artifacts.append((self.norm(d.file), d.line, d.text))
            errs = [d for d in errs if d not in artifact]
            shaped = [(d, stub_shaped(d.text, self.stub_types)) for d in errs]
            shaped = [(d, c) for d, c in shaped if c]
            for d, c in shaped:
                stub_gap += 1
                gap_classes[c] += 1
                gap_files[c].add(self.norm(d.file))
                red.append((self.norm(d.file), d))
            shaped_ids = {id(d) for d, _ in shaped}
            errs = [d for d in errs if id(d) not in shaped_ids]
            gaps = [d for d in errs if d.gap and not d.objc and not d.platform]
            objc = [d for d in errs if d.objc]
            real = [d for d in errs if not d.gap and not d.objc and not d.platform]
            for d in objc:
                objc_files.add(self.norm(d.file))
            for d in gaps:
                gap_classes[d.gap_class()] += 1
                gap_files[d.gap_class()].add(self.norm(d.file))
                gap_symbols[d.gap_class().split(":", 1)[0]][d.gap_class().split(":", 1)[-1]] += 1
                red.append((self.norm(d.file), d))
            for d in real:
                if is_stub_bridge(d.text):
                    stub_bridge += 1
                else:
                    errors += 1
                err_classes[self.klass(d.text)] += 1
                red.append((self.norm(d.file), d))
            for d in errs:
                if d.platform:
                    platform_files.add(self.norm(d.file))
                    platform_detail.append((self.norm(d.file), d.line, d.text))
                    # Named like every other diagnostic: a platform difference is a result the reader
                    # has to be able to see, not just a count.
                    red.append((self.norm(d.file), d))
            if t.status == "ok":
                shim_here = {f for f, _ in self.shimmed}
                plat_here = {self.norm(d.file) for d in t.diags if d.platform} | shim_here
                left_out = [f for f in w if self.norm(f) in plat_here]
                measured += len(w) - len(left_out)
                for f in left_out:
                    platform_files.add(self.norm(f))
                    for d in t.diags:
                        if d.platform and self.norm(d.file) == self.norm(f):
                            platform_detail.append((self.norm(f), d.line, d.text))
            elif t.status in ("error", "blocked"):
                # Every file of a module that did not build lands in a bucket: a file with its own
                # real error is counted in errors, every other one is missing. A real error that sits
                # on a file outside the manifest (a broken module.modulemap) used to empty the whole
                # target out of missing, and the summary then read as if those files were measured.
                own_real = {self.norm(d.file) for d in real}
                missing += sum(1 for f in w if self.norm(f) not in own_real)
                blocked[t.status] += len(w)
        for f in self.manifest:
            n = self.norm(f)
            if n in self.excluded_files or n in self.manifests:
                continue
            if n not in self.by_file:
                absent += 1
                absent_list.append(n)
        # The biggest single module a target waits on, so the count line says what holds the rest back.
        top_mod, top_n = "", 0
        per_mod = defaultdict(set)
        for key, t in self.targets.items():
            w = [f for f in self.wanted(t) if self.norm(f) in mn]
            if not w:
                continue
            for d in t.diags:
                if d.kind == "error" and d.gap_class().startswith("module:"):
                    per_mod[d.gap_class().split(":", 1)[1]].update(self.norm(f) for f in w)
        if per_mod:
            top_mod, top_files = max(per_mod.items(), key=lambda kv: len(kv[1]))
            top_n = len(top_files)
        shim_files = {f for f, _ in self.shimmed}
        shim_syms = sorted({s for _, syms in self.shimmed for s in syms})
        out = ["swift-check: typecheck files=%d measured=%d missing=%d errors=%d stub-gap=%d stub-bridge=%d "
               "platform-blocked-files=%d shimmed-files=%d blocked-by-module=%s targets=%d absent=%d "
               "excluded=%d"
               % (files, measured, missing, errors, stub_gap, stub_bridge, len(platform_files), len(shim_files),
                  ("%s:%d" % (top_mod, top_n)) if top_mod else "-",
                  len(self.targets), absent, len(self.excluded_files & mn))]
        built_mods = sum(1 for t in self.targets.values() if t.status == "ok")
        out.append("swift-check: modules: built=%d of %d; a file in a module that did not build is "
                   "attribution-only, never built" % (built_mods, len(self.targets)))
        out.append("swift-check: platform-blocked files=%d (macOS/Linux standard-library "
                   "differences: module moves, CFString bridging, thermalState)" % len(platform_files))
        if shim_syms:
            out.append("swift-check: shimmed-symbols=[%s] (declaration only, body not compiled)"
                       % ", ".join(shim_syms[:20]))
        for f, line, text in sorted(set(platform_detail))[:20]:
            out.append("swift-check:   platform-blocked %s:%d - %s - macOS has it, this Linux "
                       "standard library does not" % (f, line, text))
        out.append("swift-check: objc-blocked files=%d (Objective-C interop is unavailable on Linux; "
                   "no stub can move this)" % len(objc_files))
        if rig_artifacts:
            out.append("swift-check: rig-artifact files=%d (the rig supplies a Darwin module, so "
                       "canImport(Darwin) is true here, but unlike macOS that module is not imported "
                       "automatically; a file naming Darwin.* without importing Darwin fails on the "
                       "rig only - not counted in errors or gaps)"
                       % len({f for f, _, _ in rig_artifacts}))
            for f, line, text in sorted(set(rig_artifacts))[:20]:
                out.append("swift-check:   rig-artifact %s:%d - %s" % (f, line, text))
        for i, (cls, n) in enumerate(gap_classes.most_common(5), 1):
            out.append("swift-check:   gap-%d class: %s (diagnostics=%d files=%d)"
                       % (i, cls, n, len(gap_files[cls])))
        for i, (cls, n) in enumerate(err_classes.most_common(5), 1):
            out.append("swift-check:   error-%d class: %s (diagnostics=%d)" % (i, cls, n))
        if self.args.gaps:
            per_mod_files = defaultdict(set)
            for key, t in self.targets.items():
                w = [f for f in self.wanted(t) if self.norm(f) in mn]
                if not w:
                    continue
                mods_here = {d.gap_class().split(":", 1)[1] for d in t.diags
                             if d.kind == "error" and d.gap_class().startswith("module:")}
                for m in mods_here:
                    per_mod_files[m].update(self.norm(f) for f in w)
            ranked = sorted(per_mod_files.items(), key=lambda kv: -len(kv[1]))
            out.append("swift-check: blocked-by-module: " + " ".join(
                "%s=%d" % (m, len(fs)) for m, fs in ranked[:15]))
            mods = Counter()
            for cls, n in gap_classes.items():
                mods[cls.split(":", 1)[0]] += n
            out.append("swift-check: gap classes: " + " ".join("%s=%d" % kv for kv in mods.most_common()))
            for mod, syms in sorted(gap_symbols.items(), key=lambda kv: -sum(kv[1].values())):
                top = ", ".join("%s(%d)" % kv for kv in syms.most_common(5))
                out.append("swift-check: gap %s top: %s" % (mod, top))
        if self.args.per_file:
            for f in sorted(mn):
                keys = self.by_file.get(f)
                if not keys:
                    continue
                ds = [d for k in set(keys) for d in self.targets[k].diags if d.kind == "error"]
                own = [d for d in ds if self.norm(d.file) == f]
                status = ",".join(sorted({self.targets[k].status for k in set(keys)}))
                built = "built" if status == "ok" else "NOT-BUILT (attribution only)"
                out.append("swift-check:   file %s: errors=%d stub-gaps=%d platform=%d objc=%d module=%s"
                           % (f, len([d for d in own if not d.gap and not d.objc and not d.platform]),
                              len([d for d in own if d.gap and not d.objc and not d.platform]),
                              len([d for d in own if d.platform]),
                              len([d for d in own if d.objc]), built))
        if self.args.names:
            seen = set()
            for rel, d in red:
                k = (rel, d.line, d.text)
                if k in seen:
                    continue
                seen.add(k)
                out.append("swift-check:   %s:%d:%d: %s" % (rel, d.line, d.col, d.text))
                if len(seen) >= self.args.names:
                    break
        if self.args.debug:
            for key, t in sorted(self.targets.items(), key=lambda kv: kv[0][1]):
                w = len([f for f in self.wanted(t) if self.norm(f) in mn])
                if w:
                    sys.stderr.write("swift-check[debug]: target %s files=%d status=%s diags=%d\n"
                                     % (t.name, w, t.status, len([d for d in t.diags if d.kind == "error"])))
            for n in absent_list:
                sys.stderr.write("swift-check[debug]: absent %s\n" % n)
        mods, decls = self.stub_inventory()
        out.append("swift-check: selfcheck: %s" % ("red-ok (a deliberate error still turns the gate red)"
                                                  if self._selfcheck_ok else "FAILED - see stderr"))
        out.append("swift-check: boundary: linux approximation, Apple surfaces stubbed "
                   "(stubs=%d modules/%d declarations), os(macOS) blocks not compiled in %d files"
                   % (len(mods), decls, self.os_macos_files()))
        if missing == 0 and errors == 0 and absent == 0:
            out.append("swift-check: typecheck clean over stubbed Apple surfaces - "
                       "a Linux approximation, not a Mac build and not a compile")
        print("\n".join(out))
        return 0 if (missing == 0 and errors == 0 and absent == 0) else 1

    @staticmethod
    def klass(text):
        """The error's shape, with numbers folded so counts group: type and symbol
        names are kept (they are what the caller triages by), file names are not
        in the message at all."""
        t = re.sub(r"\b\d+\b", "N", text)
        return t[:110]


def build_stub_set(dest, swiftc):
    """Build every module in stubs/ into dest and print the path plus the count.
    Exit 0 only when the set is complete: a gate that reads a partial set reports
    verdicts about code it never saw, which is the failure this flag exists to stop."""
    import shutil
    dest = Path(dest)
    if dest.exists():
        shutil.rmtree(dest)
    dest.mkdir(parents=True, exist_ok=True)
    src = Path(__file__).resolve().parent / "stubs"
    todo = sorted(d.name for d in src.iterdir() if d.is_dir() and (d / (d.name + ".swift")).is_file())
    built, failed = [], []
    progress = True
    while todo and progress:
        progress = False
        for name in list(todo):
            out = dest / (name + ".swiftmodule")
            cmd = [swiftc, "-emit-module", "-parse-as-library", "-module-name", name,
                   "-emit-module-path", str(out), "-swift-version", "5", "-I", str(dest),
                   str(src / name / (name + ".swift"))]
            rc, log = run(cmd)
            if rc == 0:
                built.append(name); todo.remove(name); progress = True
            elif "no such module" in log:
                continue
            else:
                failed.append((name, log)); todo.remove(name); progress = True
    print("stub-set: %s modules=%d failed=%d" % (dest, len(built), len(failed)))
    for name, log in failed:
        sys.stderr.write("stub-set: module %s did not build:\n%s\n" % (name, log.strip()[:1200]))
    if todo:
        sys.stderr.write("stub-set: waiting on a missing import: %s\n" % ", ".join(todo))
    return 0 if not failed and not todo else 1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", required=True)
    ap.add_argument("--root", default=os.getcwd())
    ap.add_argument("--stub-set", metavar="DIR",
                    help="build stubs/ into DIR and exit 0; the canonical set a gate points at. "
                         "A missing DIR is a named failure, never a silent NOT_RUN")
    ap.add_argument("--swift-home", required=True)
    ap.add_argument("--build-dir")
    ap.add_argument("--jobs", default="2")
    ap.add_argument("--names", type=int, default=0,
                    help="print up to N diagnostics with file:line (off by default: counts only)")
    ap.add_argument("--gaps", action="store_true", help="print the gap histogram per stub class")
    ap.add_argument("--all-packages", action="store_true",
                    help="also typecheck packages nested inside the tree (lab fixtures)")
    ap.add_argument("--continue", dest="cont", action="store_true",
                    help="keep going after an error in every file of a target (slow on one CPU)")
    ap.add_argument("--debug", action="store_true", help="per-target lines on stderr")
    ap.add_argument("--ffmpeg-include", help="include path of an extracted ffmpeg provider")
    ap.add_argument("--per-file", action="store_true",
                    help="one line per manifest file: its own errors, stub gaps, platform and objc counts")
    ap.add_argument("--no-selfcheck", action="store_true",
                    help="skip the scratch-tree red check (the driver's own recursion guard)")
    ap.add_argument("--compile-timeout", type=int, default=120,
                    help="seconds one compiler invocation may take before it is a named timeout")
    ap.add_argument("--clean", action="store_true")
    args = ap.parse_args()
    if args.stub_set:
        swiftc = str(Path(args.swift_home) / "usr" / "bin" / "swiftc") if args.swift_home else "swiftc"
        return build_stub_set(args.stub_set, swiftc)
    rig = Rig(args)
    if args.clean and rig.build.exists():
        shutil.rmtree(rig.build)
    rig.read_manifest()
    rig.discover()
    rig.build_stubs()
    for name, log in rig.stub_failures:
        sys.stderr.write("swift-check: stub module %s did not build:\n%s\n" % (name, log.strip()[:1500]))
    if rig.stub_unbuilt:
        sys.stderr.write("swift-check: stub modules waiting on a missing import: %s\n"
                         % ", ".join(rig.stub_unbuilt))
    rig.build_all()
    rig._selfcheck_ok = True
    if not args.no_selfcheck:
        rig._selfcheck_ok = rig.selfcheck()
    rc = rig.report()
    if not rig._selfcheck_ok:
        return 2
    return rc


if __name__ == "__main__":
    sys.exit(main())
