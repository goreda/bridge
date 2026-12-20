#!/usr/bin/env python3
"""Export look capture contract test (Linux, no mpv, no Swift toolchain).

Locks the cross-side contract the Photon look snapshot and the gor-quality
calibration depend on, so a lane edit on either side (Lua scripts or Swift
host) fails loudly instead of desyncing the capture. Static checks only: this
test proves the contract code is present and consistent across sides. It does
NOT prove a live capture; that needs the owner's Mac (export mode, real mpv).

Contract legs:
  L1  photon.lua REQUIRED_RENDER_PROPS is exactly the 10 F1 render properties.
      gamma, target-trc, target-contrast and target-peak are the gamma family:
      they are read once at capture start and re-verified at finalize (the
      "controls/gamma freeze during capture" is this frozen read + drift
      refusal; there is no write-lock on interactive controls by design).
  L2  photon-provider-declaration handler accepts only an absolute
      render-stack-v1.json path without "..", else falls back to the fixed
      mpv-config slot.
  L3  photon-look-snapshot handler answers schema photon-look-snapshot/6.
  L4  finalize barriers refuse drift of: per-script controls, photon controls,
      the look string, every F1 render property, adaptive state, export epoch.
  L5  provider declaration is content-hashed through the bounded reader; an
      absent declaration is a typed providerLockSHA256 refusal (the provider
      lane owns the declaration file itself; this lane owns the read path).
  C1  photon-common.lua publish_controls stamps _script, _rev and _load_gen
      from the shared user-data/photon/source-generation document.
  S1  photon-grain/-sharp/-chrome publish enabled + user_enabled;
      photon-negativ publishes n_enabled + h_enabled + m_enabled.
  W1  Swift PhotonLookSnapshot.requiredProperties equals the L1 set (drift
      guard between the Lua payload and the Swift validated model).
  W2  Swift neverBaked keeps the display-state keys out of the snapshot.
  W3  Swift PhotonLookEnvelope pins schema /6 and the five required scripts.
  W4  Swift PhotonLookCapture keeps the 8 s host deadline and validates the
      provider declaration path before sending it.
  W5  Swift preflight lists "Photon look snapshot" on a capture failure and
      "calibration on real frames" exactly when calibratedCRF() is nil for
      gor quality (ExportJob.plan refuses gor without a calibrated CRF).

Usage: export_look_capture_contract.py [GOR_TREE]
GOR_TREE defaults to the parent directory of this tools/ directory (the
archive/gor tree in a checkout). Exit: 0 clean, 1 findings, 2 usage error.
"""
import os, re, sys

FINDINGS = []

def check(leg, ok, detail):
    if not ok:
        FINDINGS.append("%s: %s" % (leg, detail))

def read(tree, rel):
    p = os.path.join(tree, rel)
    if not os.path.isfile(p):
        FINDINGS.append("missing file: %s" % rel)
        return ""
    with open(p, "r", encoding="utf-8", errors="replace") as f:
        return f.read()

F1_KEYS = ["glsl-shaders", "glsl-shader-opts", "gamma", "target-peak", "target-trc",
           "target-contrast", "video-crop", "video-rotate", "video-aspect-override", "deinterlace"]
STACK = ["photon", "photon-grain", "photon-sharp", "photon-chrome", "photon-negativ"]
SCRIPTS_DIR = os.path.join("Resources", "vendor", "mpv", "scripts")
PICTURE_DIR = os.path.join("Sources", "gor", "Picture")

def lua_string_set(block):
    return set(re.findall(r'"([^"]+)"', block))

