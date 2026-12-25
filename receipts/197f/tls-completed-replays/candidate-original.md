# M2-TLS-VERIFIED-PCM-01: authenticated encrypted source into product PCM
state: candidate

```packet-json
{
  "packet_id": "M2-TLS-VERIFIED-PCM-01",
  "writer": "gdb",
  "code_owner": "M2-source product lane",
  "product_repo": "goreda/gorav",
  "product_sha": "a34e2cd96b6825932a196424a17cc62962e910a7",
  "touched_files": [
    {
      "path": "Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift",
      "excerpt_block": "audio"
    },
    {
      "path": "Sources/GorAVFFmpegAdapter/SourceOpenOptions.swift",
      "excerpt_block": "options"
    },
    {
      "path": "Sources/CFFmpeg/shim.h",
      "excerpt_block": "shim"
    }
  ],
  "interface": {
    "signatures": "SourceOpenOptions(... tlsCAFile: String? = nil); gorav_r3_open_input_verified(...ca_file); FFmpegSoftwareAudioDecoder.close(session:)/deinit ordering repair",
    "types": "optional absolute PEM trust-root path; existing typed source-open refusals; no verification-disable field",
    "ownership_lifetime": "attempt storage survives failed native open; successful session slot survives avformat_close_input and copied protocol callbacks; caller owns trust-root file; dictionaries freed on all branches",
    "caller": "Packet HTTPS integration witness into product decoder",
    "callee": "Engine SourceOpenOptions + C dictionary bridge + measured GnuTLS provider"
  },
  "test": {
    "command": "bash kits/m2-source-packets/tls-verified-canonical.sh",
    "expected": "exit0 inventory0/product0; trusted encrypted PCM equals local toEOF; 403 retained; trustedCA/wronghostname, wrongCA, default-selfsigned all rejected; m2-tls-verified-pcm: all pass. ASAN leak not covered and remains separate RED.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift",
      "Sources/GorAVFFmpegAdapter/SourceOpenOptions.swift",
      "Sources/CFFmpeg/shim.h",
      "kits/m2-source-packets/tls-verified-canonical.sh",
      "kits/m2-source-packets/tls-verified-main.swift",
      "kits/m2-source-packets/protocol-inventory.c"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift",
        "block": "audio"
      },
      {
        "path": "Sources/GorAVFFmpegAdapter/SourceOpenOptions.swift",
        "block": "options"
      },
      {
        "path": "Sources/CFFmpeg/shim.h",
        "block": "shim"
      },
      {
        "path": "kits/m2-source-packets/tls-verified-canonical.sh",
        "block": "runner"
      },
      {
        "path": "kits/m2-source-packets/tls-verified-main.swift",
        "block": "harness"
      },
      {
        "path": "kits/m2-source-packets/protocol-inventory.c",
        "block": "inventory"
      }
    ]
  }
}
```

## Scope and remaining RED
Supplied lane execution GREEN; fresh ingest replay still required. Loopback encrypted source, CA and hostname negatives, realPCM equality only. No external-service, Darwin/Metal or leak-free claim. Separate ASAN lifecycle run passes assertions but retains32byte product-closure leak pending attribution/repair. Provider must be the exact measured FFmpeg7.1+dav1d+GnuTLS candidate, never arbitrary systemFFmpeg.

## Decision
DR-M2-TLS-01 chooses provider verification over a newTLSAVIO stack; tls_verify=1 always, optional caller trust roots, no bypass. Close-order repair retains storage through nested protocol teardown.

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=options
import Foundation
import GorAVCore
import CFFmpeg

// R3 (arch-195b): production open options for admitted remote source classes
// (http/https per AdmissionTable) plus URL redaction for every string that can
// reach a log or an error. Credentials and query values never leave this file
// in plaintext form.

