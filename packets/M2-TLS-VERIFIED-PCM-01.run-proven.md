# Receipt qualification
Own lane-c replay, not Ops binary execution. Standalone recipe and non-dav1d provider deviations below override original candidate prose. No ASAN closure. Original packet writer fields are metadata only.

# M2-TLS-VERIFIED-PCM-01: authenticated encrypted source into product PCM
state: run-proven scoped replay variant, not as-written canonical runner

```packet-json
[product source removed 2026-12-25: 136 lines of product code; BLOCK 2536(a)]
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


```text id=actual_run_log
PASS U1 userinfo redacted
PASS U2 query values and keys redacted
PASS U3 fragment and path redacted
PASS U4 local path not exposed
PASS U6 malformed credential redacted
PASS U7 encoded credential redacted
PASS U5 summary counts only
PASS S0 server started on 127.0.0.1:44193
[https @ 0x7fa7840059c0] HTTP error 403 Forbidden
PASS S1 remote open without credentials is refused by the server
redirect-remote: pcm_s16le 48000Hz x2 bytes=176400 chunks=13 eof=true fnv=94de25bf8548e55d
reference-local: pcm_s16le 48000Hz x2 bytes=176400 chunks=13 eof=true fnv=94de25bf8548e55d
PASS redirect chain actual decoded PCM equals local product decode
PASS S2b header newline injection refused
[tcp @ 0x7fa78400df00] Connection to tcp://127.0.0.1:1 failed: Connection refused
PASS S3 error redacts userinfo and query
PASS S4 non-admitted scheme refused
[tls @ 0x7fa78401c500] The certificate's owner does not match hostname 127.0.0.1
PASS TLS trusted chain but wrong hostname rejected
[tls @ 0x7fa77c005bc0] Peer certificate failed verification
PASS TLS wrong CA rejects encrypted source
[tls @ 0x7fa77c005fc0] Peer certificate failed verification
PASS TLS default trust rejects self-signed fixture
m2-tls-verified-pcm: all pass
```
