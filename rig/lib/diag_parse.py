"""Parse gor diagnostic packages into typed behaviour records.

Boundary sentence (kept in every report and README):
  the simulator speaks from recorded observations; it is not Apple's behaviour.

A package is a gor-logs-*.zip, an extracted directory of it, or a single log.
Every record is one line of JSON:

  {"v":1,"surface":"export.encode.libavcodec",
   "input":{"raster":"1920x1040","codec":"x265"},
   "observed":{"value":264.5,"unit":"ms/frame"},
   "session":"s-1a2b3c4d","build":"dc96dfb805f2",
   "ts":"2026-12-19T17:24:11+03:00","source":"gor_diag.log:238",
   "package":"<package>.bin","key":"..."}

Nothing here invents a value: a surface with no matching line has no record and
the simulator reports it as "no coverage". Before a record is built, home paths
and account names are masked, a media file name becomes <media>.<ext>, and the
session id becomes its s- token.
"""

from __future__ import annotations

import hashlib
import json
import os
import re
import zipfile

SCHEMA_VERSION = 1

# ---------------------------------------------------------------- masking

_HOME = re.compile(r"/Users/([^/\s\"'\\]+)")

# Account names met inside home paths, masked anywhere they appear afterwards.
# No name is written into this file: the package supplies them.
_SEEN_USERS = set()


def register_users(text):
    """Remember every account name a home path reveals, before masking lines."""
    if isinstance(text, str):
        _SEEN_USERS.update(n for n in _HOME.findall(text) if n != "<user>")


# A media file name is the owner's viewing history: keep only the extension.
_MEDIA = re.compile(r"[\w][\w.()+\-]{6,}\.(?:mp4|mkv|mov|m4v|avi|webm|ts|mpg|mpeg)\b", re.IGNORECASE)
_SESSION_ID = re.compile(r"\b\d{8}-\d{6}-[0-9a-f]{4,}\b")


def _media_placeholder(match):
    name = match.group(0)
    return "<media>" + name[name.rfind("."):].lower()


def session_token(session):
    """A stable, non-identifying session token: same session, same token."""
    if not session:
        return session
    if re.fullmatch(r"s-[0-9a-f]{8}", session):
        return session
    return "s-" + hashlib.sha256(str(session).encode()).hexdigest()[:8]


def mask(value):
    """Mask home paths, account names, media file names and session ids."""
    if not isinstance(value, str):
        return value
    register_users(value)
    value = _HOME.sub("/Users/<user>", value)
    for name in sorted(_SEEN_USERS, key=len, reverse=True):
        value = re.sub(r"\b" + re.escape(name) + r"\b", "<user>", value, flags=re.IGNORECASE)
    value = _MEDIA.sub(_media_placeholder, value)
    return value


# ---------------------------------------------------------------- helpers

def _num(text):
    try:
        return float(text)
    except (TypeError, ValueError):
        return None


def _num_loose(text):
    """Number from values carrying a unit suffix: '471.86s' -> 471.86."""
    if text is None:
        return None
    m = re.match(r"-?[\d.]+", str(text))
    return _num(m.group(0)) if m else None


def _kv(text):
    """Every key=value pair; value stops at space, comma, brace or pipe."""
    return {k: v for k, v in re.findall(r"([A-Za-z_][\w.\-]*)=([^\s,;|}]+)", text)}


def _block(text, name):
    m = re.search(re.escape(name) + r"\{([^}]*)\}", text)
    return m.group(1) if m else ""


def _rect(text):
    """'x,y,WxH' -> (W, H) floats."""
    m = re.search(r"(-?[\d.]+)x(-?[\d.]+)\s*$", text or "")
    if not m:
        return None, None
    return _num(m.group(1)), _num(m.group(2))


# Structured-line markers: a line carrying one of these that yields no record
# is counted as "unrecognized" (the parser is probably stale for this package).
STRUCTURED_MARKERS = (
    "GOR_DIAG_RECORD",
    "export-lifecycle",
    "crop-fit-v1",
    "thermal-diag",
    "[wire]",
    "photon-cost",
    "readback{",
    "ffmpeg_spawns{",
    "Using hardware decoding",
    "VO: [gpu-next]",
    "3D-VERIFIED",
    "STAGE ",
)

