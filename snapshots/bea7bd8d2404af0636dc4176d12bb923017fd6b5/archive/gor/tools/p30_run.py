#!/usr/bin/python3
"""P30: 60 s fixture played through the gorav engine by the exact app binary; writes the metrics json that
candidate_gate.py p30-parse/assemble reads. elapsed_s = media PTS span; host_elapsed_s kept separate (never relabelled as media).

  p30_run.py --app BIN --out p30.json [--seconds 60] [--ffmpeg F --ffprobe P] [--workdir DIR]

Missing metric => null (never 0). Row schema from check.py (consumer); emitter source and a real sample are not available: sample_verified=false.
Every subprocess is bounded. Only the Popen'd exact binary is signalled; no name/bundle-id kill.
"""
import argparse, hashlib, json, os, shutil, subprocess, sys, time, uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent

def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''): h.update(b)
    return h.hexdigest()

def verify_pins():
    pins = json.loads((HERE / 'p30_pins.json').read_text())
    for name, key in (('p30_fixture_60s.py', 'generator_sha256'), ('p30_fixture_60s_spec.json', 'spec_sha256')):
        if sha(HERE / name) != pins[key]: raise RuntimeError('P30 pin mismatch: ' + name)
    return pins

def find_tool(name, given):
    for c in ([given] if given else []) + [str(HERE.parent / 'Resources/vendor/mpv/bin' / name), shutil.which(name)]:
        if c and Path(c).is_file() and os.access(c, os.X_OK): return str(Path(c).resolve())
    raise RuntimeError('no executable ' + name)

def num(x): return isinstance(x, (int, float)) and not isinstance(x, bool) and x == x and abs(x) != float('inf')

