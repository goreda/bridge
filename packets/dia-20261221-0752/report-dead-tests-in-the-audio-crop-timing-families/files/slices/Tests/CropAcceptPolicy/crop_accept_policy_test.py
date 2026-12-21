#!/usr/bin/env python3
"""Owner VR report 03:19: stale auto crop video-crop=8000x722+0+1636 on an 8000x4000 SBS film plus eye aspect ~5.5 fed to vr180-look.
Pins Sources/gor/CropAcceptPolicy.swift and its three PPController call sites, and replays the incident timeline through a Python model of the
onResult gate (drop = nothing applied, no UI crop, no video-crop, no eye aspect)."""
def _threed_split():
    import importlib.util as _iu, pathlib as _pl
    _d = _pl.Path(__file__).resolve().parent
    while not (_d / 'Tests/Structure/threed_split.py').exists():
        assert _d != _d.parent, 'Tests/Structure/threed_split.py not found'
        _d = _d.parent
    _s = _iu.spec_from_file_location('threed_split', _d / 'Tests/Structure/threed_split.py')
    _m = _iu.module_from_spec(_s); _s.loader.exec_module(_m); return _m
import importlib.util as _iu, pathlib as _pl
def _pp_split():
    _d = _pl.Path(__file__).resolve().parent
    while not (_d / 'Tests/Structure/pp_split.py').exists():
        _d = _d.parent
    _s = _iu.spec_from_file_location('pp_split', _d / 'Tests/Structure/pp_split.py')
    _m = _iu.module_from_spec(_s); _s.loader.exec_module(_m); return _m
import pathlib, re, sys
root = pathlib.Path(__file__).resolve().parents[2]
def _policy_text():
    """Resolve the policy by its principal type. The relocated-region markers this file used to slice on
    were dropped when the region was inlined into the ThreeD split, so slicing on them found nothing and
    the file could not run at all (2026-12-21)."""
    import pathlib as _pl
    text = (_threed_split().path(root)).read_text()
    start = text.index('enum CropAcceptPolicy {')
    return text[start:text.index('\n}\n', start) + 3]
pol = _policy_text(); ppc = (_pp_split().path(root,'PPController.swift')).read_text()
fails = []
def check(n, ok):
    print(('PASS ' if ok else 'FAIL ') + n)
    if not ok: fails.append(n)
check('policy constants', 'maxPlayheadDrift: Double = 60' in pol and 'minKeptFraction: Double = 0.55' in pol)
check('policy: stream drift rule exempts manual redetect', 'if rect != nil, stream, !manual {' in pol and 'abs(nowPlayhead - s) > maxPlayheadDrift' in pol and 'samples.isEmpty' in pol)
check('policy: the rect space is named and enforced before any measurement', 'static func unitSpace(' in pol and pol.index('!unitSpace(r)') < pol.index('abs(nowPlayhead - s) > maxPlayheadDrift'))
check('policy: stereo plausibility on both axes', 'Double(r.width) >= minKeptFraction && Double(r.height) >= minKeptFraction' in pol)
gate = ppc[ppc.index('cropDetector.onResult = {'):]; gate = gate[:gate.index('let early')]
check('onResult: policy gate precedes result handling; detector never overwrites source eye aspect', 'CropAcceptPolicy.accepts(' in gate and 'acceptSourceEyeAspect' not in ppc[ppc.index('cropDetector.onResult = {'):ppc.index('cropDetector.onStatus = {')])
check('onResult: stereo = decoded source or scanner measured per-eye halves', 'stereo: self.cropDetector.stereoSBS || self.cropDetector.perEyeAspect != nil' in gate and 'manual: self.manualRedetectInFlight' in gate and 'stream: CropDetector.isWTPlayback(self.currentFilePath)' in gate)
_hits = [q for q in (root/'Sources/gor').rglob('PPController-Crop.swift')]
assert len(_hits) == 1, 'PPController-Crop.swift candidates: %s' % _hits
ppcrop = _hits[0].read_text()
rc = ppcrop[ppcrop.index('func requestRealCrop'):]
check('requestRealCrop: the rect is validated as a unit rect before the token query', 'guard rect.minX>=0,rect.minY>=0,rect.width>0,rect.height>0,rect.maxX<=1,rect.maxY<=1' in rc)
check('requestRealCrop: the detector never feeds the source eye aspect', 'acceptSourceEyeAspect' not in ppc and 'acceptSourceEyeAspect' not in ppcrop)
check('automatic scan start records the playhead', 'cropScanGuard.begin(playhead: currentTime)' in ppc and 'dimensions ready' in ppc[max(0, ppc.index('cropScanGuard.begin(playhead: currentTime)') - 200):ppc.index('cropScanGuard.begin(playhead: currentTime)')])
def accepts(rect, stereo, start, now, stream, manual, drift=60.0, kept=0.55, space=True):
    if rect is not None and not space: return False   # rect outside unit space: refused on its space, never measured
    if rect is not None and stream and not manual and start is not None and abs(now - start) > drift: return False
    if rect is not None and stereo and not (rect[0] >= kept and rect[1] >= kept): return False
    return True
def on_result(rect, **kw):   # returns actions taken
    if not accepts(rect, **kw): return []
    acts = ['revert'] if rect is None else ['ui_crop', 'video_crop']
    return acts
W, H = 8000, 4000; bad = (1.0, 722 / H)
inc = on_result(bad, stereo=True, start=244.0, now=1632.0, stream=True, manual=False)
check('incident (stream scan 244 s -> 1632 s, 8000x722 of 8000x4000): nothing applied', inc == [])
check('the same 8000x722 rect handed over in pixels is refused on its coordinate space alone', on_result(bad, stereo=False, start=1632.0, now=1640.0, stream=False, manual=True, space=False) == [])
check('same rect without drift is still refused on a stereo film (keeps %.1f%% of height)' % (bad[1]*100), on_result(bad, stereo=True, start=1632.0, now=1640.0, stream=True, manual=False) == [])
check('same rect on a stereo film via a non-stream file: refused', on_result(bad, stereo=True, start=0.0, now=2000.0, stream=False, manual=False) == [])
check('recovery: rescan from the new playhead finds the full frame (no bars) -> accepted without source-aspect mutation', on_result(None, stereo=True, start=1632.0, now=1700.0, stream=True, manual=False) == ['revert'])
check('legit SBS letterbox (1920x800 of 1920x1080 per eye) is accepted', on_result((1.0, 800 / 1080), stereo=True, start=10.0, now=70.0, stream=True, manual=False) == ['ui_crop', 'video_crop'])
check('flat 2D film with a deep letterbox (2.76:1 in 16:9) is untouched by the stereo rule', on_result((1.0, 0.64), stereo=False, start=0.0, now=5.0, stream=False, manual=False) != [])
check('flat 2D stream, drift: dropped (samples are from another part of the film)', on_result((1.0, 0.8), stereo=False, start=0.0, now=500.0, stream=True, manual=False) == [])
check('manual redetect is exempt from drift (user asked at this playhead)', on_result((1.0, 0.8), stereo=False, start=0.0, now=500.0, stream=True, manual=True) != [])
check('"no bars" result is never dropped for drift', on_result(None, stereo=True, start=0.0, now=900.0, stream=True, manual=False) == ['revert'])
print('crop accept policy: %d failure(s)' % len(fails)); sys.exit(1 if fails else 0)

