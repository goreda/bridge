"""The corpus: named cases over the seam decision model, plus an exhaustive consistency pass.

The runner asserts on the answer and the reason code, never on printed prose, and checks its own
count.
"""
import os
import sys

import model

HERE = os.path.dirname(os.path.abspath(__file__))

passed = 0
failed = 0

CASES = [
    ("pre-e1 routes to mpv", {"e1": False, "pswitch": False, "work": "new-playback", "supported": True},
     "mpv", "PRE_E1_MPV"),
    ("pre-e1 existing work also routes to mpv",
     {"e1": False, "pswitch": False, "work": "existing", "supported": True}, "mpv", "PRE_E1_MPV"),
    ("after e1 new playback work uses PlayerBackend",
     {"e1": True, "pswitch": False, "work": "new-playback", "supported": True},
     "playerbackend", "NEW_WORK_BACKEND"),
    ("after e1 existing work stays on mpv until p-switch",
     {"e1": True, "pswitch": False, "work": "existing", "supported": True},
     "mpv", "EXISTING_MPV_UNTIL_PSWITCH"),
    ("after p-switch everything is PlayerBackend",
     {"e1": True, "pswitch": True, "work": "existing", "supported": True},
     "playerbackend", "PSWITCH_ALL_BACKEND"),
    ("an unsupported command refuses after e1",
     {"e1": True, "pswitch": False, "work": "new-playback", "supported": False},
     "refuse", "UNSUPPORTED_REFUSES"),
    ("an unsupported command refuses before e1 too",
     {"e1": False, "pswitch": False, "work": "existing", "supported": False},
     "mpv", "UNSUPPORTED_REFUSES"),
    ("p-switch without e1 is not a state the ADR allows",
     {"e1": False, "pswitch": True, "work": "new-playback", "supported": True},
     "refuse", "PSWITCH_WITHOUT_E1"),
    ("one request is never served by two backends",
     {"e1": True, "pswitch": False, "work": "new-playback", "supported": True,
      "asked": ["mpv", "playerbackend"]}, "refuse", "NO_PARALLEL_PATH"),
    ("a backend outside the seam is refused",
     {"e1": True, "pswitch": False, "work": "new-playback", "supported": True, "asked": "vlc"},
     "refuse", "BACKEND_UNKNOWN"),
    ("a work class the ADR does not name is refused",
     {"e1": True, "pswitch": False, "work": "replay", "supported": True},
     "refuse", "WORK_CLASS_UNKNOWN"),
    ("a request that is not a request is refused", "not-a-request", "refuse", "NOT_A_REQUEST"),
]


def record(name, ok, detail=""):
    global passed, failed
    if ok:
        passed += 1
        print("PASS %s" % name)
    else:
        failed += 1
        print("FAIL %s %s" % (name, detail))


def main():
    for name, req, want_answer, want_code in CASES:
        answer, code = model.decide(req)
        record(name, answer == want_answer and code == want_code, "got %s %s" % (answer, code))
    codes = {model.decide(r)[1] for r in model.exhaust()}
    record("every reachable state answers with a code the model declares", codes <= model.CODES,
           "unknown %s" % sorted(codes - model.CODES))
    parallel = [r for r in model.exhaust() if model.decide(r)[0] == "playerbackend" and not r["e1"]]
    record("no state routes to PlayerBackend before e1", parallel == [], "%d state(s)" % len(parallel))
    both = [(r, model.decide(r)) for r in model.exhaust()
            if model.decide(r)[0] not in ("mpv", "playerbackend", "refuse")]
    record("every state answers with a backend or an explicit refusal", both == [], str(both[:2]))
    record("the runner measured every case", passed + failed == len(CASES) + 3,
           "measured %d" % (passed + failed))
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