def extract(rows, mapping, rid, fixture_sha):
    """Real schema per check.py. Any identity/seek/cap/EOS problem => metrics stay null and the reason is returned.
    Clocks are kept apart: row timestamp = host monotonic (ProcessInfo.systemUptime) => host_elapsed_s only; elapsed_s = MEDIA span from
    the observed video/decoded PTS (seconds). Nested timing now/paced/anchorClock are ShellClock t0-relative seconds; lateness = paced - pts
    (positive = late). presented = accepted sink.show (not scanout); drops = liveDropped."""
    out = {'presented': None, 'dropped': None, 'elapsed_s': None, 'host_elapsed_s': None, 'media_pts_field': None, 'decoded_pts_span_diagnostic_s': None, 'decoded_pts_monotonic_diagnostic': None, 'lateness_freshness': 'unknown', 'lateness_stats': None, 'lateness_unit': None, 'lateness_samples': None}
    f = mapping['row_fields']; m = mapping['media']
    if len(rows) < 2: return out, 'insufficient snapshots'
    for r in rows:
        if (r.get('backend'), r.get('runID'), r.get('fixtureSHA256')) != ('native', rid, fixture_sha): return out, 'identity mismatch'
        if r.get(f['seek']) != 0 or isinstance(r.get(f['seek']), bool): return out, 'seek epoch missing or non-zero'
        if not isinstance(r.get(f['cap']), bool): return out, 'capReached missing or not a boolean (schema not as expected)'
        if r[f['cap']]: return out, 'telemetry cap reached'
        sc = r.get(f['schema'])
        if isinstance(sc, bool) or sc != mapping['schema_expected']: return out, 'row schema missing or != %s: emitter/carrier schema not verified' % mapping['schema_expected']
        for ck in (f['presented'], f['dropped']):
            if ck in r and (isinstance(r[ck], bool) or not isinstance(r[ck], int) or r[ck] < 0): return out, 'counter %s is not a non-negative integer' % ck
        if f['eos'] in r and not isinstance(r[f['eos']], bool): return out, 'eos is not a boolean'
        if not num(r.get(f['time'])): return out, 'timestamp absent'
    gens = {r.get('generation') for r in rows}
    if len(gens) != 1 or not all(isinstance(g, int) and not isinstance(g, bool) for g in gens): return out, 'generation missing or changed'
    for k in (f['time'], f['presented'], f['dropped']):
        seq = [r.get(k) for r in rows if num(r.get(k))]
        if any(b < a for a, b in zip(seq, seq[1:])): return out, 'counter/time not monotonic: ' + k
    last = rows[-1]
    if last.get(f['summary_kind']) != 'summary' or last.get(f['eos']) is not True: return out, 'clean EOS summary missing'
    if num(last.get(f['presented'])): out['presented'] = last[f['presented']]
    if num(last.get(f['dropped'])): out['dropped'] = last[f['dropped']]
    out['host_elapsed_s'] = round(last[f['time']] - rows[0][f['time']], 3)   # host wall/monotonic: reported, never called media elapsed
    why = None
    # Only the accepted-frame videoPTS can set elapsed_s, and only when it never goes backwards (tolerance 0: max-min would hide a jump).
    # decodedPTS is DIAGNOSTIC ONLY (producer semantics not bound; no source-backed reorder allowance): span reported, never used as media elapsed.
    vv = [r['videoPTS'] for r in rows if num(r.get('videoPTS'))]
    if len(vv) >= 2:
        if any(b < a for a, b in zip(vv, vv[1:])): return out, 'videoPTS goes backwards at seekEpoch 0 (tolerance 0): media span not trustworthy'
        out['media_pts_field'] = 'videoPTS'; out['elapsed_s'] = round(max(vv) - min(vv), 3)
    dv = [r['decodedPTS'] for r in rows if num(r.get('decodedPTS'))]
    if len(dv) >= 2:
        out['decoded_pts_span_diagnostic_s'] = round(max(dv) - min(dv), 3)
        out['decoded_pts_monotonic_diagnostic'] = all(b >= a for a, b in zip(dv, dv[1:]))
    if out['elapsed_s'] is None:
        why = 'no observed accepted-frame videoPTS span (absent or single-valued; decodedPTS is diagnostic only): media elapsed unknown'
    elif out['presented'] is not None and out['dropped'] is not None:
        expect = (out['presented'] + out['dropped']) / m['fixture_fps']
        if expect <= 0 or abs(out['elapsed_s'] - expect) / expect > 0.05:
            why = 'media PTS span %.2f s disagrees with (presented+dropped)/%d = %.2f s by >5%%' % (out['elapsed_s'], m['fixture_fps'], expect); out['elapsed_s'] = None
    samples = []; bad = None; seen = set()
    for r in rows:
        raw = r.get(f['timing_json'])
        if isinstance(raw, str) and raw:
            try: t = json.loads(raw)
            except ValueError: continue
            for smp in (t.get('samples') or []) if isinstance(t, dict) else []:
                if not isinstance(smp, dict) or not num(smp.get('lateness')): continue
                if not (num(smp.get('paced')) and num(smp.get('pts'))) or abs(smp['lateness'] - (smp['paced'] - smp['pts'])) > 1e-3:
                    bad = 'timing sample lateness != paced - pts (units or fields not as stated)'; continue
                key = (smp.get('epoch'), smp.get('revision'), smp.get('kind'), smp.get('decision'), smp.get('now'), smp.get('pts'), smp.get('paced'))
                if key in seen: continue   # the same payload repeats across rows: count each sample once
                seen.add(key); samples.append(smp['lateness'])   # negative = early, valid; never clamped
    if bad: samples = []; why = why or bad
    out['lateness_freshness'] = 'ticket-bound-verified' if mapping['latency'].get('ticket_bound_fix_verified') is True else 'unknown'
    if samples and out['lateness_freshness'] != 'ticket-bound-verified': why = why or 'timing payload age unknown (stale-pending timing can ride a newer row; dedupe does not prove freshness)'
    out['lateness_samples'] = samples or None
    out['lateness_stats'] = None
    if samples:
        ss = sorted(samples); out['lateness_stats'] = {'n': len(ss), 'min': ss[0], 'max': ss[-1], 'mean': round(sum(ss) / len(ss), 6), 'p95': ss[min(len(ss) - 1, int(0.95 * len(ss)))]}
    pv = mapping['latency'].get('producer_verified') is True
    out['lateness_unit'] = mapping['latency'].get('unit') if (samples and pv) else None
    if samples and not pv: why = why or 'lateness unit/producer not verified against a native sample: unit stays null'
    return out, why

WIRING = (b'GOR_PLAYBACK_LOG_PATH', b'GOR_PLAYBACK_RUN_ID', b'GOR_PLAYBACK_FIXTURE_SHA256', b'GOR_PLAYBACK_LOG_BACKEND', b'GOR_DECISION_TIMING')
def binary_hint(app):
    """AVAILABILITY HINT only: env-var literals present in the exact candidate binary. Not proof that PlaybackRunLog is wired or that the schema matches
    (a verified runtime row identity and schema, checked in extract(), is the only evidence). A missing literal is a cheap early INCOMPLETE, never a PASS."""
    pa = Path(app); data = pa.read_bytes() if pa.is_file() else b''
    ident = {'binary_sha256': sha(pa) if pa.is_file() else None}
    bid = pa.parent.parent / 'Resources' / 'build-id.txt'
    if bid.is_file(): ident['build_id_txt'] = bid.read_text(errors='replace').strip()[:400]
    return {**ident, 'string_hint_only': {w.decode(): (w in data) for w in WIRING}, 'PlaybackRunLog_symbol_seen': b'PlaybackRunLog' in data}

