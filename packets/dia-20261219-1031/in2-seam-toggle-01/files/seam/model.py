"""The PlayerBackend seam as a decision model, from ADR 0002.

Grounded in the ADR's own sentences: "New playback work uses PlayerBackend after e1; route stays
mpv until p-switch", "Unsupported commands refuse explicitly", "no parallel backend path". This is
a model of that decision, not a claim about the shipped code: it answers which backend serves one
request, and returns a reason code for every answer, so a disagreement can point at a rule instead
of at a paragraph.

No Swift, no product source: the inputs are flags and a work class, and the answer is a name.
"""
import itertools

BACKENDS = ("mpv", "playerbackend")
WORK = ("new-playback", "existing")
CODES = {
    "PRE_E1_MPV",                  # before e1 every request routes to mpv
    "NEW_WORK_BACKEND",            # after e1, new playback work uses PlayerBackend
    "EXISTING_MPV_UNTIL_PSWITCH",  # after e1 and before p-switch, existing work stays on mpv
    "PSWITCH_ALL_BACKEND",         # after p-switch the route is PlayerBackend for everything
    "UNSUPPORTED_REFUSES",         # a command the serving backend cannot run refuses explicitly
    "PSWITCH_WITHOUT_E1",          # p-switch before e1 is not a state the ADR allows
    "NO_PARALLEL_PATH",            # one request is never served by two backends
    "WORK_CLASS_UNKNOWN",          # a work class the ADR does not name
    "BACKEND_UNKNOWN",             # a backend name outside the seam
    "NOT_A_REQUEST",               # a request that is not a request
}


def decide(request):
    """(answer, code) for one request. answer is a backend name or 'refuse'."""
    if not isinstance(request, dict):
        return "refuse", "NOT_A_REQUEST"
    e1 = request.get("e1")
    pswitch = request.get("pswitch")
    work = request.get("work")
    supported = request.get("supported")
    asked = request.get("asked")
    if isinstance(asked, (list, tuple, set)) and len(set(asked)) > 1:
        return "refuse", "NO_PARALLEL_PATH"
    if asked is not None and str(asked) not in BACKENDS:
        return "refuse", "BACKEND_UNKNOWN"
    if pswitch and not e1:
        return "refuse", "PSWITCH_WITHOUT_E1"
    if work not in WORK:
        return "refuse", "WORK_CLASS_UNKNOWN"
    if not e1:
        return ("mpv", "UNSUPPORTED_REFUSES") if supported is False else ("mpv", "PRE_E1_MPV")
    if supported is False:
        return "refuse", "UNSUPPORTED_REFUSES"
    if pswitch:
        return "playerbackend", "PSWITCH_ALL_BACKEND"
    if work == "new-playback":
        return "playerbackend", "NEW_WORK_BACKEND"
    return "mpv", "EXISTING_MPV_UNTIL_PSWITCH"


def exhaust():
    """Every reachable state, so the model is checked on its whole space and not on samples."""
    for e1, pswitch, work, supported in itertools.product((False, True), repeat=4):
        yield {"e1": e1, "pswitch": pswitch, "work": "new-playback" if supported else "existing",
               "supported": supported}
