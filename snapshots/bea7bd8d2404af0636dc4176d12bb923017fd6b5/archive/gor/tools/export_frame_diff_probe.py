#!/usr/bin/env python3
"""Debug tool (199em item 2 done-criterion): frame diff of an export-recipe frame against the PLAYING mpv's own screenshot at three times. Never part of Start. The playing mpv is only READ and
screenshotted: no seek, no pause, no property write. You pause it at a time yourself and run `snap` there, three times.

  snap   --ipc SOCK --out DIR --n 1     reads the playing mpv (pause, time-pos, path, the 10 F1 look properties, vf, cscale, client-list, options/script-opts, osd-dimensions) and takes
                                        `screenshot-to-file DIR/play-1.png video`; writes DIR/snap-1.json. Refuses when the player is not paused (a running frame is not a fixed frame).
  render --mpv BIN --config-dir DIR --out DIR --n 1
                                        starts a SECOND mpv with the export recipe (the same arguments ExportMpvProcessSource builds: --load-scripts=no, one --script= per Photon-family client,
                                        --script-opts-add per option, the 10 properties and vf/cscale pinned over IPC), seeks it to the recorded time-pos, takes DIR/render-1.png, closes it.
  diff   --out DIR --n 1                compares play-N.png with render-N.png sample by sample (stdlib PNG decode, no colour handling). Prints one line per time, exit 0 = all EQUAL.
  all    ...                            diff for every n found in DIR; exit 0 only when at least 3 pairs exist and every pair is EQUAL.

This is the RECIPE probe: a Python re-implementation of the Swift route's arguments and pins, so it proves the recipe (scripts + opts + pins + vf/cscale) on the owner's Mac, not the Swift code. The
Swift route's own frame 0 is checked by GOR_EXPORT_KEEP_PROBE=1 + export_mpv_png_compare.py."""
import argparse, glob, json, os, re, socket, subprocess, sys, tempfile, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from export_mpv_png_compare import decode_png

F1 = ["glsl-shaders", "glsl-shader-opts", "gamma", "target-peak", "target-trc", "target-contrast", "video-crop", "video-rotate", "video-aspect-override", "deinterlace"]

def ipc(sock_path, args, timeout=10.0):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(timeout); s.connect(sock_path)
    try:
        s.sendall((json.dumps({"command": args, "request_id": 7}) + "\n").encode())
        buf = b''; end = time.time() + timeout
        while time.time() < end:
            buf += s.recv(65536)
            for line in buf.split(b'\n'):
                try: o = json.loads(line)
                except Exception: continue
                if o.get("request_id") == 7:
                    if o.get("error") != "success": raise RuntimeError("mpv refused %s: %s" % (args[0], o.get("error")))
                    return o.get("data")
        raise RuntimeError("no reply for %s" % args[0])
    finally: s.close()

def photon_family(name): return name.startswith("photon") or name == "vr180_look"
def client_name(f):
    stem = os.path.splitext(os.path.basename(f))[0]
    return ''.join(c if (c.isascii() and (c.isalnum() or c == '_')) else '_' for c in stem)