# Files that are reports, not observation streams: no unknown counting there.
REPORT_FILES = {"VERDICTS.txt", "STATUS.json", "TRUNCATION.txt",
                "input-session.json", "av-session.json", "player-session-status.json"}
# reports that quote log lines: read them for session/build only, never for records
NO_RECORD_FILES = {"VERDICTS.txt"}

LIFECYCLE_STAGES = ("open", "plan", "encoder", "receipt", "render-speed",
                    "render-tail", "terminal", "budget", "colour", "capability")

# Lifecycle stages deliberately not turned into their own record.
QUIET_STAGES = ("progress", "requested", "dispatched", "render-plan",
                "render-source", "plan-read", "started", "landing")


class Collector:
    def __init__(self):
        self.records = []
        self.unmapped = 0

    def add(self, surface, value, unit, ctx, line_no, inputs=None, note=None, derived=False):
        rec = {
            "v": SCHEMA_VERSION,
            "surface": surface,
            "input": {k: mask(v) for k, v in (inputs or {}).items() if v not in (None, "")},
            "observed": {"value": value, "unit": unit},
            "session": session_token(ctx.get("session")),
            "build": ctx.get("build"),
            "ts": ctx.get("ts"),
            "source": f"{ctx['file']}:{line_no}",
            "package": ctx.get("package"),
        }
        if derived:
            rec["derived"] = True
        if note:
            rec["note"] = mask(note)[:240]
        self.records.append(rec)


# ---------------------------------------------------------------- export line

def _lifecycle_json(line):
    """Return (body, player) for an export-lifecycle line, else (None, None)."""
    if "export-lifecycle" not in line:
        return None, None
    m = re.search(r"(\{.*\})", line)
    if not m:
        return None, None
    try:
        body = json.loads(m.group(1))
    except json.JSONDecodeError:
        return None, None
    if body.get("kind") != "export-lifecycle":
        return None, None
    p = re.search(r"player=(\S+)", line)
    return body, (p.group(1) if p else None)