def run(a):
    res = {'fixture_sha256': None, 'backend': None, 'elapsed_s': None, 'host_elapsed_s': None, 'media_pts_field': None, 'presented': None, 'dropped': None, 'lateness_unit': None, 'lateness_samples': None}
    work = Path(a.workdir or (Path(a.out).parent / ('p30-' + uuid.uuid4().hex[:8]))); work.mkdir(parents=True, exist_ok=True)
    rec = {'workdir': str(work), 'schema_from_consumer_check_py': True, 'sample_verified': False, 'provenance': 'live app run telemetry (not synthetic, not the run63 sample)'}
    try:
        pins = verify_pins(); rec['pins'] = pins
        rec['candidate_identity'] = binary_hint(a.app)
        if not all(rec['candidate_identity']['string_hint_only'].values()):
            raise RuntimeError('candidate binary lacks the PlaybackRunLog env-variable strings (hint only): not launching, INCOMPLETE')
        ff, fp = find_tool('ffmpeg', a.ffmpeg), find_tool('ffprobe', a.ffprobe)
        rec['tools'] = {'ffmpeg': {'path': ff, 'sha256': sha(ff)}, 'ffprobe': {'path': fp, 'sha256': sha(fp)}}
        fx = work / 'p30-60s.mkv'
        subprocess.run([sys.executable, str(HERE / 'p30_fixture_60s.py'), '--ffmpeg', ff, '--ffprobe', fp, '--ffmpeg-sha256', rec['tools']['ffmpeg']['sha256'],
                        '--ffprobe-sha256', rec['tools']['ffprobe']['sha256'], '--out', str(fx)], check=True, timeout=180)
        res['fixture_sha256'] = sha(fx)
        log = work / 'native.jsonl'; rid = 'p30-' + uuid.uuid4().hex
        env = dict(os.environ, GOR_DECISION_TIMING='1', GOR_ENGINE='gorav', GOR_REQUIRE_ENGINE='gorav', GOR_FFPROBE_PATH=fp, GOR_FFPROBE_SHA256=rec['tools']['ffprobe']['sha256'],
                   GOR_PLAYBACK_LOG_BACKEND='native', GOR_PLAYBACK_LOG_PATH=str(log), GOR_PLAYBACK_RUN_ID=rid, GOR_PLAYBACK_FIXTURE_PATH=str(fx), GOR_PLAYBACK_FIXTURE_SHA256=res['fixture_sha256'])
        rec['launch'] = {'argv': [a.app, str(fx)], 'run_id': rid}
        t0 = time.monotonic(); rows = []; p = None
        with (work / 'native-process.log').open('wb') as stream:
            p = subprocess.Popen([a.app, str(fx)], env=env, stdout=stream, stderr=subprocess.STDOUT)
            try:
                deadline = t0 + a.seconds + 45
                while time.monotonic() < deadline:
                    if log.is_file():
                        data = log.read_bytes()
                        if len(data) > (4 << 20): raise RuntimeError('telemetry cap exceeded')
                        try: rows = [json.loads(l) for l in data.splitlines() if l.strip()]
                        except ValueError: rows = []
                        if rows and rows[-1].get('kind') == 'summary': break  # clean EOS verified in extract()
                    if p.poll() is not None: break
                    time.sleep(0.5)
                rec['process_exit_before_cleanup'] = p.poll()
            finally:
                if p.poll() is None:
                    p.terminate()
                    try: p.wait(timeout=5)
                    except subprocess.TimeoutExpired: p.kill(); p.wait(timeout=5)
        rec['wall_s_not_a_metric'] = round(time.monotonic() - t0, 1)
        if log.is_file(): rec['jsonl_sha256'] = sha(log); rec['jsonl_rows'] = len(rows)
        if rec.get('process_exit_before_cleanup') == 78: rec['route'] = 'NATIVE_ROUTE_MISMATCH'
        else: res['backend'] = 'gorav' if rows else None   # GOR_REQUIRE_ENGINE=gorav makes the app exit 78 on a different route
        m, why = extract(rows, json.loads(Path(a.mapping or (HERE / 'p30_metrics_map.json')).read_text()), rid, res['fixture_sha256'])
        res.update(m)
        if why: rec['why_incomplete'] = why
    except Exception as e:
        rec['error'] = repr(e)
    Path(a.out).write_text(json.dumps({**res, 'receipt': rec}, indent=2, sort_keys=True) + '\n')
    print('p30 wrote %s fixture=%s presented=%s dropped=%s media_elapsed=%s host_elapsed=%s' % (a.out, (res['fixture_sha256'] or 'null')[:12], res['presented'], res['dropped'], res['elapsed_s'], res['host_elapsed_s']))
    return 0

if __name__ == '__main__':
    ap = argparse.ArgumentParser(); ap.add_argument('--app', required=True); ap.add_argument('--out', required=True); ap.add_argument('--seconds', type=int, default=60)
    ap.add_argument('--ffmpeg'); ap.add_argument('--ffprobe'); ap.add_argument('--workdir'); ap.add_argument('--mapping')
    sys.exit(run(ap.parse_args()))
