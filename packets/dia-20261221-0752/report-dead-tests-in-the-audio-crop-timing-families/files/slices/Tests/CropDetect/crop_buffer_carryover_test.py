#!/usr/bin/env python3
def gor_src(name):
    """Resolve a product Swift source by content, never by stored path (Step-0 harness rule):
    unique basename, else unique `// MARK: - <name>` fold section, else unique fold header
    comment, else unique principal-type definition. Raises with candidates, never guesses."""
    import pathlib as _p, re as _r
    d = _p.Path(__file__).resolve().parent
    while not (d/'Sources/gor').is_dir():
        assert d != d.parent, 'Sources/gor not found above '+str(__file__)
        d = d.parent
    files = list((d/'Sources/gor').rglob('*.swift'))
    hits = [p for p in files if p.name == name]
    if len(hits) != 1:
        texts = {p: p.read_text(errors='ignore') for p in files}
        pats = [lambda t: ('// MARK: - '+name) in t,
                lambda t: _r.search(r'(?m)^//\s*'+_r.escape(name)+r'\s', t),
                lambda t: _r.search(r'\b(class|struct|enum|actor)\s+'+_r.escape(name[:-6])+r'[\w]*\b', t)]
        for pat in pats:
            hits = [p for p, t in texts.items() if pat(t)]
            if len(hits) == 1: break
    assert len(hits) == 1, 'gor_src '+name+' candidates: '+(', '.join(str(p) for p in hits) or 'none')
    return hits[0]


"""199az delta piece: no buffer carry-over across files. lastSeekableEnd (and lastVideoTrackID) are
zeroed on every file transition - mpv path change and start-file via resetCropForOpening, and the
embedded acceptEmbedded new-file path - so a previous long file's buffer end can never become the next
file's scannedEnd (which would suppress the buffer-growth restart until the new file buffers past the
old file's end). Static anchors on PPController.swift; behaviour check is a Python mirror with a
negative control showing the bug the fix kills."""
import pathlib, sys
PP = (pathlib.Path(__file__).resolve().gor_src('PPController.swift')).read_text()
fails = []
def check(n, ok):
    print(("ok   " if ok else "FAIL ") + n)
    if not ok: fails.append(n)
reset = PP.split("private func resetCropForOpening() {", 1)[1].split("\n    }", 1)[0]
check("file transition zeroes the buffer end and track id (start-file and mpv path change)",
      "lastSeekableEnd = 0; lastVideoTrackID = 0" in reset)
emb = PP.split("if let source,source.path != currentFilePath {", 1)[1].split("if let time=state.timePos", 1)[0]
check("the embedded new-file path zeroes them too", "lastSeekableEnd=0;lastVideoTrackID=0" in emb)
check("the monotonic update is the only other write (lastSeekableEnd never shrinks mid-file)",
      PP.count("lastSeekableEnd = end") == 1 and "if end > lastSeekableEnd { lastSeekableEnd = end }" in PP)
# mirror
class Buffer:
    def __init__(self):
        self.seek_end = 0.0; self.entries = {}; self.current = ""; self.crop = None; self.restarts = []
    def open(self, path):
        self.current = path; self.seek_end = 0.0          # the fix: zeroed on a file transition
    def poll(self, end):
        if end > self.seek_end: self.seek_end = end
        p = self.entries.get(self.current)
        if p and self.crop is None and end > p[1] + 2:
            self.restarts.append(self.current); self.entries.pop(self.current)
    def indecisive(self):
        n = self.entries[self.current][0] if self.current in self.entries else 0
        self.entries[self.current] = (n + 1, self.seek_end)
b = Buffer()
b.open("A"); b.poll(900); b.indecisive()                  # long file A buffered to 900s, search armed
b.open("B"); b.poll(120); b.indecisive()                  # new file B: its own buffer is 120s
check("mirror: B's first entry records B's own scanned end (120s), not A's 900s", b.entries["B"] == (1, 120))
b.poll(200)                                               # B's buffer grows to 200s
check("mirror: growth past B's scanned range restarts B's search", b.restarts == ["B"])
b2 = Buffer()
b2.open("A"); b2.poll(900); b2.indecisive()
b2.current = "B"                                          # the bug: no zeroing on the transition
b2.poll(120); b2.indecisive(); b2.poll(200)
check("mirror: the carried-over value would have suppressed the restart (the bug this fix kills)",
      b2.entries["B"] == (1, 900) and b2.restarts == [])
print("PASS" if not fails else "FAIL"); sys.exit(1 if fails else 0)