def rule_export_lifecycle(line, ctx, col, line_no):
    body, player = _lifecycle_json(line)
    if body is None:
        return False
    if player and not ctx.get("session"):
        ctx["session"] = player
    stage = body.get("stage") or "unknown"
    detail = body.get("detail") or ""
    kv = _kv(detail)
    inputs = {"raster": kv.get("raster"), "codec": kv.get("codec"),
              "quality": kv.get("quality"), "mux": kv.get("mux")}

    if stage in LIFECYCLE_STAGES:
        col.add(f"export.lifecycle.{stage}", stage, "stage", ctx, line_no, inputs)
    elif stage in QUIET_STAGES:
        col.unmapped += 1
        return True
    elif stage == "render":
        if "render cost" not in detail:
            col.unmapped += 1
        return True
    elif stage == "encoder-cost":
        return True
    else:
        return False

    if stage == "plan":
        # the plan's own header: codec=.. quality=.. mux=.. raster=.. (later
        # 'raster=' mentions belong to the capture block and must not win)
        out = re.search(r"output=(.*?)\s+rate=", detail)
        if out:
            inputs["file"] = out.group(1).replace("\\/", "/").rstrip("/").split("/")[-1].strip()
        head = re.search(r"codec=(\S+)\s+quality=(\S+)\s+mux=(\S+)\s+raster=(\S+)", detail)
        if head:
            codec, quality, mux, raster = head.groups()
            inputs.update({"codec": codec, "quality": quality, "mux": mux, "raster": raster})
            for value, surface in ((codec, "export.plan.codec"), (raster, "export.plan.raster"),
                                   (quality, "export.plan.quality"), (mux, "export.plan.mux")):
                col.add(surface, value, "enum", ctx, line_no, inputs)
    elif stage == "encoder":
        if kv.get("codec"):
            col.add("export.encoder.opened", kv["codec"], "enum", ctx, line_no, inputs)
            if "videotoolbox" in kv["codec"].lower():
                col.add("vt.encode.opened", kv["codec"], "enum", ctx, line_no, inputs)
        pf = re.search(r'pixelFormat:\s*"([^"]+)"', detail)
        if pf:
            col.add("export.encoder.pix_fmt", pf.group(1), "enum", ctx, line_no, inputs)
    elif stage == "budget":
        for key, surface in (("estimate", "export.budget.estimate"),
                             ("free", "export.budget.free"),
                             ("reserve", "export.budget.reserve")):
            v = _num(kv.get(key))
            if v is not None:
                col.add(surface, v, "B", ctx, line_no, inputs)
        if kv.get("decision"):
            col.add("export.budget.decision", kv["decision"], "enum", ctx, line_no, inputs)
    elif stage == "colour":
        vm = re.search(r"verdict=kind\(([^)]*)\)", detail)
        if vm:
            col.add("export.colour.kind", vm.group(1).split(".")[-1], "enum", ctx, line_no, inputs)
    elif stage == "receipt":
        m = re.search(r"ffmpeg\s+([\d.]+)\s*\|", detail)
        if m:
            col.add("ffmpeg.build.version", m.group(1), "enum", ctx, line_no)
        m = re.search(r"encoders\s+([\w+]+)", detail)
        if m:
            col.add("ffmpeg.build.encoders", ",".join(m.group(1).split("+")), "enum", ctx, line_no)
        if "[noasm]" in detail:
            col.add("ffmpeg.build.x265.asm", "off", "enum", ctx, line_no)
        elif "x265" in detail:
            col.add("ffmpeg.build.x265.asm", "on", "enum", ctx, line_no)
    elif stage == "render-speed":
        frames = _num_loose(kv.get("frames", "").split("/")[0])
        for key, surface, unit in (("fps", "export.speed.fps", "fps"),
                                   ("frameWall", "export.speed.frame_wall_s", "s"),
                                   ("total", "export.speed.total_s", "s"),
                                   ("video", "export.speed.video_s", "s"),
                                   ("wallPerVideoMinute", "export.speed.wall_per_video_min", "s"),
                                   ("ratioToRealTime", "export.speed.ratio", "x"),
                                   ("openToFirstFrame", "export.speed.open_to_first_frame_s", "s")):
            v = _num_loose(kv.get(key))
            if v is not None:
                col.add(surface, v, unit, ctx, line_no, inputs)
        if frames:
            col.add("export.frames.total", frames, "frames", ctx, line_no, inputs)
            fw = _num_loose(kv.get("frameWall"))
            if fw:
                col.add("export.frame.wall_ms", round(fw * 1000.0 / frames, 1), "ms/frame",
                        ctx, line_no, inputs, "derived: frameWall*1000/frames", derived=True)
    elif stage == "render-tail":
        m = re.search(r"terminal:\s*([\d.]+)", detail)
        if m:
            col.add("export.flush.s", _num(m.group(1)), "s", ctx, line_no, inputs)
    elif stage == "terminal":
        if "Export done" in detail:
            m = re.search(r"\((\d+)\s*B written\)", detail)
            if m:
                col.add("export.output.bytes", _num(m.group(1)), "B", ctx, line_no, inputs)
            col.add("export.outcome", "done", "enum", ctx, line_no, inputs)
        elif "Export failed" in detail:
            msg = re.search(r'backend\("([^"]+)"\)', detail)
            text = msg.group(1) if msg else detail
            code = re.search(r"\((-?\d+)\)", text)
            col.add("export.outcome", "failed", "enum", ctx, line_no, inputs)
            col.add("export.encode.error",
                    _num(code.group(1)) if code else "message", "error", ctx, line_no, inputs, text)
    return True


def rule_render_cost(line, ctx, col, line_no):
    """'render cost frames=N last25 ms/frame: frame-step=.. render=.. readback=.. decode=.. encode=..'"""
    if "render cost" not in line:
        return False
    kv = _kv(line)
    inputs = {"raster": kv.get("raster"), "codec": kv.get("codec"),
              "frames": kv.get("frames")}
    mapping = (("frame-step", "export.frame.step"),
               ("render", "export.render.total"),
               ("readback", "export.render.readback"),
               ("decode", "export.decode.total"),
               ("encode", "export.encode.libavcodec"))
    made = False
    for key, surface in mapping:
        v = _num_loose(kv.get(key))
        if v is not None:
            col.add(surface, v, "ms/frame", ctx, line_no, inputs)
            made = True
    if made:
        col.add("export.frames.counted", _num_loose(kv.get("frames")), "frames", ctx, line_no, inputs)
        step = _num_loose(kv.get("frame-step"))
        enc = _num_loose(kv.get("encode"))
        if step is not None and enc is not None:
            col.add("export.frame.sum_ms", round(step + enc, 1), "ms/frame", ctx, line_no,
                    inputs, "derived: frame-step+encode", derived=True)
    return made


