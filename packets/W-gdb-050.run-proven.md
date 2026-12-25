# W-gdb-050 195b-B6 yt-dlp adapter: consuming pin
state: candidate
solver lab: 1nstinct
reviewer lab: unclaimed
id: W-gdb-050

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the yt-dlp adapter (195b-B6) resolves non-admitted URLs; without the pinned router seam and subprocess bounds it becomes an unbounded credential-leaking shell-out.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0285/B6; the lab module implements against the pinned interface below.

## expected behaviour
a bounded subprocess adapter following the pinned resolver pattern (needsMegaResolver / needsWebTorrentBridge): non-admitted-scheme URLs (e.g. ftp:) stay refused(.schemeNotAdmitted) in OpenURLRouter, while generic https is admitted directRemote(id: url, seekable: true) by the pinned body - the adapter's job is extractor resolution of admitted URLs, not scheme gating (router pinned, untouched); the adapter is additive: resolve(url) -> Result<admitted http(s) URL + media JSON, AdapterRefusal>; subprocess ABI: fixed argv (no shell), timeout enforced, stdout byte cap enforced, cancel kills the process group; any credential-looking field in extractor output is redacted before any surface and the redaction is counted; no live paid or authenticated calls in tests (synthetic fake extractor only).

## exact call site and interface
OpenURLRouter.swift (pinned excerpt) is the admission gate the adapter feeds; the adapter itself is app-side additive code + kits/b6-ytdlp-pin/ fake-extractor fixtures.

## behaviour that must not change
the router stays closed-world: unadmitted schemes refuse typed unless an adapter resolves them first; no router change in this packet.

## acceptance test (from the product repo)
python3 kits/b6-ytdlp-pin/check.py kits/b6-ytdlp-pin/fixtures.json exits 0; cap/timeout/cancel/redaction rows match goldens against the fake extractor.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVCore/OpenURLRouter.swift (sha256 8b60f350, lines 11-62 of 101)
```swift id=source1
[product source removed 2026-12-25: 47 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: 1nstinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"url": "https://unsupported-site.example/watch?v=x", "expect": "router -> directRemote(id: url, seekable: true) per the pinned body (generic admitted https, NOT schemeNotAdmitted); the adapter decision is separate: resolve() runs the fake extractor and returns ResolvedRemote or AdapterRefusal.extractorFailed(code)"}, {"process": "fake extractor emits 10MB json", "expect": "bounded: output cap enforced, process killed, typed refusal"}, {"process": "json contains Authorization header", "expect": "header redacted before any surface; redaction counter increments"}]
```

```python id=kit1
[product source removed 2026-12-25: 88 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"case": "success_with_credentials",
  "expect": "admitted https URL resolved; credential-looking fields redacted and counted"},
 {"case": "oversized_output",
  "expect": "output cap exceeded: capped and refused, never a partial resolve"},
 {"case": "timeout_row",
  "expect": "hung child refused as timeout; process-group cancelled and reaped"}
]

```

```text id=actual_run_log
PASS success_with_credentials redacted=2
PASS oversized_output capped and refused
PASS timeout_row refused, process-group cancelled
PASS negative control: oversized output refused
b6-ytdlp-pin: 3/3 rows PASS
```
