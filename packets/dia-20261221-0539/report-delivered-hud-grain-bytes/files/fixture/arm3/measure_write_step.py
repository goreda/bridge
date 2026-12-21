#!/usr/bin/env python3
"""Measure the written step against the criterion photon.lua states.

    |delta| <= max((exp(rho*dt) - 1)*|A|, floor*dt) + q

The ramp is geometric, so its per-frame step is exp(rho*dt) - 1 (2.105% of A at
24 fps), not rho*dt. Writing the criterion with rho*dt flags the shipped ramp
itself: at 24 fps 43 of 52 HDR writes land in the 1% between the two forms.

q is the quantum the writer actually uses:
  SDR - clamp(0.02*|A|, floor, ceiling) read out of photon.lua's writer.
  HDR - no fixed quantum: target-peak is written as "%.2f" NIT, so the
        resolution is 0.01 NIT, and the band while a ramp is active is 0.001.

The settle rule and the ramp are extracted verbatim from photon.lua between the
PHOTON-SETTLE-BEGIN and PHOTON-SETTLE-END markers, so what is measured is the
code that ships. The frame clock, the deadline arm and the write gate are
modelled here, one writer call per frame.

Cases are the ones the acceptance list names: a bright and a dark transition on
each axis. The 24 fps rows sit ON the criterion by construction - exp(rho*dt)-1 is
2.105 pp of A - so a red there means rho, q, the band or the frame rate moved.

The step criterion bounds how far ONE frame moves; it says nothing about how long
the walk takes, and the owner's report (2026-12-10 03:56) is about the second:
the light change is noticeable, the transition is not smooth. So every case also
prints its walk: frames written and seconds from the first written frame to the
last, which is what an eye sees. The walk length is a design consequence of rho
(ln(hi/lo)/rho, floored at 0.4 s and capped at 2.5 s on SDR, SETTLE_DEADLINE_MAX
on HDR), so the duration column reads back the shipped rho rather than a new rule.
It is REPORTED by default: no duration bound ships until the owner names one, and
--max-seconds turns his number into a gate when he does.

Usage: python3 measure_write_step.py <path-to-photon.lua> [fps] [--max-seconds S] [--cuts]
Exit code 0 when every case is inside the criterion (and inside --max-seconds when
given), 1 otherwise.
"""
import math
import re
import sys
from pathlib import Path
import lupa_runtime as LuaRuntime

CASES = (
    ("HDR 100->300", 100.0, 300.0, "hdr"),
    ("HDR 17.5->35", 17.5, 35.0, "hdr"),
    ("SDR 1.6->1.0", 1.6, 1.0, "sdr"),
    ("SDR 0.25->0.15", 0.25, 0.15, "sdr"),
)

# Cut-scale ratios, asked for by --cuts. The settle rule has one deadline for a cut and for in-shot drift,
# and that deadline is CAPPED (SDR 2.5 s at photon.lua:1193, HDR SETTLE_DEADLINE_MAX 3.5 s at :5715). A cap
# binds exactly when the ratio is large: ln(ratio)/rho wants more time than the cap allows, so the walk covers
# the same ratio in fewer frames and every frame steps further than exp(rho*dt)-1. These cases measure that
# bound instead of assuming it; they are reported, and they do not decide the exit code (the four cases above
# and --max-seconds do).
CUT_CASES = (
    ("SDR cut 0.15->1.6", 0.15, 1.6, "sdr"),
    ("SDR cut 1.6->0.15", 1.6, 0.15, "sdr"),
    ("HDR cut 17.5->300", 17.5, 300.0, "hdr"),
    ("HDR cut 300->17.5", 300.0, 17.5, "hdr"),
)

CONSTANTS = ("SETTLE_TAU", "SETTLE_RHO", "SETTLE_FLOOR_NIT", "SETTLE_FLOOR_GAMMA",
             "SETTLE_DEADBAND_IDLE", "SETTLE_DEADBAND_RAMP", "SETTLE_RHO_SDR",
             "SETTLE_RHO_HDR", "SETTLE_DEADLINE_MAX")


def extract(path):
    src = Path(path).read_text()
    b = src.index("-- PHOTON-SETTLE-BEGIN")
    e = src.index("-- PHOTON-SETTLE-END")
    body = src[src.index("settle_step = function", b):e]
    return body.rstrip().rstrip(",")


