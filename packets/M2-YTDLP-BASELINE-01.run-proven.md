# M2-YTDLP-BASELINE-01: measured product <=1080p logic baseline
state: candidate

```packet-json
{
  "packet_id": "M2-YTDLP-BASELINE-01",
  "writer": "gdb",
  "code_owner": "M2-source product lane",
  "product_repo": "goreda/gorav",
  "product_sha": "a34e2cd96b6825932a196424a17cc62962e910a7",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/LabYtdlpAdapter.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "LabYtdlp.checkCap(_:) throws -> Int; argv construction; resolveFormats(_:maxH:) throws -> Resolved",
    "types": "Resolved with selected videoUrl/audioUrl/height, per-URL headers, capped indicator; typed LabYtdlpError",
    "ownership_lifetime": "Pure value-based selection/redaction/argv model; process execution remains outside the Swift seam",
    "caller": "kits/b6-ytdlp/main.swift scenario driver compiled with swiftc",
    "callee": "Product LabYtdlpAdapter.swift at the pin"
  },
  "test": {
    "command": "bash kits/m2-source-packets/ytdlp-baseline.sh",
    "expected": "exit0;16 unittest cases OK;compiled Swift/Python outputs byte-identical;exact marker PARITY OK: 57 scenarios, 172 lines byte-identical; final YTDLP_BASELINE python=0 product_parity=0 exact_marker=0. Does not prove real process spawning or resolved URL playback.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "kits/m2-source-packets/ytdlp-baseline.sh"
    ],
    "return_form": "module"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "kits/m2-source-packets/ytdlp-baseline.sh",
        "block": "runner"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "a34e2cd96b6825932a196424a17cc62962e910a7",
    "command": "bash kits/m2-source-packets/ytdlp-baseline.sh",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-16T11:31:07.725632+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "YTDLP_BASELINE python=0 product_parity=0 exact_marker=0",
    "inline_files": [
      {
        "path": "kits/m2-source-packets/ytdlp-baseline.sh",
        "block": "runner",
        "sha256": "c1ddb7983672c8eb2e6bd4a9be2194a85a0bdfe24a2db0fc68903f0e878f3f36"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "b68702160750f1807084f71f545efef3affbfd03240dbbe04710e3b73135750e",
    "last_5_lines": [
      "Ran 16 tests in 1.015s",
      "",
      "OK",
      "PARITY OK: 57 scenarios, 172 lines byte-identical",
      "YTDLP_BASELINE python=0 product_parity=0 exact_marker=0"
    ],
    "receipt_sha256": "314d91e600b8481c4226ebb335f19432b7988136d034d32a6a13670403a73c54"
  }
}
```

## Scope
Real compiled product selection/cap/argv/redaction logic, compared with the same-lineage Python carrier. Python16 tests include fake process tests; Swift does not spawn a process. No live ytdlp, media-open, TLS or service availability acceptance.

## Count correction
At this pin scenarios.json holds57 entries; parity.py emits one marker per entry. README58 is stale. Prior recipe58 failure remains history. This packet asserts57 and172 exactly without changing any scenario or product assertion.

