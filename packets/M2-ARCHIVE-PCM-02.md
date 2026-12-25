# M2-ARCHIVE-PCM-02: discriminating metadata faults and independent PCM anchor
state: candidate

```packet-json
{
  "packet_id": "M2-ARCHIVE-PCM-02",
  "writer": "gdb",
  "code_owner": "M2-source product lane",
  "product_repo": "goreda/gorav",
  "product_sha": "a34e2cd96b6825932a196424a17cc62962e910a7",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ArchiveItemSource.swift",
      "excerpt_block": "candidate"
    }
  ],
  "interface": {
    "signatures": "ArchiveItemSource.downloadURL(metadata:identifier:filename:base:) throws -> URL; ArchiveMetadataFetch.start(identifier:base:timeout:cap:completion:) throws -> ArchiveMetadataFetch; cancel()",
    "types": "ArchiveItemSourceError typed metadata/file/cap/HTTP refusals; bounded Data metadata; exact caller-selected filename",
    "ownership_lifetime": "Operation retains URLSession until completion; serial delegate; task publication/cancel snapshot/completion nil are NSLock guarded; caller owns handle. PCM anchor generated independently of any decoder.",
    "caller": "Packet archive-main integration witness; future source coordinator consumes explicit result",
    "callee": "Proposed GorAVPlaybackCore ArchiveItemSource plus actual FFmpegSoftwareAudioDecoder"
  },
  "test": {
    "command": "bash kits/m2-source-packets/archive-v2-canonical.sh",
    "expected": "exit0; exact typed metadata/file/HTTP refusals; cancelled URLError before1s with8s timeout; content-length and length-omitted running-cap refusals; wrong-item URL404; remote fullPCM equals independently packed integer-sample rawPCM and local decode. m2-archive-pcm-v2: all pass. Controlled fixture only.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/GorAVPlaybackCore/ArchiveItemSource.swift",
      "kits/m2-source-packets/archive-v2-canonical.sh",
      "kits/m2-source-packets/archive-main-v2.swift",
      "kits/m2-source-packets/generate-archive-anchor.py"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ArchiveItemSource.swift",
        "block": "candidate"
      },
      {
        "path": "kits/m2-source-packets/archive-v2-canonical.sh",
        "block": "runner"
      },
      {
        "path": "kits/m2-source-packets/archive-main-v2.swift",
        "block": "harness"
      },
      {
        "path": "kits/m2-source-packets/generate-archive-anchor.py",
        "block": "generator"
      }
    ]
  }
}
```

## Scope and decision
Supersedes fixture coverage claims ofM2-ARCHIVE-PCM-01, not its historical receipt. Proposed portable source now locks external task access and normalizes invalidJSON to exact badMetadata. Original8MiB response bound and exact callerfilename policy retained. Independent deterministic44100Hz stereo packed samples are the PCM oracle, no FFmpeg generator/decoder/resampler supplies expectedbytes. Actual service/nativeUI/coordinator wiring remain separate owned outcomes. Fresh lane/ingest replay needed; no manufactured proof.

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```sh id=runner
#!/usr/bin/env bash
set -u -o pipefail
: "${M2_FF_PREFIX:?exact provider prefix required}"
ff=$(realpath "$M2_FF_PREFIX")
export PKG_CONFIG_PATH="$ff/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
export LD_LIBRARY_PATH="$ff/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
python3 kits/m2-source-packets/generate-archive-anchor.py || exit 2
sha256sum fixtures/anchor44100.wav fixtures/archive-anchor.pcm
cp kits/m2-source-packets/archive-main-v2.swift Sources/remote-source-tests/main.swift
mapfile -t flags < <(pkg-config --static --libs libavformat libavcodec libavutil libswscale libswresample | python3 -c 'import shlex,sys; print("\n".join(shlex.split(sys.stdin.read())))')
args=(-Xcc "-I$ff/include")
for flag in "${flags[@]}"; do args+=(-Xlinker "$flag"); done
timeout 300 swift run "${args[@]}" remote-source-tests
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=generator
#!/usr/bin/env python3
# Independent PCM oracle: integer stereo samples packed directly, no decoder,
# resampler, FFmpeg, network input or floating-point signal generator involved.
import pathlib,struct,wave,hashlib
root=pathlib.Path('fixtures');root.mkdir(exist_ok=True)
raw=b''.join(struct.pack('<hh', ((i*97)%60001)-30000, -(((i*97)%60001)-30000)) for i in range(44100))
(root/'archive-anchor.pcm').write_bytes(raw)
with wave.open(str(root/'anchor44100.wav'),'wb') as output:
    output.setnchannels(2);output.setsampwidth(2);output.setframerate(44100);output.writeframes(raw)
for name in ('anchor44100.wav','archive-anchor.pcm'):
    data=(root/name).read_bytes();print('ARCHIVE_ORACLE',name,len(data),hashlib.sha256(data).hexdigest())
```

```text id=fixtures1
Generated anchor44100.wav/rawPCM from integer stereo sample formula. Unknown-length8KiB response crosses4096-byte limit after receive; cancellation has exact URLError and1s elapsed bound against8s requesttimeout; wrongitem path404 distinguishes routing.
```
