"""One shape for a gate's last line: it either measured something or it says why it could not.

A green that prints zero for every count reads the same on a quiet day and on a day when the gate looked at nothing,
and a number with no ref does not say which tree it was measured on. Every gate prints one of these two lines.
"""
import subprocess


def ref(default="unknown"):
    try:
        return subprocess.run(["git", "rev-parse", "--short=9", "HEAD"], capture_output=True, text=True).stdout.strip() or default
    except Exception:
        return default


def ok(gate, measured, unit="rows", **fields):
    if not measured:
        raise ValueError("a gate that measured nothing prints nothing_to_measure, not measured=0")
    extra = "".join(" %s=%s" % (k, v) for k, v in fields.items())
    return "%s_OK measured=%d %s%s ref=%s" % (gate, measured, unit, extra, ref())


def nothing(gate, reason, **fields):
    if not reason:
        raise ValueError("nothing_to_measure needs a reason")
    extra = "".join(" %s=%s" % (k, v) for k, v in fields.items())
    return "%s_NOTHING_TO_MEASURE reason=%s%s ref=%s" % (gate, reason, extra, ref())
