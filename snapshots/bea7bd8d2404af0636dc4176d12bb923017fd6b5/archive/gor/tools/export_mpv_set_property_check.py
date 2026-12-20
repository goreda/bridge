#!/usr/bin/env python3
"""Debug tool (Linux or Mac): start a real mpv (--vo=null --idle, no scripts, no config) and set every F1 look property the way the export render instance does (native value from the canonical
text, then the text through set_property_string as the fallback), plus the other set_property calls of the export path, and print one line per case: mpv's answer and the readback. Use the SHIPPED mpv:
  python3 tools/export_mpv_set_property_check.py --mpv /path/to/mpv --file clip.mp4
Exit 0 = every case the render instance would send was accepted; 1 = a refusal (the lines say which property and value); 2 = no mpv given. It changes nothing outside its own temp socket."""
import argparse, json, os, re, socket, subprocess, sys, tempfile, time

def native(t):
    """Mirror of ExportMpvLook.nativeValue (Swift)."""
    if t == "true": return True
    if t == "false": return False
    if re.fullmatch(r'-?[0-9]+', t) and abs(int(t)) < 2**53: return int(t)
    if re.fullmatch(r'-?[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?', t): return float(t)
    return t

# canonical texts photon-common canonical_prop_string yields for what the playing mpv reports, per F1 property
CASES = {"gamma": ["0", "-3"], "target-peak": ["auto", "203"], "video-rotate": ["0", "90"], "video-aspect-override": ["-1", "0", "2.1026694045174539"],
         "deinterlace": ["false", "true"], "target-trc": ["auto", "bt.1886"], "target-contrast": ["auto", "1000"], "video-crop": ["", "200x100+10+10"], "target-prim": ["bt.709"]}

class Ipc:
    def __init__(self, path):
        self.s = socket.socket(socket.AF_UNIX); self.s.connect(path); self.f = self.s.makefile("rw"); self.n = 0
    def cmd(self, *a):
        self.n += 1; self.f.write(json.dumps({"command": list(a), "request_id": self.n}) + "\n"); self.f.flush()
        while True:
            o = json.loads(self.f.readline())
            if o.get("request_id") == self.n: return o.get("error"), o.get("data")

def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--mpv"); ap.add_argument("--file"); ap.add_argument("--env", action="append", default=[])
    a = ap.parse_args()
    if not a.mpv or not a.file: print("NOT_RUN: give --mpv and --file"); return 2
    d = tempfile.mkdtemp(prefix="gor-spc-"); sock = os.path.join(d, "i.sock")
    env = dict(os.environ); [env.update([e.split("=", 1)]) for e in a.env]
    p = subprocess.Popen([a.mpv, "--vo=null", "--ao=null", "--idle=yes", "--pause", "--load-scripts=no", "--no-config", "--input-ipc-server=" + sock, "--msg-level=all=error", a.file],
                         env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        for _ in range(200):
            if os.path.exists(sock): break
            time.sleep(0.05)
        ipc = Ipc(sock); t0 = time.time()
        while time.time() - t0 < 20 and ipc.cmd("get_property", "time-pos")[0] != "success": time.sleep(0.1)
        ver = ipc.cmd("get_property", "mpv-version")[1]; print("mpv", ver); bad = 0
        for k, vs in CASES.items():
            if ipc.cmd("get_property", k)[0] == "property not found": print(f"{k:24} not a property of this mpv (skipped)"); continue
            for v in vs:
                if v == "": print(f"{k:24} {v!r:20} skipped: an empty value is never set"); continue
                e1 = ipc.cmd("set_property", k, native(v))[0]
                e2 = ipc.cmd("set_property_string", k, v)[0] if e1 != "success" else "-"
                ok = e1 == "success" or e2 == "success"; bad += not ok
                print(f"{k:24} {v!r:20} native={native(v)!r:10} set_property={e1:12} text_fallback={e2:12} readback={ipc.cmd('get_property', k)[1]!r} {'OK' if ok else 'REFUSED'}")
        for name, val in [("glsl-shaders", []), ("vf", []), ("cscale", "bilinear")]:
            e = ipc.cmd("set_property", name, val)[0]; bad += e != "success"; print(f"{name:24} {json.dumps(val):20} set_property={e} {'OK' if e == 'success' else 'REFUSED'}")
        e = ipc.cmd("set_property", "glsl-shader-opts", {"photon-grain/GR_ANIM_BUCKET": "1.000000"})[0]
        print(f"{'glsl-shader-opts':24} {'{bucket}':20} set_property={e} (a mpv without this property says property not found: not a refusal of the render instance's route on mpv >= the shipped one)")
        print("REFUSED cases:", bad); return 1 if bad else 0
    finally:
        p.terminate()
if __name__ == "__main__": sys.exit(main())