def load(path):
    src = Path(path).read_text()
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute("SDR_STATE = { sm = {} }")
    c = {}
    for name in CONSTANTS:
        m = re.search(r"%s\s*=\s*([0-9.]+)" % name, src)
        if not m:
            raise SystemExit("constant %s not found in %s" % (name, path))
        c[name] = float(m.group(1))
    lua.execute("SDR_STATE.sm.SETTLE_TAU = %r; SDR_STATE.sm.SETTLE_RHO = %r;"
                " SDR_STATE.sm.SETTLE_DEADBAND_RAMP = %r; SDR_STATE.sm.SETTLE_DEADBAND_IDLE = %r"
                % (c["SETTLE_TAU"], c["SETTLE_RHO"], c["SETTLE_DEADBAND_RAMP"],
                   c["SETTLE_DEADBAND_IDLE"]))
    lua.execute("SETTLE = { " + extract(path) + " }")
    sm = lua.eval("SETTLE")
    qm = re.search(r"clamp\(SDR_STATE\.sm\.SETTLE_DEADBAND_RAMP \* math_abs\([^)]*\),\s*"
                   r"([0-9.]+),\s*([0-9.]+)\)", src)
    if not qm:
        # Fail before printing a header: a fallback label here would describe a
        # writer that does not ship, which is the ghost this rule replaced.
        raise SystemExit("SDR write quantum not found in %s: expected "
                         "clamp(SDR_STATE.sm.SETTLE_DEADBAND_RAMP * math_abs(...), lo, hi) "
                         "in write_gamma" % path)
    return sm, c, qm


def quantum(kind, A, c, qm):
    if kind == "hdr":
        return 0.01                      # "%.2f" NIT, the target-peak write
    return min(float(qm.group(2)), max(float(qm.group(1)),
                                       c["SETTLE_DEADBAND_RAMP"] * abs(A)))