def rule_encoder_cost(line, ctx, col, line_no):
    """encoder-cost rows: '[running] frames=93 ms/frame: sws=9.1 mux=0.0'"""
    flat = line.replace("\\/", "/")
    if "ms/frame: sws=" not in flat:
        return False
    kv = _kv(line)
    made = False
    for key, surface in (("sws", "export.convert.sws"), ("mux", "export.mux")):
        v = _num_loose(kv.get(key))
        if v is not None:
            col.add(surface, v, "ms/frame", ctx, line_no, {"frames": kv.get("frames")})
            made = True
    return made


def rule_export_failure(line, ctx, col, line_no):
    """A bare failure line outside the lifecycle JSON."""
    m = re.search(r'Export failed:\s*backend\("([^"]+)"\)', line)
    if not m:
        return False
    msg = m.group(1)
    code = re.search(r"\((-?\d+)\)", msg)
    col.add("export.outcome", "failed", "enum", ctx, line_no)
    col.add("export.encode.error", _num(code.group(1)) if code else "message", "error",
            ctx, line_no, None, msg)
    return True


# ---------------------------------------------------------------- photon

def rule_photon_cost(line, ctx, col, line_no):
    m = re.search(r"GOR_DIAG_RECORD\s+(\d\d:\d\d:\d\d)\s+photon-cost:\s*(.*)$", line)
    if not m:
        return False
    body = m.group(2)
    kv = _kv(body.split("|")[0])
    inputs = {"raster": kv.get("res"), "hwdec": kv.get("hwdec")}
    for key, surface, unit in (("win", "photon.cost.window", "s"),
                               ("frame_drop_count", "photon.frame_drop", "frames/window"),
                               ("estimated_vf_fps", "photon.vfps", "fps")):
        v = _num_loose(kv.get(key))
        if v is not None:
            col.add(surface, v, unit, ctx, line_no, inputs)
    if kv.get("hwdec") and kv["hwdec"] != "nil":
        col.add("vt.decode.current", kv["hwdec"], "enum", ctx, line_no, inputs)
    if kv.get("sdr") == "true" or kv.get("hdr") == "true":
        col.add("photon.path.kind", "sdr" if kv.get("sdr") == "true" else "hdr",
                "enum", ctx, line_no, inputs)

    # readback{... ; BK n=1 shot=34ms ... ; GS ... ; RG ...}
    rb = _block(body, "readback")
    for part in rb.split(";"):
        part = part.strip()
        tag = part.split(" ")[0] if part else ""
        if tag not in ("BK", "GS", "RG"):
            continue
        bkv = _kv(part)
        for key, unit in (("shot", "ms"), ("max", "ms"), ("MB", "MB"), ("fail", "count")):
            v = _num_loose(bkv.get(key))
            if v is not None:
                col.add(f"photon.readback.{tag}.{key}", v, unit, ctx, line_no, inputs)

    spawn = _block(body, "ffmpeg_spawns")
    if spawn:
        skv = _kv(spawn)
        v = _num_loose(skv.get("wall_ms"))
        if v is not None:
            col.add("photon.ffmpeg.wall", v, "ms", ctx, line_no, inputs, spawn)
        n = _num_loose(skv.get("wall_n"))
        if n is not None:
            col.add("photon.ffmpeg.spawns", n, "count", ctx, line_no, inputs)
    vo = re.search(r"vo-passes[^|]*sum=([\d.]+)ms", body)
    if vo:
        col.add("photon.vo.sum", _num(vo.group(1)), "ms", ctx, line_no, inputs)
    return True


def rule_photon_ident(line, ctx, col, line_no):
    m = re.search(r"GOR_DIAG_RECORD\s+photon-ident\s+(\S+)\s+(v[\w.]+)", line)
    if not m:
        return False
    col.add("photon.module.version", m.group(2), "enum", ctx, line_no, {"module": m.group(1)})
    return True


def rule_media_shot(line, ctx, col, line_no):
    if "GOR_DIAG_RECORD" not in line or "media-shot" not in line:
        return False
    kv = _kv(line)
    if not kv.get("caller"):
        return False
    col.add("photon.readback.request", kv.get("phase", "request"), "enum", ctx, line_no,
            {"caller": kv.get("caller")})
    return True


