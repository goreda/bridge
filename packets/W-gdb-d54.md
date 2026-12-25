# W-gdb-d54: 195b-54 follow-on: audio witnesses for deadline-ends-at-open and mid-stream interrupt (rev 2)
> rev 2026-11-16-r5: pin rolled 8de6dc2 -> 8d11f78 (W073 D3 pre-origin head packet filter added to FFmpegSoftwareAudioDecoder.swift); ex_interrupt_box re-located 201-221 -> 217-237 and ex_request_interrupt 230-232 -> 246-248, byte-identical, hashes unchanged (45ea6926, 6f43191f); all excerpts re-verified byte-identical at 8d11f78.

> rev 2026-11-16-r4: pin rolled a34e2cd -> 8de6dc2 (interrupt/box work moved FFmpegSoftwareAudioDecoder.swift); ex_interrupt_box re-located 195-215 -> 201-221 and ex_request_interrupt 224-226 -> 230-232, byte-identical, hashes unchanged (45ea6926, 6f43191f); all excerpts re-verified byte-identical at 8de6dc2.

> rev 2026-11-16-r2: excerpt ranges/hashes rebound to pin 8786bfe3 (Team A log-verify fixes: 040 whole-file 1-137, d59 ex_store 119-155, d64 ex_test_tail 115-134, G0761 hash map added, stale header shas replaced). Supersedes the 2026-11-16 minting only after a fresh gate-flow run_proof binds to these bytes
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


Rev 2 after the ops semantic gate. The 195b-54 witness covers blocked headers (D1, D2) and a dribbled body at open time (D3). Two landed claims are not witnessed: (a) clearDeadline() at open commit means a streaming read slower than the open deadline is not aborted (D8); (b) requestInterrupt reaches a read that stalls AFTER a successful open (D9). Rev 2 changes: D9 now records whether the reader ended before the interrupt (D9a fails if so, so an early EOS/nil/failed can no longer pass), checks data flowed (D9b), and requires failed or nil as the terminal result (D9c). D8 and D9 each sit under an independent watchdog that prints FAIL and exits 1, so a hung await cannot hang the suite. If D9 fails, fix FFmpegSoftwareAudioDecoder so the session-owned interrupt slot aborts the stalled streaming read and return that fix with the patch.

Not in scope: video decoder, HTTPS/TLS, cache state, hardware audio. Excerpts are verbatim lines from the pinned product sha; the first comment line of each block is a label added by the packet writer and is not part of the excerpt hash. Fixture blocks are new text proposed by this packet.

```packet-json
{
  "packet": "W-gdb-d54",
  "code_owner": "gdb gorav integrator (decoder lane), owner of Sources/GorAVPlaybackCore and Sources/GorAVFFmpegAdapter on gorav/engine",
  "scope": "implementation",
  "product_repo": "goreda/gorav",
  "product_branch": "engine",
  "product_sha": "8d11f781fe1f2e780e08a024e82fda1a1ee4296d",
  "touched_files": [
    {
      "path": "Sources/audio-interrupt-tests/main.swift",
      "excerpt_block": "ex_test_head",
      "lines": "1-21"
    },
    {
      "path": "Sources/audio-interrupt-tests/main.swift",
      "excerpt_block": "ex_d3",
      "lines": "139-151"
    },
    {
      "path": "Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift",
      "excerpt_block": "ex_interrupt_box",
      "lines": "217-237"
    },
    {
      "path": "Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift",
      "excerpt_block": "ex_request_interrupt",
      "lines": "246-248"
    }
  ],
  "excerpt_sha256_8": {
    "ex_test_head": "b224223e",
    "ex_d3": "627b2ae1",
    "ex_interrupt_box": "45ea6926",
    "ex_request_interrupt": "6f43191f"
  },
  "interface": {
    "signatures": "No new product API. Existing: FFmpegSoftwareAudioDecoder.remoteOpenOptions, open(source:session:) async throws, nextEvent(session:) async returning an optional event with cases .opened, .pcm, .failed, .endOfStream, requestInterrupt(session:), close(session:) async. New test-only helpers: watchdog(_:_:) -> DispatchWorkItem, final class Flag, secondsSince(_:).",
    "types": "SessionID(uncheckedEpoch:), SourceOpenOptions(openDeadlineSeconds:), SourceDescriptor, as used by D1..D7.",
    "ownership_lifetime": "Per-check decoder instances; python server killed by the existing process teardown. The interrupt slot is committed to the session on successful open and cleared on close. Each watchdog is cancelled on normal completion.",
    "caller": "audio-interrupt-tests top-level script (top-level await).",
    "callee": "FFmpegSoftwareAudioDecoder read loop and its AudioInterruptBox shouldAbort callback."
  },
  "test": {
    "command": "swift run audio-interrupt-tests",
    "expected": "Exit 0. Output contains the existing PASS lines, then PASS D8, PASS D9a, PASS D9b, PASS D9c (D9c detail shows terminal=failed or terminal=nil and an elapsed time under 5 s), and ends with the existing final line reporting 0 FAIL. A hang prints \"FAIL D8 ...\" or \"FAIL D9 ... watchdog expired\" and exits 1 within 20 s. Requires the repo fixture used by the existing routes.",
    "fixture_block": "fx_audio_d8_d9_swift",
    "note": "Run by the integrator on Linux with the pinned provider; a lab without the repo returns the patch and states \"unrun\"."
  },
  "target": {
    "branch": "lane/gdb-196p-decoder (integrator creates it from product_sha; never ohal/gorav main or PR 3)",
    "paths": [
      "Sources/audio-interrupt-tests/main.swift",
      "Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/audio-interrupt-tests/main.swift",
        "block": "merged_main"
      }
    ]
  }
}
```

