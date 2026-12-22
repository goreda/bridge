#!/usr/bin/env python3
"""holes.py - the stub surface's declared gaps, and the refusal that keeps a scenario off them.

The stub set declares what it does not implement. A missing type is a typecheck result. A missing
behaviour is worse: a callback that never fires makes a scenario that waits on it hang, and a hang
reads like a slow run rather than a defect; a call that does nothing makes a scenario that asserts on
it pass on a lie. Both are fine as a type surface and wrong as an execution surface.

A scenario names what it depends on (`waits_on` and `calls`). If either names a declared hole, the rig
refuses that scenario by name and exits 4 instead of running it. A refusal is never a pass and never a
gap: it says the rig cannot speak to that behaviour at all.

Boundary: the holes are the stub set's own declaration, not a discovery by the rig.
"""
from __future__ import annotations

import json
import os

REFUSED_EXIT = 4
LIMIT = ("refusal limit: a refusal fires from the scenario's own declaration, so a producer that waits "
         "on a surface it never declared is still uncovered")
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)


def load(path=None):
    path = path or os.path.join(ROOT, "holes.json")
    if not os.path.exists(path):
        return {"stub_set": "unknown", "stub_set_sha256": "", "holes": []}
    with open(path) as fh:
        return json.load(fh)


def normalise(symbol):
    s = str(symbol or "").strip().lower().replace(" ", "")
    return s.split("(")[0]


def refused(scenario, holes):
    """Returns the declared hole a scenario depends on, or None."""
    named = []
    for field in ("waits_on", "calls", "depends_on"):
        value = scenario.get(field) or []
        if isinstance(value, str):
            value = [value]
        named.extend(value)
    if not named:
        return None
    wanted = {normalise(x) for x in named}
    for hole in holes:
        if normalise(hole.get("symbol")) in wanted:
            return hole
    return None


def detail(hole, stub_set):
    return ("%s is %s: %s (stub set %s); refused instead of run"
            % (hole.get("symbol"), hole.get("kind"), hole.get("effect"), stub_set))


def summary(data):
    holes = data.get("holes") or []
    names = ", ".join("%s (%s)" % (h.get("symbol"), h.get("kind")) for h in holes) or "none"
    return ("holes: %d declared by %s sha256 %s: %s; %s"
            % (len(holes), data.get("stub_set"), (data.get("stub_set_sha256") or "")[:12], names, LIMIT))