def rule_3d_verified(line, ctx, col, line_no):
    if "3D-VERIFIED" not in line:
        return False
    kv = _kv(line)
    if not kv.get("verdict"):
        return False
    col.add("vr3d.verify.verdict", kv["verdict"], "enum", ctx, line_no,
            {"layout": kv.get("layout"), "pack": kv.get("pack")})
    return True


def rule_3d_shader(line, ctx, col, line_no):
    if "3D-SHADER" not in line:
        return False
    kv = _kv(line)
    if not kv.get("verdict"):
        return False
    col.add("vr3d.shader.verdict", kv["verdict"], "enum", ctx, line_no,
            {"reason": kv.get("reason"), "expected": kv.get("expected"),
             "installed": kv.get("installed")})
    return True


def rule_3d_file_reset(line, ctx, col, line_no):
    if "3D-FILE-RESET" not in line:
        return False
    kv = _kv(line)
    col.add("vr3d.file.reset", "reset", "enum", ctx, line_no, {"file": kv.get("path")})
    return True


# ---------------------------------------------------------------- decode

def rule_thermal(line, ctx, col, line_no):
    if "[thermal-diag]" not in line:
        return False
    kv = _kv(line)
    inputs = {"raster": kv.get("video"), "hwdec": kv.get("hwdec-current")}
    if kv.get("hwdec-current"):
        col.add("vt.decode.current", kv["hwdec-current"], "enum", ctx, line_no, inputs)
    for key, surface, unit in (("drop", "vt.decode.drops", "frames"),
                               ("delayed", "vt.decode.delayed", "frames"),
                               ("avsync", "vt.decode.avsync", "s")):
        v = _num_loose(kv.get(key))
        if v is not None:
            col.add(surface, v, unit, ctx, line_no, inputs)
    return True


def rule_hwdec(line, ctx, col, line_no):
    made = False
    m = re.search(r"Using hardware decoding \((\w+)\)", line)
    if m:
        col.add("vt.decode.decoder", m.group(1), "enum", ctx, line_no)
        made = True
    m = re.search(r"VO:\s*\[gpu-next\]\s*(\S+)\s+(\S+)", line)
    if m:
        col.add("vt.decode.vo_pixel_format", m.group(2), "enum", ctx, line_no, {"raster": m.group(1)})
        made = True
    return made


# ---------------------------------------------------------------- ui / crop

def rule_wire(line, ctx, col, line_no):
    if "[wire]" not in line:
        return False
    if "[wire] rects" in line:
        kv = _kv(line)
        made = False
        disp = re.search(r"display=(-?[\d.]+),(-?[\d.]+),([\d.]+)x([\d.]+)", line)
        if disp:
            col.add("ui.layout.display_w", _num(disp.group(3)), "px", ctx, line_no)
            col.add("ui.layout.display_h", _num(disp.group(4)), "px", ctx, line_no)
            made = True
        ov = re.search(r"overlay=\[([^|\]]+)", line)
        if ov:
            w, h = _rect(ov.group(1).strip())
            if h is not None:
                col.add("ui.layout.overlay_h", h, "px", ctx, line_no)
                made = True
        fit = re.search(r"fitted=(-?[\d.]+),(-?[\d.]+),([\d.]+)x([\d.]+)", line)
        if fit:
            col.add("ui.layout.fitted_h", _num(fit.group(4)), "px", ctx, line_no)
            made = True
        if kv.get("zoom"):
            col.add("ui.zoom.factor", kv["zoom"], "enum", ctx, line_no)
            made = True
        return made
    if "[wire] tracker" in line:
        kv = _kv(line)
        v = _num_loose(kv.get("consumers"))
        if v is None:
            return False
        col.add("ui.tracker.consumers", v, "count", ctx, line_no, {"camera": kv.get("camera")})
        return True
    if "[wire] eyes" in line:
        m = re.search(r"L=\S*x([\d.]+)", line)
        if not m:
            return False
        col.add("ui.eyes.h", _num(m.group(1)), "px", ctx, line_no, {"src": _kv(line).get("src")})
        return True
    if "[wire] views" in line:
        kv = _kv(line)
        v = _num_loose(kv.get("views"))
        if v is None:
            return False
        col.add("ui.views.count", v, "count", ctx, line_no, {"bands": kv.get("bands")})
        return True
    return False


