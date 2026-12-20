#!/usr/bin/env python3
"""Packaging contract for provider/render-stack-v1.json (Lane A): where tools/package_render_stack.py puts the declaration must be where GORResources.renderStackDeclarationURL looks,
never inside the signed bundle, bound to the final executable, and the Mac link line must be one string across the build script and Package.swift.
Linux runs the real script against a fake app/project layout and the real linked provider archives (needs GOR_EXPORT_PREFIX/GOR_EXPORT_LINK: absent = NOT_RUN rc 3, never PASS).
NOT_RUN here: the Mac build, codesign, GORResources itself (AppKit file; checked at source level only)."""
import hashlib, json, os, re, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def read(p): return open(os.path.join(ROOT, p)).read()
fails = []
def check(c, m):
    print(("ok   " if c else "FAIL ") + m)
    if not c: fails.append(m)

# 1. One name on both sides, and GORResources uses the shared constants, release set first, then sibling, never bundled.
sw = read("Sources/gor/Export/Encoding.swift"); py = read("tools/package_render_stack.py"); build = read("Sources/gor/Core/Build.swift")
check(re.search(r'directoryName = "provider"', sw) and re.search(r'DIR_NAME = "provider"', py), "directory name equal in Swift and the packaging script")
check(re.search(r'fileName = "render-stack-v1.json"', sw) and re.search(r'FILE_NAME = "render-stack-v1.json"', py), "file name equal in Swift and the packaging script")
m = re.search(r"static func renderStackDeclarationURL\(\) -> URL\? \{(.*?)\n    \}", build, re.S)
body = m.group(1) if m else ""
check(bool(m) and "releaseDir(ExportRenderStackDeclaration.directoryName) ?? externalDir(ExportRenderStackDeclaration.directoryName)" in body, "GORResources: release set, then sibling Resources, from the shared constants")
check(m is not None and "bundledDir" not in body, "GORResources: bundle-internal Resources is not a declaration location")
check("encoderEvidence(declaration: URL?" in read("Sources/gor/Export/Encoding.swift") and "Bundle.main.resourceURL" not in read("Sources/gor/Export/Encoding.swift").split("static func encoderEvidence")[1].split("Test seam")[0], "backend has no second default declaration path")

# 2. Link line: Package.swift macOS libs == build script libs; --print-env equals the line Package.swift demands.
pk = read("Package.swift"); sh = read("tools/build-export-provider-macos.sh")
mac = re.search(r'#elseif os\(macOS\)\s*let providerHostSupported = true\s*let providerSystemLibs = "([^"]+)"', pk)
shl = re.search(r'^LIBS_SYSTEM="([^"]+)"', sh, re.M)
check(bool(mac) and bool(shl) and mac.group(1) == shl.group(1), "macOS system libs equal in Package.swift and tools/build-export-provider-macos.sh")
with tempfile.TemporaryDirectory() as pfx:
    out = subprocess.run(["bash", os.path.join(ROOT, "tools/build-export-provider-macos.sh"), "--print-env", pfx], capture_output=True, text=True).stdout
    real = os.path.realpath(pfx); lib = real + "/lib"
    want = " ".join("%s/lib%s.a" % (lib, a) for a in ["avformat", "avcodec", "x264", "x265", "swscale", "swresample", "avutil"]) + " " + (mac.group(1) if mac else "?")
    check(("GOR_EXPORT_LINK='%s'" % want) in out, "--print-env prints exactly the link line Package.swift demands")
check(all(x in sh for x in ["40973d44970dbc83ef302b0609f2e74982be2d85916dd2ee7472d30678a7abe6", "f05c59f2e83d494c36307025dca2d3afc6b4d185f3a3453d06cc4fecd7094057", "663531f341c5389f460d730e62e10a4fcca3428ca2ca109693867bc5fe2e2807"]), "build script pins the three source hashes of record D")

# 3. The real script on fake layouts.
if not (os.environ.get("GOR_EXPORT_PREFIX") and os.environ.get("GOR_EXPORT_LINK")):
    print("NOT_RUN script behaviour: provider env absent"); print("FAILED" if fails else "PARTIAL (script behaviour NOT_RUN)"); sys.exit(1 if fails else 3)
SCRIPT = os.path.join(ROOT, "tools/package_render_stack.py")
def run(*args): return subprocess.run([sys.executable, SCRIPT, "--skip-codesign-verify", *args], capture_output=True, text=True)
def mkapp(base, exe=b"signed-executable-bytes", marker=None):
    app = os.path.join(base, "gor.app"); os.makedirs(app + "/Contents/MacOS"); os.makedirs(app + "/Contents/Resources")
    open(app + "/Contents/MacOS/gor", "wb").write(exe)
    if marker: open(app + "/Contents/Resources/gor-resource-root", "w").write(marker + "\n")
    return app
