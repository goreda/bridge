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


"""199az delta piece: a paused player is never scanned. fireWTCropRetry re-checks isPlaying at fire
time: a timer armed while playing that fires after a pause re-arms (+30 s, no budget charge, no scan)
instead of scanning. Static anchors on PPController.swift; behaviour check is a Python mirror."""
import pathlib, sys
PP = (pathlib.Path(__file__).resolve().gor_src('PPController.swift')).read_text()
fails = []
def check(n, ok):
    print(("ok   " if ok else "FAIL ") + n)
    if not ok: fails.append(n)
helper = PP.split("private func fireWTCropRetry(_ scheduled: String,token:Int) {", 1)[1].split("\n    }", 1)[0]
check("fire-time isPlaying re-check: paused re-arms +30s and never scans",
      "if !isPlaying" in helper and "retry re-armed: playback paused, no scan" in helper
      and ".now() + 30" in helper and "self.fireWTCropRetry(scheduled,token:token)" in helper)
check("the paused re-arm keeps the scheduled file identity guard",
      "guard let self, self.currentFilePath == scheduled else { return }" in helper)
check("the paused re-arm never re-charges the per-file attempt count", "wtCropRetry" not in helper)
check("thermal defer still intact below the pause check", "if HeatTelemetry.thermalPressure" in helper)
# mirror: schedule while playing, pause before the fire
def delay(n): return 2 if n <= 1 else 5 if n == 2 else 10 if n == 3 else 30
class Retry:
    def __init__(self):
        self.playing = True; self.hot = False; self.n = 0; self.scans = 0; self.armed = None
    def schedule(self):
        self.n += 1; self.armed = delay(self.n)
    def fire(self):
        if self.armed is None: return "none"
        self.armed = None
        if not self.playing: self.armed = 30; return "re-armed(paused)"
        if self.hot: self.armed = 30; return "re-armed(hot)"
        self.scans += 1; return "scan"
r = Retry(); r.schedule()            # indecisive while playing: attempt 1 fires in +2s
r.playing = False                    # the user pauses before it fires
outcomes = [r.fire(), r.fire()]
check("mirror: paused fires only re-arm (+30s), zero scans, attempt count untouched",
      outcomes == ["re-armed(paused)", "re-armed(paused)"] and r.scans == 0 and r.n == 1 and r.armed == 30)
r.playing = True
check("mirror: after the resume the same retry scans, still attempt 1", r.fire() == "scan" and r.scans == 1)
r.hot = True; r.schedule()
check("mirror: hot fire still defers (thermal path untouched)", r.fire() == "re-armed(hot)" and r.scans == 1)
print("PASS" if not fails else "FAIL"); sys.exit(1 if fails else 0)

