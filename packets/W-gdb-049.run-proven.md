# W-gdb-049 195b-B5 HLS/IPTV: consuming pin
state: candidate
solver lab: 1nstinct
reviewer lab: unclaimed
id: W-gdb-049

```packet-json
[product source removed 2026-12-25: 85 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
HLS/IPTV (195b-B5) enters through the pinned URL router and avformat; without pinned provider options and selection/seek/cache rules a lab driver mis-selects variants or offers impossible seeks.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0284/B5; the lab module implements against the pinned interface below.

## expected behaviour
an HLS driver behind the pinned admission seam: OpenURLRouter.route (full body pinned in source1) admits generic http(s) as directRemote(id: url, seekable: true) - the pinned route output's seekable is a STATIC true, not a probe result. The additive provider layer (new layer, NOT the router) sits after admission: it opens via the pinned C seam gorav_r3_open_input (source2; the pinned option set is headers + cookies ONLY - nothing else is pinned), probes the opened context, and MAY downgrade seekable per probe (live edge -> no seek); the probe-refined value lives only in the provider's snapshot, the router is untouched. The provider's EXTRA avformat options are additive and must be named with values and version: pinned here against FFmpeg 8.0.1 (the lab static tree): live_start_index=-1, reconnect=1, reconnect_streamed=1, reconnect_delay_max=7, reconnect_on_network_error=1, reconnect_on_http_error="4xx,5xx", rw_timeout=15000000 (microseconds); these names/values are FFmpeg-version-sensitive, so the 8.0.1 pin is part of the contract. Variant selection: highest variant within a stated bandwidth budget, switch only at segment boundaries; live edge: no seek, live_start_index=-1 policy as above; cache: none beyond avformat-internal buffering (integrator decision; an app-level cache is a separate packet).

## exact call site and interface
OpenURLRouter.swift (pinned excerpt) is the admission gate; SnapshotInput/ActiveTransportSnapshot feed truthful transport state; delivery as driver code + kits/b5-hls-pin/ synthetic-server fixtures.

## behaviour that must not change
the router's refusal taxonomy and redirect-following rule are untouched; non-admitted schemes stay typed refusals.

## acceptance test (from the product repo)
python3 kits/b5-hls-pin/check.py kits/b5-hls-pin/fixtures.json exits 0 against the synthetic loopback server; selection/seek/live-edge rows match goldens.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVCore/OpenURLRouter.swift (sha256 8b60f350, lines 11-101 of 101) (full route() body included)
```swift id=source1
[product source removed 2026-12-25: 86 lines of product code; BLOCK 2536(a)]
```
### Sources/CFFmpeg/shim.h (sha256 0caee44b, lines 617-631 of 709) (pinned remote-open C seam: the ONLY pinned avformat option set is headers + cookies)
```c id=source2
/* =================== AUTHORED_R3 section begins ===================
 * R3 (arch-195b): remote open with transport options. AVDictionary is not
 * importable by Swift, so the dictionary is built, passed and freed entirely
 * on the C side; Swift only supplies the already-joined strings (or NULL).
 * Returns the avformat_open_input result code. */
static inline int gorav_r3_open_input(AVFormatContext **ctx, const char *url,
                                      const char *headers, const char *cookies) {
    AVDictionary *d = NULL;
    int rc;
    if (headers != NULL && headers[0] != '\0') { av_dict_set(&d, "headers", headers, 0); }
    if (cookies != NULL && cookies[0] != '\0') { av_dict_set(&d, "cookies", cookies, 0); }
    rc = avformat_open_input(ctx, url, NULL, d != NULL ? &d : NULL);
    av_dict_free(&d);
    return rc;
}
```


## roles and state
solver lab: 1nstinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"url": "https://edge.example/master.m3u8", "expect": "router -> directRemote(id: url, seekable: true) per the pinned body (static true, not a probe result); the additive provider layer may later downgrade seekable per probe in its own snapshot"}, {"url": "hls variant set bw budget 1.2M of 1.5M", "expect": "highest variant within budget; switch only at segment boundary"}, {"url": "live edge, probe reports not seekable", "expect": "provider layer offers no seek (router output unchanged); live_start_index=-1 and reconnect option values per the pinned FFmpeg 8.0.1 additive set"}]
```

```python id=kit1
[product source removed 2026-12-25: 76 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {
  "case": "budget_variant_and_boundary",
  "budget": 3500000,
  "master": "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1500000\nv1.m3u8\n#EXT-X-STREAM-INF:BANDWIDTH=3000000\nv2.m3u8\n#EXT-X-STREAM-INF:BANDWIDTH=6000000\nv3.m3u8\n",
  "playlist": "#EXTM3U\n#EXTINF:6.0,\ns0.ts\n#EXTINF:6.0,\ns1.ts\n#EXT-X-ENDLIST\n"
 },
 {
  "case": "live_edge_no_seek",
  "playlist": "#EXTM3U\n#EXTINF:6.0,\ns0.ts\n#EXTINF:6.0,\ns1.ts\n"
 },
 {
  "case": "budget_too_small",
  "budget": 1000000,
  "master": "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1500000\nv1.m3u8\n"
 }
]
```

```text id=actual_run_log
PASS budget_variant_and_boundary bw=3000000 seek->seg1@6.0
PASS live_edge_no_seek seek refused at live edge
PASS budget_too_small no variant selected
PASS negative control: mid-segment seek target rejected
b5-hls-pin: 3/3 rows PASS
```