SHA = "a" * 40
with tempfile.TemporaryDirectory() as proj:
    proj = os.path.realpath(proj)
    root = proj + "/.gor-autoupdate/releases/" + SHA; os.makedirs(root)
    app = mkapp(proj, marker=root)
    r = run("--app", app, "--project", proj, "--layout", "release", "--commit", SHA)
    f = root + "/provider/render-stack-v1.json"
    check(r.returncode == 0 and os.path.isfile(f), "release layout writes <project>/.gor-autoupdate/releases/<sha40>/provider/render-stack-v1.json")
    d = json.load(open(f)) if os.path.isfile(f) else {}
    check(d.get("artifact", {}).get("sha256") == hashlib.sha256(b"signed-executable-bytes").hexdigest(), "declaration binds the executable's SHA-256")
    check(not os.path.exists(app + "/Contents/Resources/provider"), "nothing is written into the app bundle")
    open(app + "/Contents/MacOS/gor", "wb").write(b"re-signed bytes")
    check(json.load(open(f))["artifact"]["sha256"] != hashlib.sha256(b"re-signed bytes").hexdigest(), "a changed executable no longer matches the packaged declaration (stale until repackaged)")
    check(run("--app", app, "--project", proj, "--layout", "release", "--commit", "b" * 40).returncode != 0, "release root that does not exist is refused")
    check(run("--app", app, "--project", proj, "--layout", "release", "--commit", "A" * 40).returncode != 0, "non-lowercase or non-sha40 commit refused")
    check(run("--app", app, "--project", proj, "--layout", "release").returncode != 0, "release layout without a commit refused")
    other = proj + "/.gor-autoupdate/releases/" + "c" * 40; os.makedirs(other)
    check(run("--app", app, "--project", proj, "--layout", "release", "--commit", "c" * 40).returncode != 0, "marker that names a different release root is refused")
with tempfile.TemporaryDirectory() as proj:
    proj = os.path.realpath(proj); app = mkapp(proj)
    r = run("--app", app, "--project", proj, "--layout", "sibling")
    check(r.returncode == 0 and os.path.isfile(proj + "/Resources/provider/render-stack-v1.json"), "sibling layout writes <project>/Resources/provider/render-stack-v1.json")
with tempfile.TemporaryDirectory() as proj:
    proj = os.path.realpath(proj); app = mkapp(proj); os.makedirs(proj + "/elsewhere"); os.symlink(proj + "/elsewhere", proj + "/Resources")
    check(run("--app", app, "--project", proj, "--layout", "sibling").returncode != 0, "symlinked Resources refused")
with tempfile.TemporaryDirectory() as proj:
    proj = os.path.realpath(proj); app = mkapp(proj); os.makedirs(proj + "/Resources"); os.makedirs(proj + "/elsewhere"); os.symlink(proj + "/elsewhere", proj + "/Resources/provider")
    check(run("--app", app, "--project", proj, "--layout", "sibling").returncode != 0 and not os.path.exists(proj + "/elsewhere/render-stack-v1.json"), "symlinked provider directory refused, nothing written through it")
with tempfile.TemporaryDirectory() as proj:
    proj = os.path.realpath(proj); up = "A" * 40; root = proj + "/.gor-autoupdate/releases/" + up; os.makedirs(root); app = mkapp(proj, marker=root)
    check(run("--app", app, "--project", proj, "--layout", "release", "--commit", up).returncode != 0 and not os.path.exists(root + "/provider"), "uppercase commit refused even when that directory and marker exist")
with tempfile.TemporaryDirectory() as proj:
    proj = os.path.realpath(proj); app = mkapp(proj)
    r = run("--app", app, "--project", app + "/Contents", "--layout", "sibling")
    check(r.returncode != 0 and not os.path.exists(app + "/Contents/Resources/provider"), "destination inside the app bundle refused (project root under the app), nothing written")
with tempfile.TemporaryDirectory() as proj:
    proj = os.path.realpath(proj); app = mkapp(proj); env = dict(os.environ); env.pop("GOR_EXPORT_PREFIX"); env.pop("GOR_EXPORT_LINK")
    check(subprocess.run([sys.executable, SCRIPT, "--skip-codesign-verify", "--app", app, "--project", proj, "--layout", "sibling"], capture_output=True, env=env).returncode != 0, "no provider env: refused, nothing written")
    check(not os.path.exists(proj + "/Resources/provider/render-stack-v1.json"), "refusal wrote no declaration")
with tempfile.TemporaryDirectory() as proj:
    proj = os.path.realpath(proj); app = mkapp(proj)
    r = subprocess.run([sys.executable, SCRIPT, "--app", app, "--project", proj, "--layout", "sibling"], capture_output=True, text=True)
    check(r.returncode != 0 and not os.path.exists(proj + "/Resources/provider"), "without the skip flag, an unsigned or non-Mac app fails codesign verification and writes nothing")
print("FAILED" if fails else "PASS export render-stack packaging: %d fails" % len(fails)); sys.exit(1 if fails else 0)