def recipe_args(snap, config_dir, sock, shot_dir):
    """The export instance's arguments from a snap (mirrors ExportMpvProcessSource.open + ExportMpvPlayingState.plan)."""
    files = sorted(os.listdir(os.path.join(config_dir, "scripts"))) if os.path.isdir(os.path.join(config_dir, "scripts")) else []
    # mpv has no client-list property: the scripts the playing mpv loads are its autoload rule (every *.lua in <config-dir>/scripts when load-scripts is on) plus its explicit `scripts`
    allf = ([(os.path.join(config_dir, "scripts", f), client_name(f)) for f in files if f.endswith(".lua")] if snap.get("load-scripts") is not False else [])
    allf += [(e, client_name(e)) for e in snap.get("scripts") or [] if e not in [x for x, _ in allf]]
    paths = [x for x, n in allf if photon_family(n)]; notl = sorted(n for x, n in allf if not photon_family(n))
    a = ["--config-dir=" + config_dir, "--input-ipc-server=" + sock, "--idle=yes", "--force-window=yes", "--keep-open=always", "--pause", "--no-border", "--no-osc",
         "--no-input-default-bindings", "--no-native-fs", "--geometry=+0+0", "--autofit=320x180", "--macos-app-activation-policy=prohibited", "--load-scripts=no", "--no-ontop", "--ao=null",
         "--rebase-start-time=no", "--save-position-on-quit=no", "--cache=no", "--hr-seek=yes", "--screenshot-format=png", "--screenshot-high-bit-depth=yes",
         "--screenshot-png-compression=1", "--screenshot-directory=" + shot_dir, "--msg-level=all=error,shader=v", "--term-status-msg=", "--window-minimized=yes"]
    a += ["--script=" + p for p in sorted(paths)]
    for k in sorted(snap["script-opts"]):
        if any(k.startswith(n + "-") or k.startswith(n + "_") for n in notl): continue
        a.append("--script-opts-add=%s=%s" % (k, snap["script-opts"][k]))
    return a, sorted(paths), notl

def cmd_snap(a):
    os.makedirs(a.out, exist_ok=True)
    g = lambda p: ipc(a.ipc, ["get_property", p])
    def opt(p):
        try: return g(p)
        except Exception: return None
    if g("pause") is not True: print("snap: refused, the player is not paused (pause it at the wanted frame first)"); return 2
    snap = {"path": g("path"), "time-pos": g("time-pos"), "props": {p: g(p) for p in F1}, "vf": g("vf"), "cscale": opt("cscale") or "", "script-opts": g("options/script-opts"), "osd-dimensions": g("osd-dimensions")}
    png = os.path.join(a.out, "play-%d.png" % a.n)
    if os.path.exists(png): os.remove(png)
    ipc(a.ipc, ["screenshot-to-file", png, "video"], 30)
    if g("time-pos") != snap["time-pos"] or g("pause") is not True: print("snap: refused, the player moved while it was read"); return 2
    json.dump(snap, open(os.path.join(a.out, "snap-%d.json" % a.n), "w"), indent=1, sort_keys=True)
    print("snap %d: time-pos=%s path=%s osd=%s" % (a.n, snap["time-pos"], snap["path"], snap["osd-dimensions"])); return 0

def cmd_render(a):
    snap = json.load(open(os.path.join(a.out, "snap-%d.json" % a.n)))
    d = tempfile.mkdtemp(prefix="gor-fd-"); sock = os.path.join(d, "i.sock")
    args, paths, notl = recipe_args(snap, a.config_dir, sock, d)
    names = [client_name(x) for x in paths]
    args = [("--msg-level=all=error,shader=v" + "".join(",%s=info" % n for n in names)) if x == "--msg-level=all=error,shader=v" else x for x in args]
    outf = open(os.path.join(d, "mpv.out"), "wb")
    p = subprocess.Popen([a.mpv] + args + [snap["path"]], stdout=outf, stderr=outf)
    try:
        t0 = time.time()
        while not os.path.exists(sock):
            if p.poll() is not None or time.time() - t0 > 20: print("render: no ipc socket"); return 2
            time.sleep(0.05)
        while True:
            try:
                if ipc(sock, ["get_property", "pause"]) is True and ipc(sock, ["get_property", "idle-active"]) is False and ipc(sock, ["get_property", "time-pos"]) is not None: break
            except Exception: pass
            if time.time() - t0 > 30: print("render: file did not load"); return 2
            time.sleep(0.1)
        want = set(names); t1 = time.time(); have = set()
        while time.time() - t1 < 10 and not want <= have:
            txt = open(os.path.join(d, "mpv.out"), errors="replace").read(); have = set(n for n in want if "[%s] " % n in txt); time.sleep(0.1)
        time.sleep(0.5)
        print("render %d: scripts loaded=%s notLoaded=%s silent=%s" % (a.n, ",".join(os.path.basename(x) for x in paths), ",".join(notl), ",".join(sorted(want - have))))
        for k in ["glsl-shader-opts", "glsl-shaders"] + [x for x in F1 if x not in ("glsl-shader-opts", "glsl-shaders")]:
            v = snap["props"].get(k)
            if v in (None, "", [], {}): continue
            ipc(sock, ["set_property", k, v])
        ipc(sock, ["set_property", "vf", snap["vf"]])
        if snap["cscale"]: ipc(sock, ["set_property", "cscale", snap["cscale"]])
        ipc(sock, ["seek", snap["time-pos"], "absolute+exact"])
        t2 = time.time()
        while True:
            tp = ipc(sock, ["get_property", "time-pos"])
            if ipc(sock, ["get_property", "pause"]) is True and tp is not None and abs(tp - snap["time-pos"]) < 0.0005: break
            if time.time() - t2 > 20: print("render: seek did not settle (time-pos=%s)" % tp); return 2
            time.sleep(0.05)
        time.sleep(0.3)
        out = os.path.join(a.out, "render-%d.png" % a.n)
        if os.path.exists(out): os.remove(out)
        ipc(sock, ["screenshot-to-file", out, "video"], 30)
        for k in F1:   # the pins must still be the playing values after the scripts had their say
            v = snap["props"].get(k)
            if v in (None, "", [], {}): continue
            if ipc(sock, ["get_property", k]) != v: print("render %d: property %s moved from the playing value (scripts re-derived it)" % (a.n, k)); return 3
        print("render %d: wrote %s" % (a.n, out)); return 0
    finally:
        p.terminate()
        try: p.wait(5)
        except Exception: p.kill()