/// Per-open transport options for remote (scheme-gated) sources. Local opens
/// ignore this value entirely.
public struct SourceOpenOptions: Equatable, Sendable {
    /// Extra HTTP request headers (e.g. Authorization). Keys and values are
    /// emitted verbatim into the request; they are SECRETS-ADJACENT and are
    /// never included in redactedSummary.
    public var headers: [String: String]
    /// HTTP cookies as name=value pairs.
    public var cookies: [String: String]
    /// 195b-54: optional per-open deadline in seconds, bounding the remote
    /// open + stream-info phase only (streaming reads answer cancellation
    /// instead). nil means no deadline. Must be finite, > 0 and <= 86400.
    /// Optional absolute PEM trust-root path, owned by caller. nil uses system
    /// trust. Verification and hostname matching are always enabled.
    public var tlsCAFile: String?
    public var openDeadlineSeconds: Double?
    public init(headers: [String: String] = [:], cookies: [String: String] = [:], openDeadlineSeconds: Double? = nil, tlsCAFile: String? = nil) {
        self.headers = headers
        self.cookies = cookies
        self.tlsCAFile = tlsCAFile
        self.openDeadlineSeconds = openDeadlineSeconds
    }
    /// Log-safe description: counts and presence only, never keys or values.
    public var redactedSummary: String {
        "headers=\(headers.count) cookies=\(cookies.count) deadline=\(openDeadlineSeconds == nil ? "none" : "armed")"
    }
    /// Monotonic-nanosecond deadline for the interrupt box, from `now`.
    /// Validation bounds the value at 86400 s, so the addition cannot wrap.
    func openDeadlineNanos(from now: DispatchTime = .now()) -> UInt64? {
        guard let seconds = openDeadlineSeconds else { return nil }
        return now.uptimeNanoseconds + UInt64(seconds * 1e9)
    }
}

/// Typed validation failures for remote open options (195b-54).
public enum SourceOpenOptionsError: Error, Equatable, Sendable {
    case headerInjection
    case cookieInjection
    case cookieHeaderConflict
    case deadlineInvalid
    case tlsTrustInvalid
}

extension SourceOpenOptions {
    /// 195b-54: validate a per-open copy BEFORE any network access, mirroring
    /// the transport backstop's rules in goravR3OpenInput so the caller gets
    /// a typed refusal instead of a bare -22 from the C boundary. The
    /// returned value is intended to be captured and held immutable for the
    /// whole open attempt.
    public func validatedForOpen() throws -> SourceOpenOptions {
        let forbidden = CharacterSet(charactersIn: "\r\n\0")
        guard headers.allSatisfy({ !$0.key.isEmpty && !$0.key.contains(":") && $0.key.rangeOfCharacter(from: forbidden) == nil && $0.value.rangeOfCharacter(from: forbidden) == nil }) else {
            throw SourceOpenOptionsError.headerInjection
        }
        guard cookies.allSatisfy({ !$0.key.isEmpty && !$0.key.contains(where: { "=;".contains($0) }) && $0.key.rangeOfCharacter(from: forbidden) == nil && $0.value.rangeOfCharacter(from: forbidden) == nil }) else {
            throw SourceOpenOptionsError.cookieInjection
        }
        if !cookies.isEmpty {
            guard !headers.keys.contains(where: { $0.lowercased() == "cookie" }) else {
                throw SourceOpenOptionsError.cookieHeaderConflict
            }
        }
        if let path = tlsCAFile {
            guard path.hasPrefix("/"), !path.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) else {
                throw SourceOpenOptionsError.tlsTrustInvalid
            }
        }
        if let deadline = openDeadlineSeconds {
            guard deadline.isFinite, deadline > 0, deadline <= 86400 else {
                throw SourceOpenOptionsError.deadlineInvalid
            }
        }
        return self
    }
}

/// Error-safe source label. Never retain URL components: paths and even query
/// keys can contain credentials, including malformed or percent-encoded ones.
public enum URLRedaction {
    public static func redact(_ raw: String) -> String {
        "REDACTED"
    }
}

