# W-gdb-001 b-gate B1/B2 cited bounds table + harness swap
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-001

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the native87 b-gate harness asserts pause-hold resume landing within 5s and post-seek audio landing within 10s. both bounds are marked PROPOSED in the harness header because no source-grounded value exists; a wrong bound either passes a real hang (too loose) or flakes a healthy player (too tight). the gate cannot go native with ungrounded bounds.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: Sources/b-gate-tests/main.swift (sha256 28ff620c, 11917B) - the harness with the PROPOSED bounds documented in its header; Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift (sha256 558ab8a4, 78639B) - resume/seek/close paths under test; Sources/GorAVSeekComposition/SeekComposition.swift (sha256 6c43336c, 17930B) - the 10s frame0 gate (the one GROUNDED bound) and the parkedVideo skip.
- current bounds and grounds are quoted in the b-gate main.swift header block "Bounds and their grounds".

## expected behaviour
an implementation in two parts. (1) kits/bounds-table/: bounds.json carrying one row per PROPOSED bound (resume-after-pause landing, post-seek audio landing), each row = value + unit + kind (hard-deadline or watchdog) + public citation (player documentation, platform media framework docs, or open-source player code) + confidence, plus check.py (stdlib only) validating every row. (2) Sources/b-gate-tests/main.swift: the B1 resume waitFor and B2 audio-landing waitFor read their bounds from the table (via named constants generated or loaded from bounds.json); the two PROPOSED header lines become cited entries. The solver picks the cited values from public sources; uncited rows are rejected by check.py, not shipped.

## exact call site and interface
Sources/b-gate-tests/main.swift header (bounds block) and the B1 resume waitFor (5s) and B2 audio-landing waitFor (10s) call sites - those two call sites consume the table. Deliverables: kits/bounds-table/bounds.json, kits/bounds-table/check.py, and the patched main.swift.

## behaviour that must not change
the GROUNDED bounds (frame0 anchor 10s, close_ms < 300) stay as they are; no harness behavior change beyond the two PROPOSED values moving to cited table rows.

## acceptance test (from the product repo)
python3 kits/bounds-table/check.py kits/bounds-table/bounds.json exits 0 with both rows cited; the negative-control row exits 1; the patched harness stays swiftc -parse clean.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/b-gate-tests/main.swift (sha256 28ff620c, lines 1-33 of 211)
```swift id=source1
// B-GATE (native87 Stage B, arch spec 00-gate-spec-native87): T3 pause gate
// on the REAL embedded session - the same GorAVEmbeddedSession call surface
// gor's GorAVPlayerHost drives (open / setPaused / seek / close), asserted
// through the public live snapshot fields added for this gate.
//
// Legs:
//   B0 open + FIRST live frame + FIRST live audio callbacks ONLY. This is
//      NOT the native86-flagged E1 continuity witness - E1 continuity runs
//      as a separate ops leg; B0 asserts only that presentation and audio
//      callbacks have STARTED.
//   B1 pause hold (>= 12 s, V2 shape): eof MUST NOT signal; the sink's
//      intentional-pause-silence counter ADVANCES; non-silence delivery,
//      presentation and time-pos FREEZE; render callbacks CONTINUE (a
//      callback-count freeze is not this product's contract).
//      Resume: non-silence resumes, presented advances, no .failed events.
//      Counter and time-pos witnesses must be NON-NIL on both samples:
//      nil==nil equality is not a freeze witness (absence = FAIL).
//   B2 parked seek: seek while paused; exact .seekCommitted payload; on
//      resume the landing frame presents (frame0 anchor re-arms at the
//      target) and audio lands (audioLandingFirstSampleSeconds grows).
//   B3 close from paused: EmbeddedCloseReport - close_ms < 300, typed clean
//      shutdown, counters non-nil.
//
// Bounds and their grounds (spec: "source-grounded existing timeouts, else
// explicit PROPOSED bounds"):
//   close_ms < 300        GROUNDED: e1-headless-tests main.swift close assertion.
//   frame0/anchor 10 s    GROUNDED: GorAVEmbeddedSession.seek firstFrameAnchor
//                         deadline ("10s bounds keyframe-distance decode
//                         catch-up at serial software-decode rates").
//   audio landing 10 s    PROPOSED: same ground as frame0 anchor (no existing
//                         numeric bound in evidence).
//   counter-advance 5 s   PROPOSED: first counter movement after a transition.
//   hold default 12 s     GROUNDED shape: STATUS.md arch-195b V2 "pause 12s /
```

### Sources/GorAVSeekComposition/SeekComposition.swift (sha256 6c43336c, lines 232-285 of 312)
```swift id=source2
[product source removed 2026-12-25: 54 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"schema":{"name":"str","value":"number","unit":"s|ms","kind":"hard-deadline|watchdog","citation":"public url","confidence":"low|medium|high"},"deliverableRows":["resume-after-pause landing","post-seek audio landing"],"negativeControl":{"row":{"name":"uncited example","value":5,"unit":"s","kind":"watchdog","citation":"","confidence":"low"},"expect":"check.py prints 'uncited example' and exits 1"}}
```

```text id=rf1
{"rows":[
{"name":"resume-after-pause landing","value":5,"unit":"s","kind":"watchdog",
 "citation":"https://raw.githubusercontent.com/androidx/media/release/libraries/exoplayer/src/main/java/androidx/media3/exoplayer/DefaultLoadControl.java",
 "also_cited":["https://raw.githubusercontent.com/mpv-player/mpv/master/DOCS/man/options.rst"],
 "supports":"DEFAULT_BUFFER_FOR_PLAYBACK_AFTER_REBUFFER_MS = 2000 (media3); mpv --cache-pause-wait default 1 s. These are the players' resume-buffer thresholds only; neither states a landing deadline.",
 "derivation":"5 s = 2.5x the 2 s media3 resume threshold; a margin, not a published bound.",
 "confidence":"low"},
{"name":"post-seek audio landing","value":10,"unit":"s","kind":"watchdog",
 "citation":"https://raw.githubusercontent.com/androidx/media/release/libraries/exoplayer/src/main/java/androidx/media3/exoplayer/DefaultLoadControl.java",
 "also_cited":["https://raw.githubusercontent.com/mpv-player/mpv/master/DOCS/man/options.rst"],
 "supports":"Same thresholds (1-2 s buffer before play). No public player source found that states a post-seek audio deadline; mpv --network-timeout default 60 s is a network I/O timeout, not a landing bound.",
 "derivation":"10 s = 5x the media3 2 s threshold; equals the product's own frame0 anchor (not public).",
 "confidence":"low"}
]}

```

```text id=rf2
import json, sys
KEYS = ("name", "value", "unit", "kind", "citation", "confidence")
def bad(r):
    for k in KEYS:
        if r.get(k) in (None, ""):
            return True
    if not isinstance(r["value"], (int, float)) or r["value"] <= 0: return True
    if r["unit"] not in ("s", "ms"): return True
    if r["kind"] not in ("hard-deadline", "watchdog"): return True
    if r["confidence"] not in ("low", "medium", "high"): return True
    return not str(r["citation"]).startswith(("http://", "https://"))
def main(p):
    d = json.load(open(p)); rows = d["rows"] if isinstance(d, dict) else d
    un = [r.get("name", "?") for r in rows if bad(r)]
    for n in un: print(n)
    if un: return 1
    print("bounds-check: %d/%d rows cited, 0 uncited PASS" % (len(rows), len(rows)))
    return 0
if __name__ == "__main__": sys.exit(main(sys.argv[1]))

```

```text id=actual_run_log
bounds-check: 2/2 rows cited, 0 uncited PASS
```