def rule_crop_fit(line, ctx, col, line_no):
    if "crop-fit-v1" not in line:
        return False
    m = re.search(r"(\{.*\})", line)
    if not m:
        return False
    try:
        body = json.loads(m.group(1))
    except json.JSONDecodeError:
        return False
    if body.get("kind") != "crop-fit-v1":
        return False
    stage = body.get("stage")
    inputs = {"stage": stage, "scan": body.get("scan")}
    if stage == "fitTarget":
        for key, surface in (("target_h", "crop.fit.target_h"),
                             ("target_aspect", "crop.fit.target_aspect")):
            if isinstance(body.get(key), (int, float)):
                col.add(surface, float(body[key]), "px" if key.endswith("_h") else "ratio",
                        ctx, line_no, inputs)
    elif stage == "landing":
        for key, surface in (("observed_h", "crop.fit.observed_h"),
                             ("target_h", "crop.fit.target_h"),
                             ("observed_aspect", "crop.fit.observed_aspect")):
            if isinstance(body.get(key), (int, float)):
                col.add(surface, float(body[key]), "px" if key.endswith("_h") else "ratio",
                        ctx, line_no, inputs)
        if body.get("physical_fit"):
            col.add("crop.fit.physical_fit", body["physical_fit"], "enum", ctx, line_no, inputs)
    else:
        col.unmapped += 1
    return True


# ---------------------------------------------------------------- build

def rule_build_stage(line, ctx, col, line_no):
    m = re.search(r"STAGE\s+(\S+)\s+secs=(\d+)", line)
    if not m:
        return False
    kv = _kv(line)
    col.add(f"build.stage.{m.group(1)}", _num(m.group(2)), "s", ctx, line_no,
            {"files": kv.get("files")})
    return True


def rule_build_totals(line, ctx, col, line_no):
    made = False
    m = re.search(r"\((\d+)s total\)", line)
    if m:
        col.add("build.total.s", _num(m.group(1)), "s", ctx, line_no)
        made = True
    m = re.search(r"stages=(\d+)s", line)
    if m:
        col.add("build.stages.s", _num(m.group(1)), "s", ctx, line_no)
        made = True
    m = re.search(r"whole update:\s*(?:(\d+)m)?(\d+)s elapsed", line)
    if m:
        secs = int(m.group(1) or 0) * 60 + int(m.group(2))
        col.add("build.update.elapsed_s", float(secs), "s", ctx, line_no)
        made = True
    return made



def rule_gor_session(line, ctx, col, line_no):
    m = re.search(r"\[GOR-SESSION\] pid=(\d+) launch_epoch=\d+ launch_id=\S+ build=([0-9a-f]+)", line)
    if not m:
        return False
    build = m.group(2)[:12]
    ctx["build"] = build
    col.add("engine.launch.build", build, "enum", ctx, line_no, {"pid": m.group(1)})
    return True


def rule_engine_event(line, ctx, col, line_no):
    m = re.search(r"\[GOR-ENGINE\] event=open requested=(\S+) active=(\S+) origin=(\S+)", line)
    if m:
        col.add("engine.open.active", m.group(2), "enum", ctx, line_no,
                {"requested": m.group(1), "origin": m.group(3)})
        return True
    m = re.search(r"\[GOR-SESSION\].*clean-exit", line)
    if m:
        col.add("engine.exit.clean", "clean", "enum", ctx, line_no)
        return True
    return False