def png_diff(pa, pb):
    wa, ha, da, ca, ra = decode_png(open(pa, "rb").read()); wb, hb, db, cb, rb = decode_png(open(pb, "rb").read())
    if (wa, ha, da, ca) != (wb, hb, db, cb): return "layout %sx%s d%s c%s vs %sx%s d%s c%s" % (wa, ha, da, ca, wb, hb, db, cb), None
    n = diff = mx = 0; sb = da // 8
    for y in range(ha):
        x1, x2 = ra[y], rb[y]
        if x1 == x2: n += len(x1); continue
        for i in range(len(x1)):
            n += 1
            if x1[i] != x2[i]: diff += 1; mx = max(mx, abs(x1[i] - x2[i]))
    return None, (n, diff, mx)

def cmd_diff(a):
    pa, pb = os.path.join(a.out, "play-%d.png" % a.n), os.path.join(a.out, "render-%d.png" % a.n)
    why, res = png_diff(pa, pb)
    if why: print("frame-diff %d: verdict=DIFFERENT reason=%s" % (a.n, why)); return 1
    n, d, mx = res
    print("frame-diff %d: bytes=%d differing=%d maxAbs=%d verdict=%s" % (a.n, n, d, mx, "EQUAL" if d == 0 else "DIFFERENT")); return 0 if d == 0 else 1

def cmd_all(a):
    ns = sorted(int(re.search(r"play-(\d+)\.png", f).group(1)) for f in glob.glob(os.path.join(a.out, "play-*.png")) if os.path.exists(f.replace("play-", "render-")))
    rc = 0
    for n in ns: a.n = n; rc |= cmd_diff(a)
    if len(ns) < 3: print("frame-diff: only %d pair(s); the criterion needs three times" % len(ns)); rc |= 4
    return rc

def main(argv):
    ap = argparse.ArgumentParser(); sp = ap.add_subparsers(dest="c", required=True)
    for name, fn in (("snap", cmd_snap), ("render", cmd_render), ("diff", cmd_diff), ("all", cmd_all)):
        q = sp.add_parser(name); q.add_argument("--out", required=True); q.set_defaults(fn=fn)
        if name != "all": q.add_argument("--n", type=int, required=True)
        if name == "snap": q.add_argument("--ipc", required=True)
        if name == "render": q.add_argument("--mpv", required=True); q.add_argument("--config-dir", required=True)
    a = ap.parse_args(argv); return a.fn(a)

if __name__ == "__main__": sys.exit(main(sys.argv[1:]))