## Excerpt ex_test_head

```swift id=ex_test_head
// Sources/audio-interrupt-tests/main.swift lines 1-21 @ 8d11f781fe1f2e780e08a024e82fda1a1ee4296d
import Foundation
import GorAVCore
import GorAVFFmpegAdapter

// 195b-54 witness: bounded cancellation/deadline for remote audio open and
// stream-info through the provider interrupt path, per-open immutable
// validated options, credential-free diagnostics. Local python http fixtures
// (delayed headers, dribbled body) prove cancellation lands in bounded time.
// No HTTPS-provider or cache-state claim: loopback http only.

var failures = 0
func check(_ name: String, _ ok: Bool, _ info: String = "") {
    print((ok ? "PASS " : "FAIL ") + name + (ok || info.isEmpty ? "" : " \(info)"))
    if !ok { failures += 1 }
}

func validationError(_ o: SourceOpenOptions) -> SourceOpenOptionsError? {
    do { _ = try o.validatedForOpen(); return nil }
    catch let e as SourceOpenOptionsError { return e }
    catch { return nil }
}
```

## Excerpt ex_d3

```swift id=ex_d3
// Sources/audio-interrupt-tests/main.swift lines 139-151 @ 8d11f781fe1f2e780e08a024e82fda1a1ee4296d
// D3: deadline aborts an open stalled mid-body (dribbled bytes).
do {
    let d = FFmpegSoftwareAudioDecoder()
    d.remoteOpenOptions = SourceOpenOptions(openDeadlineSeconds: 1.0)
    let start = DispatchTime.now()
    do {
        try await d.open(source: remote("/dribble.wav"), session: SessionID(uncheckedEpoch: 203))
        check("D3 deadline aborts dribbled body", false, "opened")
    } catch {
        let elapsed = Double(DispatchTime.now().uptimeNanoseconds - start.uptimeNanoseconds) / 1e9
        check("D3 deadline exceeded on dribble", "\(error)".contains("deadline exceeded"), "\(error)")
        check("D3 bounded wait", elapsed < 10, String(format: "%.2fs", elapsed))
    }
```

## Excerpt ex_interrupt_box

```swift id=ex_interrupt_box
// Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift lines 217-237 @ 8d11f781fe1f2e780e08a024e82fda1a1ee4296d
    private final class AudioInterruptBox {
        private let lock = NSLock()
        private var flag = false
        private var deadlineNanos: UInt64?
        func set() { lock.lock(); flag = true; lock.unlock() }
        func reset(deadlineNanos: UInt64?) { lock.lock(); flag = false; self.deadlineNanos = deadlineNanos; lock.unlock() }
        func clearDeadline() { lock.lock(); deadlineNanos = nil; lock.unlock() }
        var isSet: Bool { lock.lock(); defer { lock.unlock() }; return flag }
        var deadlineExceeded: Bool {
            lock.lock(); defer { lock.unlock() }
            guard !flag, let d = deadlineNanos else { return false }
            return DispatchTime.now().uptimeNanoseconds >= d
        }
        var shouldAbort: Bool {
            lock.lock(); defer { lock.unlock() }
            if flag { return true }
            guard let d = deadlineNanos else { return false }
            return DispatchTime.now().uptimeNanoseconds >= d
        }
    }
    private let interruptBox = AudioInterruptBox()
```

## Excerpt ex_request_interrupt

```swift id=ex_request_interrupt
// Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift lines 246-248 @ 8d11f781fe1f2e780e08a024e82fda1a1ee4296d
    public func requestInterrupt(session: SessionID) {
        interruptSlot.request(session: session.epoch)
    }
```

## Fixture fx_audio_server_python

```python id=fx_audio_server_python
# Add to the embedded server.py of Sources/audio-interrupt-tests/main.swift (inside do_GET, new elif branches before the final else).
# The WAV is generated by the server, so D8/D9 need no repo fixture for these routes: 8 kHz mono 16-bit, 20 s, zero samples (320044 bytes).
            elif path.startswith('/paced') or path.startswith('/late-stall'):
                import struct
                pcm = b'\x00\x00' * 8000 * 20
                data = b'RIFF' + struct.pack('<I', 36 + len(pcm)) + b'WAVEfmt ' + struct.pack('<IHHIIHH', 16, 1, 1, 8000, 16000, 2, 16) + b'data' + struct.pack('<I', len(pcm)) + pcm
                self.send_response(200)
                self.send_header('Content-Length', str(len(data)))
                self.end_headers()
                self.wfile.write(data[:65536]); self.wfile.flush()
                if path.startswith('/late-stall'):
                    time.sleep(20)
                else:
                    pos = 65536
                    while pos < len(data):
                        self.wfile.write(data[pos:pos+4096]); self.wfile.flush(); pos += 4096; time.sleep(0.25)
```

## Fixture fx_audio_d8_d9_swift

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]