def rule_photon_grain(line, ctx, col, line_no):
    if "photon-GS INPUTS" in line:
        kv = _kv(line)
        for key, surface, unit in (("eff", "photon.grain.eff", "ratio"),
                                   ("gr_age", "photon.grain.gr_age", "s")):
            v = _num_loose(kv.get(key))
            if v is not None:
                col.add(surface, v, unit, ctx, line_no, {"h": kv.get("h"), "eff_h": kv.get("eff_h")})
        for key, surface in (("gr_en", "photon.grain.gr_en"), ("crop", "photon.grain.crop"),
                             ("shot_ok", "photon.grain.shot_ok"), ("adaptive_mode", "photon.grain.adaptive")):
            if kv.get(key):
                col.add(surface, kv[key], "enum", ctx, line_no)
        return True
    if "photon-grain-size.log" in line:
        kv = _kv(line)
        for key, surface, unit in (("floor", "photon.grain.floor", "ratio"),
                                   ("window", "photon.grain.window", "s"),
                                   ("deadband", "photon.grain.deadband", "ratio"),
                                   ("look_R", "photon.grain.look", "ratio"),
                                   ("factory_strength", "photon.grain.factory_strength", "count")):
            v = _num_loose(kv.get(key))
            if v is not None:
                col.add(surface, v, unit, ctx, line_no)
        if kv.get("look_src"):
            col.add("photon.grain.look_src", kv["look_src"], "enum", ctx, line_no)
        return True
    if "photon-grain-doc.log" in line or re.search(r"GOR_DIAG_RECORD photon-grain \d\d:\d\d:\d\d doc_gen=", line):
        kv = _kv(line)
        v = _num_loose(kv.get("doc_gen"))
        if v is None:
            return False
        col.add("photon.grain.doc_gen", v, "count", ctx, line_no)
        return True
    return False


def rule_surround(line, ctx, col, line_no):
    if "[SURROUND]" not in line:
        return False
    kv = _kv(line)
    made = False
    if kv.get("why"):
        col.add("ui.surround.why", kv["why"], "enum", ctx, line_no)
        made = True
    if kv.get("enabled"):
        col.add("ui.surround.enabled", kv["enabled"], "enum", ctx, line_no)
        made = True
    return made


RULES = (
    rule_export_lifecycle,
    rule_render_cost,
    rule_encoder_cost,
    rule_export_failure,
    rule_photon_cost,
    rule_photon_ident,
    rule_media_shot,
    rule_3d_verified,
    rule_3d_shader,
    rule_3d_file_reset,
    rule_thermal,
    rule_hwdec,
    rule_wire,
    rule_crop_fit,
    rule_build_stage,
    rule_build_totals,
    rule_gor_session,
    rule_engine_event,
    rule_photon_grain,
    rule_surround,
)

SESSION_LINE = re.compile(r"session\s+(\d{8}-\d{6}-[0-9a-f]+)\s+build=([0-9a-f]+)")
PLAYER_TOKEN = re.compile(r"player=(\d{8}-\d{6}-[0-9a-f]+)")
PROVENANCE = re.compile(r"source_commit=([0-9a-f]{7,40})")
ISO_TS = re.compile(r"\[ts=(\d{4}-\d{2}-\d{2}T\d\d:\d\d:\d\d)")
DATE_IN_NAME = re.compile(r"(\d{8})[-_]")


SESSION_DATE = re.compile(r"(\d{4})(\d{2})(\d{2})-\d{6}-[0-9a-f]+")


def _package_date(name, session=None):
    m = DATE_IN_NAME.search(os.path.basename(name or ""))
    if m:
        return m.group(1)
    m = SESSION_DATE.search(session or "")
    return f"{m.group(1)}{m.group(2)}{m.group(3)}" if m else None


def parse_text(text, filename, package=None, ctx=None):
    """Parse one log text. Returns (records, stats)."""
    ctx = dict(ctx or {})
    ctx["file"] = filename
    ctx["package"] = package or ctx.get("package")
    date = ctx.get("date") or _package_date(package or filename, ctx.get("session"))
    if not date:
        m = SESSION_DATE.search(text[:20000])
        if m:
            date = f"{m.group(1)}{m.group(2)}{m.group(3)}"
    ctx["date"] = date
    register_users(text)
    col = Collector()
    unknown = []
    lines = text.splitlines()
    quiet = filename in REPORT_FILES
    for i, line in enumerate(lines, 1):
        m = SESSION_LINE.search(line)
        if m:
            ctx["session"], ctx["build"] = m.group(1), m.group(2)
            if not ctx.get("date"):
                ctx["date"] = date = _package_date(package or filename, m.group(1))
        else:
            p = PLAYER_TOKEN.search(line)
            if p and not ctx.get("session"):
                ctx["session"] = p.group(1)
            prov = PROVENANCE.search(line)
            if prov and not ctx.get("build"):
                ctx["build"] = prov.group(1)[:12]
        iso = ISO_TS.search(line)
        if iso:
            ctx["ts"] = iso.group(1) + "Z"
        else:
            clock = re.search(r"\b(\d\d:\d\d:\d\d)\b", line)
            if clock and date:
                ctx["ts"] = f"{date[:4]}-{date[4:6]}-{date[6:8]}T{clock.group(1)}+03:00"

        made = False
        for rule in RULES:
            try:
                if rule(line, ctx, col, i):
                    made = True
            except Exception:
                continue
        if not made and not quiet and any(marker in line for marker in STRUCTURED_MARKERS):
            unknown.append((i, line[:160]))
    records = [] if filename in NO_RECORD_FILES else col.records
    found = {}
    for rec in records:
        if rec.get("session") and rec.get("build"):
            found[rec["session"]] = rec["build"]
    if ctx.get("session") and ctx.get("build"):
        found[session_token(ctx["session"])] = ctx["build"]
    stats = {"file": filename, "lines": len(lines), "records": len(records),
             "unknown": len(unknown), "unmapped": col.unmapped,
             "unknown_samples": unknown[:5], "session_build": found}
    return records, stats