/// Opens a remote source with the transport options applied. The option
/// dictionary is built, consumed and freed on the C side (AVDictionary is
/// not Swift-importable); this wrapper only joins and passes the strings.
/// Local opens never reach here - callers keep the plain open path.
func goravR3OpenInput(_ ctx: UnsafeMutablePointer<UnsafeMutablePointer<AVFormatContext>?>, url: String, options: SourceOpenOptions) -> Int32 {
    // Refuse CR/LF/NUL injection before C string transport; never log secret values.
    let forbidden = CharacterSet(charactersIn: "\r\n\0")
    guard options.headers.allSatisfy({ !$0.key.isEmpty && !$0.key.contains(":") && $0.key.rangeOfCharacter(from: forbidden) == nil && $0.value.rangeOfCharacter(from: forbidden) == nil }),
          options.cookies.allSatisfy({ !$0.key.isEmpty && !$0.key.contains(where: { "=;".contains($0) }) && $0.key.rangeOfCharacter(from: forbidden) == nil && $0.value.rangeOfCharacter(from: forbidden) == nil }) else { return -22 }
    var lines = options.headers.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }
    // FFmpeg's cookies option expects Set-Cookie response syntax, not a Cookie
    // request field. Serialize the request explicitly, retaining every pair.
    if !options.cookies.isEmpty {
        guard !options.headers.keys.contains(where: { $0.lowercased() == "cookie" }) else { return -22 }
        lines.append("Cookie: " + options.cookies.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: "; "))
    }
    let headers: String? = lines.isEmpty ? nil : lines.joined(separator: "\r\n") + "\r\n"
    let cookies: String? = nil
    func withOpt(_ s: String?, _ body: (UnsafePointer<CChar>?) -> Int32) -> Int32 {
        guard let s else { return body(nil) }
        return s.withCString { body($0) }
    }
    return url.withCString { urlC in
        withOpt(headers) { hC in
            withOpt(cookies) { cC in
                withOpt(options.tlsCAFile) { caC in
                    gorav_r3_open_input_verified(ctx, urlC, hC, cC, caC)
                }
            }
        }
    }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```sh id=runner
#!/usr/bin/env bash
set -u -o pipefail
: "${M2_FF_PREFIX:?exact candidate provider prefix required}"
ff=$(realpath "$M2_FF_PREFIX")
here=kits/m2-source-packets
work=$(mktemp -d)
trap 'rm -f "$work/key.pem" "$work/cert.pem" "$work/wrong-key.pem" "$work/wrong-cert.pem"' EXIT
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$work/key.pem" -out "$work/cert.pem" -days 1 -subj /CN=fixture.invalid -addext 'subjectAltName=IP:127.0.0.1' >/dev/null 2>&1 || exit 2
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$work/wrong-key.pem" -out "$work/wrong-cert.pem" -days 1 -subj /CN=wrong.invalid -addext 'subjectAltName=DNS:wrong.invalid' >/dev/null 2>&1 || exit 2
export M2_TLS_CERT="$work/cert.pem" M2_TLS_KEY="$work/key.pem" M2_TLS_WRONG_CERT="$work/wrong-cert.pem" M2_TLS_WRONG_KEY="$work/wrong-key.pem"
export PKG_CONFIG_PATH="$ff/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
export LD_LIBRARY_PATH="$ff/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
cp "$here/tls-verified-main.swift" Sources/remote-source-tests/main.swift
cc "$here/protocol-inventory.c" -I"$ff/include" -L"$ff/lib" $(pkg-config --static --cflags --libs libavformat libavcodec libavutil) -o "$work/inventory" || exit 2
"$work/inventory"; inventory_rc=$?
mapfile -t flags < <(pkg-config --static --libs libavformat libavcodec libavutil libswscale libswresample | python3 -c 'import shlex,sys; print("\n".join(shlex.split(sys.stdin.read())))')
args=(-Xcc "-I$ff/include")
for flag in "${flags[@]}"; do args+=(-Xlinker "$flag"); done
timeout 300 swift run "${args[@]}" remote-source-tests; product_rc=$?
printf 'M2_TLS_VERIFIED_PCM_RESULT inventory_exit=%s product_open_exit=%s\n' "$inventory_rc" "$product_rc"
[ "$inventory_rc" -eq 0 ] && [ "$product_rc" -eq 0 ]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```c id=inventory
#include <stdio.h>
#include <string.h>
#include <libavformat/avio.h>
#include <libavformat/avformat.h>
int main(void) {
    void *opaque = NULL; const char *p; int h=0,t=0,s=0;
    printf("avformat_version=%u\nconfiguration=%s\n",avformat_version(),avformat_configuration());
    while ((p=avio_enum_protocols(&opaque,0))) {
        printf("input_protocol=%s\n",p);
        h |= !strcmp(p,"http"); t |= !strcmp(p,"tcp"); s |= !strcmp(p,"https");
    }
    printf("provider-required: http=%d tcp=%d https=%d\n",h,t,s);
    return h&&t&&s ? 0 : 1;
}
```

```text id=fixtures1
Pinned fixtures/tone-48k.wav; ephemeral loopback HTTPS servers with exact fixtureCA and deliberately wrong-host certificate. No external service request. Keys generated per run, removed on exit. Supplied measurement176400B/13chunks/FNV94de25bf8548e55d EOFtrue from both encrypted and local paths.
```

