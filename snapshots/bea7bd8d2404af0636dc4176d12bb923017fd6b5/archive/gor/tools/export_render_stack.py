#!/usr/bin/env python3
"""Generates provider/render-stack-v1.json from real build output (Lane A).

gen:  python3 tools/export_render_stack.py gen --artifact PATH --out FILE [--prefix P] [--link LINE] [--cc cc]
  1. builds tools/export-render-stack/probe.c with Sources/gorencode/gor_export.c against the SAME archives (GOR_EXPORT_PREFIX / GOR_EXPORT_LINK, the recorded link line),
  2. runs it: the provider identity and the codec availability are MEASURED from the linked libraries, nothing is typed in here,
  3. hashes the artifact (SHA-256 + size) and writes the declaration. The admitted encoder set and colour tuple are the standing admission (x264 8-bit, x265 10-bit, matroska,
     limited BT.709/709/709); the generator REFUSES to write a declaration for an encoder the probe did not find available.
The declaration is bound to the artifact by hash, so rebuilding the artifact without regenerating it makes the app report the encoder leg absent (stale declaration).
Not run here: macOS (probe/link line untested on Darwin)."""
import argparse, hashlib, json, os, shlex, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ARCHIVES = ["avformat", "avcodec", "x264", "x265", "swscale", "swresample", "avutil"]

def link_flags(prefix, link):
    """One argv element per provider archive, then the system libraries exactly as the recorded line spells them.
    The prefix lives under ~/Library/Application Support (block 2470 J1/J2), so it contains a space: splitting the WHOLE
    recorded line on whitespace cut every archive path into ".../Library/Application" + "Support/gor/...", and cc reported
    the second half as a missing file (2026-12-15, after signing, after the same split was fixed in Package.swift). The
    recorded line is still checked against the archives of THIS prefix; only the system-library tail is split, and those
    tokens never contain a space."""
    archives = ["%s/lib/lib%s.a" % (prefix, a) for a in ARCHIVES]
    head = " ".join(archives)
    if not (link == head or link.startswith(head + " ")):
        sys.exit("GOR_EXPORT_LINK must be the recorded provider link line for this prefix: %s [system libs]" % head)
    return archives + link[len(head):].split()

def sha256_file(p):
    h = hashlib.sha256(); n = 0
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b); n += len(b)
    return h.hexdigest(), n

def bounded(text, head=2000, tail=2000):
    """First `head` and last `tail` chars of compiler output: the first errors are the root cause, the last ones the summary. Never more than head+tail+marker."""
    if len(text) <= head + tail: return text
    return text[:head] + "\n[... %d chars omitted ...]\n" % (len(text) - head - tail) + text[len(text) - tail:]

def probe(prefix, link, cc):
    with tempfile.TemporaryDirectory() as d:
        exe = os.path.join(d, "probe")
        cmd = [cc, "-O1", "-I", prefix + "/include", "-I", os.path.join(ROOT, "Sources/gorencode/include"),
               os.path.join(ROOT, "Sources/gorencode/gor_export.c"), os.path.join(HERE, "export-render-stack/probe.c"), "-o", exe] + link_flags(prefix, link)
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.returncode != 0:
            sys.exit("probe build failed (rc %d)\ncommand: %s\n%s" % (r.returncode, bounded(" ".join(shlex.quote(c) for c in cmd), 2000, 0), bounded(r.stderr)))
        r = subprocess.run([exe], capture_output=True, text=True)
        if r.returncode != 0:
            sys.exit("probe run failed rc %d" % r.returncode)
        return json.loads(r.stdout)

def build(prefix, link, artifact, cc):
    pv = probe(prefix, link, cc)
    for c in ("libx264", "libx265"):
        if not pv["available"].get(c):
            sys.exit("refusing to declare %s: the linked provider does not report it available" % c)
    cfg = pv.pop("avcodecConfiguration"); pv.pop("available")
    pv["avcodecConfigurationSHA256"] = hashlib.sha256(cfg.encode()).hexdigest()
    sha, size = sha256_file(artifact)
    return {
        "schema": "gor.render-stack.v1",
        "artifact": {"name": os.path.basename(artifact), "sha256": sha, "size": size},
        "provider": pv,
        "encoders": [{"codec": "libx264", "bitDepth": 8, "containers": ["matroska"]}, {"codec": "libx265", "bitDepth": 10, "containers": ["matroska"]}],
        "colour": {"primaries": 1, "transfer": 1, "matrix": 1, "range": "limited"},
        "archives": {a: sha256_file("%s/lib/lib%s.a" % (prefix, a))[0] for a in ARCHIVES},
    }

def main():
    ap = argparse.ArgumentParser(); sub = ap.add_subparsers(dest="cmd", required=True)
    g = sub.add_parser("gen"); g.add_argument("--artifact", required=True); g.add_argument("--out", required=True)
    g.add_argument("--prefix", default=os.environ.get("GOR_EXPORT_PREFIX")); g.add_argument("--link", default=os.environ.get("GOR_EXPORT_LINK")); g.add_argument("--cc", default="cc")
    a = ap.parse_args()
    if not a.prefix or not a.link: sys.exit("GOR_EXPORT_PREFIX and GOR_EXPORT_LINK (or --prefix/--link) are required")
    d = build(a.prefix, a.link, a.artifact, a.cc)
    os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
    with open(a.out, "w") as f: json.dump(d, f, indent=2, sort_keys=True); f.write("\n")
    print("wrote", a.out, "artifact", d["artifact"]["sha256"][:8], "ffmpeg", d["provider"]["ffmpegVersion"])

if __name__ == "__main__": main()
