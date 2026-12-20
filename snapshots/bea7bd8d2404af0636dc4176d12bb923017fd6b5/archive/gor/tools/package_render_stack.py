#!/usr/bin/env python3
"""Packaging step: generate provider/render-stack-v1.json from the FINAL SIGNED executable and put it where the app looks.

  python3 tools/package_render_stack.py --app <project>/.gor-autoupdate/.../gor.app --project <project> --layout release --commit <sha40>
  python3 tools/package_render_stack.py --app <project>/gor.app                       --project <project> --layout sibling

Where (the same two roots as GORResources.renderStackDeclarationURL, in the same order):
  release : <project>/.gor-autoupdate/releases/<sha40>/provider/render-stack-v1.json   (auto-update release set; the app's Contents/Resources/gor-resource-root must name that release root)
  sibling : <project>/Resources/provider/render-stack-v1.json                           (daily layout: the app bundle parent's sibling Resources)
NEVER inside the .app: the declaration holds the signed executable's SHA-256, and a file inside the bundle is sealed by the signature it would have to describe. The step refuses a destination
under the app, refuses symlinked destination components, and refuses a release root that the app's marker does not name.

Order in the build: build -> sign -> THIS STEP (hashes Contents/MacOS/gor as signed) -> codesign verify / bootcheck -> rename/swap. A rename or swap keeps the executable bytes, so the hash holds. Re-signing or
rebuilding after this step makes the app report the encoder leg absent ("render-stack declaration is for a different build"): run the step again.
Needs the provider env of the build (GOR_EXPORT_PREFIX, GOR_EXPORT_LINK): the probe is linked against the same archives. Mac execution NOT_RUN; the Linux contract is tested by Tests/Structure/export_render_stack_packaging_test.py."""
import argparse, os, re, subprocess, sys, json, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import export_render_stack as ers

DIR_NAME = "provider"          # == ExportRenderStackDeclaration.directoryName (checked by the structure test)
FILE_NAME = "render-stack-v1.json"   # == ExportRenderStackDeclaration.fileName
SHA40 = re.compile(r"^[0-9a-f]{40}$")

def fail(m): sys.exit("package_render_stack: refused: " + m)

def real_dir_chain(path, stop):
    """Every existing component from `stop` down must be a real directory (no symlinks)."""
    rel = os.path.relpath(path, stop)
    cur = stop
    for part in ([] if rel == "." else rel.split(os.sep)):
        cur = os.path.join(cur, part)
        if os.path.lexists(cur) and (os.path.islink(cur) or not os.path.isdir(cur)):
            fail("destination component is a symlink or not a directory: " + cur)

def destination(project, layout, commit, app):
    project = os.path.realpath(project)
    if layout == "release":
        if not commit or not SHA40.match(commit): fail("release layout needs an exact lowercase sha40 --commit")
        root = os.path.join(project, ".gor-autoupdate", "releases", commit)
        if not os.path.isdir(root) or os.path.islink(root): fail("release resource set missing: " + root)
        marker = os.path.join(app, "Contents", "Resources", "gor-resource-root")
        if not os.path.isfile(marker) or os.path.islink(marker): fail("app has no gor-resource-root marker")
        if open(marker).read().strip() != root: fail("app marker does not name this release root")
        base = root
    elif layout == "sibling":
        base = os.path.join(project, "Resources")
        if os.path.islink(base): fail("Resources is a symlink")
        os.makedirs(base, exist_ok=True)
    else:
        fail("unknown layout")
    dest = os.path.join(base, DIR_NAME)
    real_app = os.path.realpath(app)
    if os.path.commonpath([os.path.realpath(dest), real_app]) == real_app: fail("destination is inside the app bundle")
    real_dir_chain(dest, project)
    return dest

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--app", required=True); ap.add_argument("--project", required=True)
    ap.add_argument("--layout", required=True, choices=["release", "sibling"]); ap.add_argument("--commit")
    ap.add_argument("--prefix", default=os.environ.get("GOR_EXPORT_PREFIX")); ap.add_argument("--link", default=os.environ.get("GOR_EXPORT_LINK")); ap.add_argument("--cc", default="cc")
    ap.add_argument("--skip-codesign-verify", action="store_true", help="tests only: Linux has no codesign; never used on the Mac build")
    a = ap.parse_args()
    if not a.prefix or not a.link: fail("GOR_EXPORT_PREFIX and GOR_EXPORT_LINK are required (the provider env of this build)")
    app = os.path.realpath(a.app); exe = os.path.join(app, "Contents", "MacOS", "gor")
    if not os.path.isfile(exe) or os.path.islink(exe): fail("no executable at " + exe)
    if not a.skip_codesign_verify:
        r = subprocess.run(["/usr/bin/codesign", "--verify", "--strict", app], capture_output=True, text=True)
        if r.returncode != 0: fail("codesign --verify failed (sign before packaging): " + r.stderr.strip()[-300:])
    dest = destination(a.project, a.layout, a.commit, app)
    d = ers.build(a.prefix, a.link, exe, a.cc)
    os.makedirs(dest, exist_ok=True)
    out = os.path.join(dest, FILE_NAME)
    fd, tmp = tempfile.mkstemp(dir=dest, prefix=".rs-")
    with os.fdopen(fd, "w") as f: json.dump(d, f, indent=2, sort_keys=True); f.write("\n"); f.flush(); os.fsync(f.fileno())
    os.chmod(tmp, 0o644); os.replace(tmp, out)
    again, _ = ers.sha256_file(exe)
    if again != d["artifact"]["sha256"]: fail("executable changed while packaging")
    print("wrote", out, "artifact", again[:8], "ffmpeg", d["provider"]["ffmpegVersion"])

if __name__ == "__main__": main()