def main():
    tree = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if not os.path.isdir(os.path.join(tree, SCRIPTS_DIR)):
        print("usage error: %s has no %s" % (tree, SCRIPTS_DIR))
        return 2

    photon = read(tree, os.path.join(SCRIPTS_DIR, "photon.lua"))
    common = read(tree, os.path.join(SCRIPTS_DIR, "photon-common.lua"))

    m = re.search(r'GS\.REQUIRED_RENDER_PROPS\s*=\s*\{(.*?)\}', photon, re.S)
    check("L1", m is not None, "REQUIRED_RENDER_PROPS block not found in photon.lua")
    if m:
        got = lua_string_set(m.group(1))
        check("L1", got == set(F1_KEYS), "F1 property set drift: missing=%s extra=%s" % (sorted(set(F1_KEYS) - got), sorted(got - set(F1_KEYS))))

    h = re.search(r'register_script_message\("photon-provider-declaration".*?\nend\)', photon, re.S)
    check("L2", h is not None, "photon-provider-declaration handler not found")
    if h:
        b = h.group(0)
        check("L2", 'path:sub(1, 1) == "/"' in b, "handler does not require an absolute path")
        check("L2", "render%-stack%-v1%.json" in b, "handler does not pin the render-stack-v1.json name")
        check("L2", '%.%.' in b or 'find("%.%.")' in b, "handler does not reject '..' in the path")

    check("L3", 'register_script_message("photon-look-snapshot"' in photon, "photon-look-snapshot handler not found")
    check("L3", 'photon-look-snapshot/6' in photon, "schema photon-look-snapshot/6 not emitted")

    for label, pat in [
        ("controls", r'controls of \'" \.\. name \.\. "\' changed during capture'),
        ("photon controls", r"photon controls changed during capture"),
        ("look", r"look changed during capture"),
        ("render property", r'render property \'" \.\. name \.\. "\' changed during capture'),
        ("adaptive state", r"adaptive state changed during capture"),
        ("export epoch", r"export epoch changed during capture"),
    ]:
        check("L4", re.search(pat, photon) is not None, "finalize barrier for %s drift missing" % label)

    check("L5", "bounded_sha" in photon, "bounded content reader missing")
    check("L5", "providerLockSHA256 source absent" in photon, "typed refusal for an absent provider declaration missing")

    check("C1", "function M.publish_controls" in common, "publish_controls not found in photon-common.lua")
    if "function M.publish_controls" in common:
        body = common.split("function M.publish_controls", 1)[1]
        for stamp in ("controls._script", "controls._rev", "controls._load_gen"):
            check("C1", stamp in body, "publish_controls does not stamp %s" % stamp)
        check("C1", "user-data/photon/source-generation" in body, "_load_gen is not the shared source-generation document")

    req = {"photon-grain": ["enabled", "user_enabled"], "photon-sharp": ["enabled", "user_enabled"],
           "photon-chrome": ["enabled", "user_enabled"], "photon-negativ": ["n_enabled", "h_enabled", "m_enabled"]}
    for name, keys in req.items():
        src = read(tree, os.path.join(SCRIPTS_DIR, name + ".lua"))
        ok = 'publish_controls("%s"' % name in src
        check("S1", ok, "%s never publishes controls" % name)
        for k in keys:
            check("S1", re.search(r'publish_controls\("%s".*?\b%s\s*=' % (re.escape(name), k), src, re.S) is not None,
                  "%s controls lack key %s" % (name, k))

    snap = read(tree, os.path.join(PICTURE_DIR, "PhotonLookSnapshot.swift"))
    m = re.search(r'requiredProperties[^=]*=\s*\[(.*?)\]', snap, re.S)
    check("W1", m is not None, "requiredProperties not found in PhotonLookSnapshot.swift")
    if m:
        got = lua_string_set(m.group(1))
        check("W1", got == set(F1_KEYS), "Swift/Lua F1 drift: missing=%s extra=%s" % (sorted(set(F1_KEYS) - got), sorted(got - set(F1_KEYS))))
    for k in ("backlight", "ambient", "dimming", "zoom", "pan", "panscan", "osd", "hud", "stereo", "vr"):
        check("W2", '"%s"' % k in snap, "neverBaked lost display key %s" % k)

    env = read(tree, os.path.join(PICTURE_DIR, "PhotonLookEnvelope.swift"))
    check("W3", 'schema = "photon-look-snapshot/6"' in env, "envelope schema pin missing")
    for name in STACK:
        check("W3", '"%s"' % name in env, "envelope requiredScripts lost %s" % name)

    cap = read(tree, os.path.join(PICTURE_DIR, "PhotonLookCapture.swift"))
    check("W4", "hostDeadlineSeconds = 8.0" in cap, "host capture deadline is not 8 s")
    check("W4", 'hasSuffix("/render-stack-v1.json")' in cap, "provider declaration path validation missing on the host")

    panel = read(tree, os.path.join("Sources", "gor", "Export", "UI.swift"))
    check("W5", 'missing.append("Photon look snapshot")' in panel, "preflight no longer lists the look snapshot as missing on capture failure")
    check("W5", 'missing.append("calibration on real frames" + (adapter.calibrationUnavailableReason' in panel, "preflight no longer lists calibration as missing without a calibrated CRF")
    check("W5", "func calibratedCRF() -> Int?" in panel, "ExportSnapshotAdapter.calibratedCRF contract changed")

    if FINDINGS:
        print("export_look_capture_contract: %d finding(s)" % len(FINDINGS))
        for f in FINDINGS:
            print("  " + f)
        return 1
    print("export_look_capture_contract: OK (L1-L5, C1, S1, W1-W5; static contract only, live capture NOT_RUN here)")
    return 0

if __name__ == "__main__":
    sys.exit(main())