## Product source (whole file sha256 dc04b472b9feb7e36d8b3596e3d60f81b6f719a91221eab96c290a9af66c3217)
[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

## Pinned scenarios
```json id=fixtures1
[
 {"op":"redact","text":"ERROR: Authorization: Basic dXNlcjpwYXNz end"},
 {"op":"redact","text":"ERROR: authorization=Bearer abc.def.ghi123 end"},
 {"op":"redact","text":"ERROR: Proxy-Authorization: Basic QQQQQQQQ end"},
 {"op":"redact","text":"ERROR: Set-Cookie: a=SECRETX; Path=/ end"},
 {"op":"redact","text":"ERROR: X-Api-Key: SECRETX end"},
 {"op":"redact","text":"ERROR: x-goog-auth-token: SECRETX end"},
 {"op":"redact","text":"ERROR: X-Session-Id: SECRETX end"},
 {"op":"redact","text":"ERROR: https://u:SECRETX@h.invalid/p end"},
 {"op":"redact","text":"ERROR: https://SECRETX@h.invalid/p end"},
 {"op":"redact","text":"ERROR: https://h/p?Signature=SECRETX&Policy=SECRETX&Key-Pair-Id=SECRETX end"},
 {"op":"redact","text":"ERROR: https://h/p;token=SECRETX end"},
 {"op":"redact","text":"ERROR: {\"password\": \"SECRETX\"} end"},
 {"op":"redact","text":"ERROR: password=SECRETX end"},
 {"op":"redact","text":"ERROR: access_token: SECRETX end"},
 {"op":"redact","text":"ERROR: eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJTRUNSRVRYIn0.sigsigsig end"},
 {"op":"redact","text":"ERROR: id=AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA end"},
 {"op":"redact","text":"ERROR: COOKIE:SECRETX end"},
 {"op":"redact","text":"ERROR: cookie = SECRETX; b=SECRETX end"},
 {"op":"redact_headers","headers":{"X-Custom-Token":"v","Proxy-Authorization":"v","Referer":"https://r/"}},
 {"op":"is_secret","name":"X-Session-Id"},
 {"op":"is_secret","name":"User-Agent"},
 {"op":"is_secret","name":"x-api-key"},
 {"op":"check_cap","value":1080},
 {"op":"check_cap","value":1081},
 {"op":"check_cap","value":0},
 {"op":"check_cap","value":-1},
 {"op":"check_cap","value":"1080"},
 {"op":"check_cap","value":null},
 {"op":"check_cap","value":1080.0},
 {"op":"check_cap","value":true},
 {"op":"check_cap","value":1},
 {"op":"argv","url":"https://e.invalid/?a=1&b=2; rm -rf /"},
 {"op":"argv","url":"file:///etc/passwd"},
 {"op":"argv","url":"--exec=x"},
 {"op":"argv","url":"ftp://x"},
 {"op":"argv","url":"https://e.invalid/","cookies_file":"/nonexistent"},
 {"op":"argv","url":"https://e.invalid/","cookies_file":"fixtures/ok.json"},
 {"op":"argv","url":"https://e.invalid/","max_h":720},
 {"op":"resolve","info_file":"ok.json"},
 {"op":"resolve","info_file":"xorigin.json"},
 {"op":"resolve","info":{"formats":[{"url":"https://e/u1","height":720,"vcodec":"a","acodec":"b","tbr":1},{"url":"https://e/u2","height":720,"vcodec":"a","acodec":"none","tbr":2},{"url":"https://e/u3","vcodec":"none","acodec":"o","abr":9}]}},
 {"op":"resolve","info":{"formats":[{"url":"https://e.invalid/n","vcodec":"av01","acodec":"opus"}]}},
 {"op":"resolve","info":{"formats":[{"url":"https://e.invalid/n","vcodec":"av01","acodec":"opus","height":"720"}]}},
 {"op":"resolve","info":{"formats":[{"url":"https://e.invalid/n","vcodec":"av01","acodec":"opus","height":0}]}},
 {"op":"resolve","info":{"formats":[{"url":"https://e/x","vcodec":"a","acodec":"b","height":1081},{"url":"https://e/y","vcodec":"a","acodec":"b","height":1080}]},"max_h":1080},
 {"op":"resolve","info":{"formats":[{"url":"https://e/x","vcodec":"a","acodec":"b","height":720},{"url":"https://e/y","vcodec":"a","acodec":"b","height":480}]},"max_h":600},
 {"op":"resolve","info":{"formats":[{"format_id":"x","height":2160,"vcodec":"av01","acodec":"opus","url":"https://e.invalid/x"}]}},
 {"op":"resolve","info":{"title":"only audio","formats":[{"url":"https://e/a1","vcodec":"none","acodec":"opus","abr":128},{"url":"https://e/a2","vcodec":"none","acodec":"aac","abr":64}]}},
 {"op":"resolve","info":{"url":"https://e.invalid/direct","height":720,"vcodec":"avc1","acodec":"aac"}},
 {"op":"resolve","info":{"formats":[]}},
 {"op":"resolve","info":{"formats":[{"url":"https://e/m","height":100,"vcodec":"a","acodec":"b","protocol":"mhtml"}]}},
 {"op":"classify","stderr":"ERROR: Sign in to confirm. Cookie: sid=x"},
 {"op":"classify","stderr":"This video is not available in your country"},
 {"op":"classify","stderr":"ERROR: Unsupported URL: https://x"},
 {"op":"classify","stderr":"unable to download video data: timed out"},
 {"op":"classify","stderr":"ERROR: HTTP Error 404: Not Found"},
 {"op":"classify","stderr":"something entirely novel happened"}
]
```

## Packet runner
```sh id=runner
#!/usr/bin/env bash
set -u -o pipefail
cd kits/b6-ytdlp
export SWIFTC=${SWIFTC:-swiftc} PYTHONDONTWRITEBYTECODE=1
"$SWIFTC" --version || exit 2
python3 -m unittest test_ytdlp_adapter -v; prc=$?
bash run_parity.sh | tee /tmp/m2-ytdlp-canonical.out; src=$?
grep -qx 'PARITY OK: 57 scenarios, 172 lines byte-identical' /tmp/m2-ytdlp-canonical.out; mrc=$?
printf 'YTDLP_BASELINE python=%s product_parity=%s exact_marker=%s\n' "$prc" "$src" "$mrc"
[ "$prc" -eq 0 ] && [ "$src" -eq 0 ] && [ "$mrc" -eq 0 ]
```

```text id=actual_run_log
Swift version 6.1.2 (swift-6.1.2-RELEASE)
Target: x86_64-unknown-linux-gnu
test_1080_cap (test_ytdlp_adapter.T) ... /tmp/packet-proof-6ixfpahj/tree/kits/b6-ytdlp/test_ytdlp_adapter.py:5: ResourceWarning: unclosed file <_io.BufferedReader name=4>
  return Y.resolve("https://example.invalid/watch?v=1", exe=FAKE, env={"FAKE_MODE": mode}, **kw)
ResourceWarning: Enable tracemalloc to get the object allocation traceback
/tmp/packet-proof-6ixfpahj/tree/kits/b6-ytdlp/test_ytdlp_adapter.py:5: ResourceWarning: unclosed file <_io.BufferedReader name=6>
  return Y.resolve("https://example.invalid/watch?v=1", exe=FAKE, env={"FAKE_MODE": mode}, **kw)
ResourceWarning: Enable tracemalloc to get the object allocation traceback
ok
test_adversarial_redaction (test_ytdlp_adapter.T) ... /usr/lib/python3.10/traceback.py:236: ResourceWarning: unclosed file <_io.BufferedReader name=4>
  tb.tb_frame.clear()
ResourceWarning: Enable tracemalloc to get the object allocation traceback
/usr/lib/python3.10/traceback.py:236: ResourceWarning: unclosed file <_io.BufferedReader name=6>
  tb.tb_frame.clear()
ResourceWarning: Enable tracemalloc to get the object allocation traceback
ok
test_argv_safety (test_ytdlp_adapter.T) ... ok
test_bad_json (test_ytdlp_adapter.T) ... ok
test_cancel (test_ytdlp_adapter.T) ... ok
test_cap_is_invariant (test_ytdlp_adapter.T) ... ok
test_cookie_file_handoff (test_ytdlp_adapter.T) ... ok
test_env_not_inherited (test_ytdlp_adapter.T) ... /tmp/packet-proof-6ixfpahj/tree/kits/b6-ytdlp/test_ytdlp_adapter.py:47: ResourceWarning: unclosed file <_io.BufferedReader name=4>
  os.environ["LEAK_TEST"]="1"; r = Y.resolve("https://e.invalid/", exe=FAKE, env={"FAKE_MODE":"argv"}); self.assertTrue(r.video_url)
ResourceWarning: Enable tracemalloc to get the object allocation traceback
/tmp/packet-proof-6ixfpahj/tree/kits/b6-ytdlp/test_ytdlp_adapter.py:47: ResourceWarning: unclosed file <_io.BufferedReader name=6>
  os.environ["LEAK_TEST"]="1"; r = Y.resolve("https://e.invalid/", exe=FAKE, env={"FAKE_MODE":"argv"}); self.assertTrue(r.video_url)
ResourceWarning: Enable tracemalloc to get the object allocation traceback
ok
test_failure_classified_and_redacted (test_ytdlp_adapter.T) ... ok
test_headers_scoped_per_url (test_ytdlp_adapter.T) ... ok
test_muxed_preferred_only_if_not_worse (test_ytdlp_adapter.T) ... ok
test_no_format_within_cap (test_ytdlp_adapter.T) ... ok
test_redaction (test_ytdlp_adapter.T) ... ok
test_timeout_kills (test_ytdlp_adapter.T) ... ok
test_title_redacted (test_ytdlp_adapter.T) ... ok
test_unknown_height_rejected_not_zero (test_ytdlp_adapter.T) ... ok

----------------------------------------------------------------------
Ran 16 tests in 1.015s

OK
PARITY OK: 57 scenarios, 172 lines byte-identical
YTDLP_BASELINE python=0 product_parity=0 exact_marker=0
```
