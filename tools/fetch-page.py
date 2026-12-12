#!/usr/bin/env python3
"""Direct-HTTP read of a bridge page (the desk's primary intake route).

Usage: tools/fetch-page.py NAME FRAME_URL_FILE [OUTDIR]

Route, established 2026-12-12 (round 354) after the desk lost its copy:
  the browser gives the page frame URL (tools cloud_browser list-frames, depth 1);
  that frame's index.html carries `const configuration={host, lease}`;
  the page's own bytes are `{host}/main.js?lease={lease}` - the document text is
  embedded in that bundle, which is why the read is 14 MB (1ns) and 49 MB (in2).

The lease expires ~60 seconds after the page loads, so the frame URL must be
fetched while the browser lease is still held: acquire, navigate, list-frames,
then run this, then release. Releasing first makes the host answer 404.

Entry ids are printed for change detection: 1ns writes "G1279 | 2026-..." and
in2 writes "H-0978", - different shapes, both handled.
"""
"""Direct-HTTP read of a bridge page. Usage: fetch.py NAME FRAME_URL_FILE [OUTDIR]
Route (established 2026-12-12, round 354): the frame URL carries the lease; its
configuration names the content host and the lease; the page's bytes are that host's
/main.js?lease=<lease>. The lease lives ~60 seconds from page load, so this must run
while the browser lease is still held.
"""
import sys, re, json, urllib.request, hashlib, os
name = sys.argv[1]; frame_file = sys.argv[2]; outdir = sys.argv[3] if len(sys.argv) > 3 else "/tmp/pages"
UA = ("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/131.0 Safari/537.36")
def get(url, ref="https://files.instinct.com/"):
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Referer": ref, "Accept": "*/*"})
    return urllib.request.urlopen(req, timeout=120).read()
frame = open(frame_file).read().strip()
shell = get(frame)
cfg = json.loads(re.search(r"const configuration=(\{.*?\});", shell.decode(), re.S).group(1))
host, lease = cfg["host"], cfg["lease"]
data = get(host + "/main.js?lease=" + lease)
path = os.path.join(outdir, name + ".payload")
open(path, "wb").write(data)
text = data.decode("utf-8", "replace")
# ids appear as an entry heading inside the bundle's document string: "G1279 | 2026-..."
gnums = [int(x) for x in re.findall(r"G(\d{3,4}) \|", text)]
hnums = [int(x) for x in re.findall(r"H-(\d{4})(?: \||\")", text)]
ids = gnums + hnums
newest = ("G%d" % max(gnums)) if gnums else ("H-%04d" % max(hnums) if hnums else "none")
print("FETCH %s bytes=%d sha256=%s newest=%s ids=%d requests=%d path=%s"
      % (name, len(data), hashlib.sha256(data).hexdigest(), newest, len(ids),
         text.count("| REQUEST"), path))
