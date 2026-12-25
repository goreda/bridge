# W-gdb-037 redirect credential-redaction vectors
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-037

```packet-json
{
 "packet_id": "W-gdb-037",
 "writer": "gdb",
 "code_owner": "gdb integrator (gorav lane)",
 "product_repo": "goreda/gorav",
 "product_sha": "2112af0d60df16c5473173b664903f76ce54173e",
 "touched_files": [
  {
   "path": "Sources/remote-source-tests/main.swift",
   "excerpt_block": "source1"
  }
 ],
 "interface": {
  "signatures": "redirect-chain legs per remote-source-tests excerpt; vector runner replay -> PASS/FAIL",
  "types": "per-hop header expectation tables; cross-host redirect drops authorization/cookie; diagnostics redact credential values",
  "ownership_lifetime": "loopback only; no real credentials; diagnostics redact credential values",
  "caller": "redirect redaction vector runner",
  "callee": "remote-source-tests redaction legs (excerpt in packet) + loopback redirect chain"
 },
 "test": {
  "command": "swift run remote-source-tests",
  "expected": "exit 0; final line 'remote-source-tests: N PASS, 0 FAIL' with N >= 13; vector rows replay green; a seeded header leak is caught and printed redacted",
  "fixture_block": "fixtures1"
 },
 "target": {
  "branch": "ohal/gorav",
  "paths": [
   "kits/redirect-vectors/",
   "Sources/remote-source-tests/"
  ],
  "return_form": "patch"
 }
}
```

## problem (what fails for the user)
on redirect, authorization/cookie headers must not leak to a different host; a redaction regression is a credential leak to an attacker-controlled redirect target.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/remote-source-tests/main.swift (sha256 b7bfea62; redaction legs below, lines 1-80); remote-source-tests 13 PASS on Linux at the pin.
- real test command: swift run remote-source-tests stays green.

## expected behaviour
loopback redirect vectors: credential headers dropped on cross-host redirect, preserved same-host, diagnostics redacting credential values; expected header tables per hop; python-stdlib server chain included.

## exact call site and interface
the redaction legs in the pinned suite are the consumer pattern; vectors + server chain are the deliverable.

## behaviour that must not change
the 13 existing checks stay green; loopback only; no real credentials.

## acceptance test (from the product repo)
vectors replay green; a seeded header leak is caught and printed redacted.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/remote-source-tests/main.swift (sha256 b7bfea62, lines 1-80 of 115)
[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"chain":[{"host":"a.local","requestHeaders":["Authorization: Bearer <redacted>"]},{"redirect":"b.local"}],"expect":{"b.local":{"authorization":"ABSENT","cookie":"ABSENT"}},"sameHost":{"authorization":"preserved"}}
```