def run(sm, c, qm, A0, T, fps, kind):
    dt = 1.0 / fps
    floor = c["SETTLE_FLOOR_NIT"] if kind == "hdr" else c["SETTLE_FLOOR_GAMMA"]
    # The SDR axis carries its own cap (SETTLE_RHO_SDR); HDR keeps the shared one.
    rho = c["SETTLE_RHO_SDR"] if kind == "sdr" else c["SETTLE_RHO_HDR"]
    cap = 2.5 if kind == "sdr" else c["SETTLE_DEADLINE_MAX"]
    step, settling = sm.settle_step, sm.settling
    ramp_fn = sm.settle_ramp
    A = last = A0
    moving = settled_target = target_seen = None
    ramp_end = None
    writes = []
    first_write = last_write = None
    for f in range(1, 4000):
        now = (f - 1) * dt
        if ramp_end is not None and ramp_end > now and ramp_fn is not None:
            A = ramp_fn(A, T, dt, ramp_end - now)
        else:
            A = step(A, T, dt, floor, rho)
        gap = abs(T - A)
        m = settling(A, T, floor, moving, settled_target, c["SETTLE_DEADBAND_IDLE"])
        if m:
            moving = True
        else:
            if moving:
                settled_target = T
            moving = False
        if ramp_fn is not None:
            if ramp_end is None and target_seen != T:
                hi, lo = max(abs(A), abs(T)), min(abs(A), abs(T))
                if lo > 1e-6 and hi > lo:
                    dur = min(cap, max(0.4, math.log(hi / lo) / rho))
                    ramp_end = now + math.ceil(dur * fps) / fps
            ramp_active = ramp_end is not None
            ramp_landed = ramp_active and (gap <= 1e-9 or now > ramp_end + 0.5)
        else:
            ramp_active = ramp_landed = False
        if kind == "hdr":
            band = 0.001 if ramp_active else (max(1.0, c["SETTLE_DEADBAND_RAMP"] * abs(A))
                                              if moving else c["SETTLE_DEADBAND_IDLE"])
            if abs(A - last) >= band:
                writes.append(A)
                last = A
                first_write = f if first_write is None else first_write
                last_write = f
        else:
            q = quantum(kind, A, c, qm)
            dec = round(A / q) * q
            if abs(dec - last) > 1e-12:
                writes.append(dec)
                last = dec
                first_write = f if first_write is None else first_write
                last_write = f
        if ramp_landed:
            ramp_end = None
        if f > 3 and gap <= quantum(kind, A, c, qm) / 2:
            break
    span = (last_write - first_write + 1) if first_write is not None else 0
    return writes, dt, floor, span * dt


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    max_seconds = None
    want_cuts = "--cuts" in sys.argv[1:]
    for a in sys.argv[1:]:
        if a.startswith("--max-seconds="):
            max_seconds = float(a.split("=", 1)[1])
    path = args[0]
    fps = float(args[1]) if len(args) > 1 else 24.0
    sm, c, qm = load(path)
    print("%s  rho=%g band=%g ramp=%s  q(SDR)=clamp(0.02*|A|, %s, %s)  fps=%g"
          % (Path(path).name, c["SETTLE_RHO"], c["SETTLE_DEADBAND_RAMP"],
             "yes" if sm.settle_ramp else "no", qm.group(1), qm.group(2), fps))
    bad = 0
    for name, A0, T, kind in CASES:
        writes, dt, floor, walk = run(sm, c, qm, A0, T, fps, kind)
        if len(writes) < 3:
            print("  %-14s too few writes (%d)" % (name, len(writes)))
            bad += 1
            continue
        worst = None
        over = 0
        for i in range(1, len(writes)):
            v = writes[i]
            q = quantum(kind, v, c, qm)
            rel = abs(v - writes[i - 1]) / abs(v)
            rho_case = c["SETTLE_RHO_SDR"] if kind == "sdr" else c["SETTLE_RHO_HDR"]
            allowed = (max((math.exp(rho_case * dt) - 1) * abs(v), floor * dt) + q) / abs(v)
            if rel > allowed:
                over += 1
            if worst is None or rel > worst[0]:
                worst = (rel, allowed, v)
        ok = over == 0
        slow = max_seconds is not None and walk > max_seconds
        if slow:
            ok = False
        bad += 0 if ok else 1
        print("  %-14s writes=%3d  walk %5.2f s  max step %5.2f%%  criterion %5.2f%%  margin %4.2fx  over=%d  %s"
              % (name, len(writes), walk, worst[0] * 100, worst[1] * 100,
                 worst[1] / worst[0], over,
                 "FAIL (walk over %g s)" % max_seconds if slow else ("PASS" if ok else "FAIL")))
    if want_cuts:
        print("  cut-scale ratios (deadline cap: photon.lua:1193 SDR 2.5 s, :5715 HDR 3.5 s):")
        cut_out = 0
        for name, A0, T, kind in CUT_CASES:
            writes, dt, floor, walk = run(sm, c, qm, A0, T, fps, kind)
            if len(writes) < 3:
                print("    %-18s too few writes (%d)" % (name, len(writes)))
                cut_out += 1
                continue
            worst = None
            over = 0
            for i in range(1, len(writes)):
                v = writes[i]
                q = quantum(kind, v, c, qm)
                rel = abs(v - writes[i - 1]) / abs(v)
                rho_case = c["SETTLE_RHO_SDR"] if kind == "sdr" else c["SETTLE_RHO_HDR"]
                allowed = (max((math.exp(rho_case * dt) - 1) * abs(v), floor * dt) + q) / abs(v)
                if rel > allowed:
                    over += 1
                if worst is None or rel > worst[0]:
                    worst = (rel, allowed, v)
            if over:
                cut_out += 1
            print("    %-18s writes=%3d  walk %5.2f s  max step %5.2f%%  criterion %5.2f%%  over=%d/%d  %s"
                  % (name, len(writes), walk, worst[0] * 100, worst[1] * 100, over, max(0, len(writes) - 1),
                     "OUTSIDE the criterion" if over else "inside"))
        print("    cut cases outside: %d/%d%s" % (cut_out, len(CUT_CASES),
              " - the cap, not the ratio, sets the step here" if cut_out else ""))
    print("  => %s" % ("GREEN" if bad == 0
                      else "RED: %d case(s) outside the criterion%s" % (bad, " or over the walk bound" if max_seconds is not None else "")))
    return 0 if bad == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
