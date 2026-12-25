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
[product source removed 2026-12-25: 119 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```sh id=runner
[product source removed 2026-12-25: 21 lines of product code; BLOCK 2536(a)]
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