def parse_package(path):
    """Parse a zip, a directory or a single log file. Returns (records, stats, sessions)."""
    package = os.path.basename(path.rstrip("/"))
    texts = []
    if zipfile.is_zipfile(path):
        with zipfile.ZipFile(path) as z:
            for info in z.infolist():
                if info.is_dir():
                    continue
                name = os.path.basename(info.filename)
                if not name or name.startswith("."):
                    continue
                try:
                    texts.append((name, z.read(info).decode("utf-8", "replace")))
                except Exception:
                    continue
    elif os.path.isdir(path):
        for name in sorted(os.listdir(path)):
            full = os.path.join(path, name)
            if not os.path.isfile(full):
                continue
            try:
                texts.append((name, open(full, "rb").read().decode("utf-8", "replace")))
            except Exception:
                continue
    else:
        texts.append((os.path.basename(path), open(path, "rb").read().decode("utf-8", "replace")))

    # logs first, reports last: a report quoting a log line must not win the record
    texts.sort(key=lambda item: (item[0] in REPORT_FILES, item[0]))

    date = _package_date(package)
    if not date:
        for _, text in texts:
            m = SESSION_DATE.search(text)
            if m:
                date = f"{m.group(1)}{m.group(2)}{m.group(3)}"
                break

    records, file_stats, sessions = [], [], {}
    for name, text in texts:
        recs, st = parse_text(text, name, package, {"date": date})
        records.extend(recs)
        file_stats.append(st)

    # session -> build is stated once (VERDICTS.txt) and applies to every record
    session_build = {}
    for st in file_stats:
        session_build.update(st.get("session_build") or {})
    for rec in records:
        if rec.get("session") and rec.get("build"):
            session_build[rec["session"]] = rec["build"]
    if len(session_build) == 1:
        only_session, only_build = next(iter(session_build.items()))
        for rec in records:
            if not rec.get("session"):
                rec["session"] = only_session
            if not rec.get("build"):
                rec["build"] = only_build
    for rec in records:
        if rec.get("session") and not rec.get("build"):
            rec["build"] = session_build.get(rec["session"])
        if rec.get("session"):
            sessions[rec["session"]] = rec.get("build")

    # a cost row inherits the raster/codec/quality its session planned
    plans = {}
    for rec in records:
        if rec["surface"] == "export.plan.raster":
            plans.setdefault(rec.get("session"), {})["raster"] = rec["observed"]["value"]
        elif rec["surface"] == "export.plan.codec":
            plans.setdefault(rec.get("session"), {})["codec"] = rec["observed"]["value"]
        elif rec["surface"] == "export.plan.quality":
            plans.setdefault(rec.get("session"), {})["quality"] = rec["observed"]["value"]
    for rec in records:
        if not rec["surface"].startswith("export."):
            continue  # export settings describe the export line, not playback
        plan = plans.get(rec.get("session")) or {}
        for key, value in plan.items():
            rec["input"].setdefault(key, value)
    return records, file_stats, sessions


def record_key(rec):
    """Identity of an observation: same surface, same input, same value, same session."""
    blob = json.dumps({"s": rec.get("surface"), "i": rec.get("input"),
                       "o": rec.get("observed"), "sess": rec.get("session")}, sort_keys=True)
    return hashlib.sha256(blob.encode()).hexdigest()[:16]


def package_sha256(path):
    if not os.path.isfile(path):
        return None
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()
