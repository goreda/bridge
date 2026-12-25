# W-gdb-199g-in2tinct-34 - Demux admission rejects negative stream counts
state: OPEN / unclaimed

LIVE-CALLER BOUND: FFmpegSoftwareDecoder.swift line883 calls DemuxerPolicy.evaluate. Exact policy and AdmissionTable/SourceDescriptor declarations compile without provider headers. Negative inventory hardening only: native current loop produces nonnegative counts. No native file failure claimed.
lab: in2tinct

Reject negative counts on every inventory axis, including subtitleStreamCount, before admitting profile. Preserve valid subtitle-bearing input and all current codec/container rules. FFmpegSoftwareDecoder calls evaluate at line883. This is malformed-caller ingress hardening; native current loop produces nonnegative counts, so no current native media failure is claimed. Exact policy/table/descriptor declarations compile without provider headers.

Selected production declarations are extracted verbatim at runtime from the listed complete source. No algorithm rewrite or model is compiled. This is an isolated shipping-helper semantic proof, not the full AppKit module. Native/module integration remains NOT_RUN.

PATH-CONTRACT: top-level fixtures -> Tests/Fixtures; kits -> archive/kits. No directory moves, root-path cleanup, old packet source overlap or product/delivery-ref changes. One production source plus own tests. Test-only changes count0. English only. Missing compiler is77 NOT_RUN. Base for A is isolated S2 b603, not delivery; preserve later BuildID/launch-identity rebase changes. Native/UI/runtime and full provider build NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199g-in2tinct-34",
  "lab": "in2tinct",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "scope": "product",
  "touched_files": [
    {
      "path": "Sources/GorAVNativeProbeKit/DemuxerPolicy.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Reject negative counts on every inventory axis, including subtitleStreamCount, before admitting profile. Preserve valid subtitle-bearing input and all current codec/container rules. FFmpegSoftwareDecoder calls evaluate at line883. This is malformed-caller ingress hardening; native current loop produces nonnegative counts, so no current native media failure is claimed. Exact policy/table/descriptor declarations compile without provider headers.",
    "ownership_lifetime": "Only listed production source and own tests. Coordinator resolves lease claim; no host/shared/ref expansion.",
    "caller": "LIVE-CALLER BOUND: FFmpegSoftwareDecoder.swift line883 calls DemuxerPolicy.evaluate. Exact policy and AdmissionTable/SourceDescriptor declarations compile without provider headers. Negative inventory hardening only: native current loop produces nonnegative counts. No native file failure claimed.",
    "callee": "Sources/GorAVNativeProbeKit/DemuxerPolicy.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199g/W-gdb-199g-in2tinct-34.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1 after successful actual Swift compilation. Acceptance requires production fix and green semantic regression, plus writer edge cases and native module validation."
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199g-in2tinct-34",
    "paths": [
      "Sources/GorAVNativeProbeKit/DemuxerPolicy.swift",
      "Tests/Architecture/199g/W-gdb-199g-in2tinct-34.py",
      "Tests/Architecture/199g/W-gdb-199g-in2tinct-34.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199g/W-gdb-199g-in2tinct-34.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "verbatim-selected-production-declarations",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "compile_exit=0",
    "inline_files": [
      {
        "path": "Sources/GorAVNativeProbeKit/DemuxerPolicy.swift",
        "block": "source1",
        "sha256": "d90229e6fa304ebc56de48c3fe0f798a79d18650ad4f50b838160a490ece2efa",
        "read_only_dependency": false
      },
      {
        "path": "Tests/Architecture/199g/W-gdb-199g-in2tinct-34.py",
        "block": "fixtures1",
        "sha256": "ca73de002a7ea6df0372f590d1eead763fa38702b16e21455076dcf870d2dcae"
      },
      {
        "path": "Tests/Architecture/199g/W-gdb-199g-in2tinct-34.json",
        "block": "fixtures2",
        "sha256": "a235d684fa5e5d07b063c4205de9cfda6b6f0520b6806fbeabcb2ce2a12606a5"
      },
      {
        "path": "Sources/GorAVCore/Boundary.swift",
        "block": "frozen_dependency_0",
        "sha256": "29e29ac1cf6dbb2e4a0552c9016347b2a3a5a4aaacceecda6d1b50b8c58fdfef",
        "read_only_dependency": true,
        "role": "Full original provenance for pinned declaration extraction; not an edit lease or an extra compile input."
      },
      {
        "path": "Sources/GorAVCore/AdmissionTable.swift",
        "block": "frozen_dependency_1",
        "sha256": "ed59ce0f6b3a89fc2290fb5a11ae71f30ded122d99caea68f5962d7c19ab049a",
        "read_only_dependency": true,
        "role": "Full original provenance for pinned declaration extraction; not an edit lease or an extra compile input."
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "85469c8c44eeb872ba42f9f145e31f7c00d7e5b4fcb99256c46232d68f1d31f2",
    "last_5_lines": [
      "",
      "semantic_exit=1",
      "FAIL negative subtitle count refused",
      "PASS positive subtitle count unchanged",
      ""
    ]
  },
  "classification": "LIVE-CALLER BOUND: FFmpegSoftwareDecoder.swift line883 calls DemuxerPolicy.evaluate. Exact policy and AdmissionTable/SourceDescriptor declarations compile without provider headers. Negative inventory hardening only: native current loop produces nonnegative counts. No native file failure claimed."
}
```

```swift id=source1
[product source removed 2026-12-25: 81 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
[product source removed 2026-12-25: 29 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
{
  "source": "Sources/GorAVNativeProbeKit/DemuxerPolicy.swift",
  "markers": [
    "public struct DemuxerPolicy:"
  ],
  "wrapper": "",
  "support": "public struct SourceDescriptor: Equatable, Sendable {\n    public enum Kind: Equatable, Sendable { case local, remote, webTorrent, iptv, ytdl, archiveOrg }\n    public let id: String\n    public let kind: Kind\n    public let seekable: Bool\n    public init(id: String, kind: Kind, seekable: Bool) {\n        self.id = id; self.kind = kind; self.seekable = seekable\n    }\n}\npublic enum AdmissionTable {\n    /// Containers the L3 profile admits at all (adapter side; wav is the\n    /// PCM WAV profile the adapter decodes directly).\n    public static let containers: Set<String> = [\"mov,mp4,m4a,3gp,3g2,mj2\", \"matroska,webm\", \"mpegts\", \"wav\"]\n    /// Containers admitted for the muxed (video + audio sibling) shape.\n    public static let muxedContainers: Set<String> = [\"mov,mp4,m4a,3gp,3g2,mj2\", \"matroska,webm\", \"mpegts\"]\n    /// Containers the decoder-only probe admits. Stricter than the adapter\n    /// set: no wav (the probe is a video probe; wav carries no video stream).\n    public static let probeContainers: Set<String> = [\"mov,mp4,m4a,3gp,3g2,mj2\", \"matroska,webm\", \"mpegts\"]\n    /// M1 software video codecs; unbuilt codecs are refused. HEVC 10-bit\n    /// originals remain preserved; no HDR tone mapping claim. arch-196t\n    /// item 4: + av1, vp9 for the real-media matrix.\n    public static let videoCodecs: Set<String> = [\"mpeg4\", \"h264\", \"hevc\", \"av1\", \"vp9\"]\n    /// Audio codecs admitted as the muxed sibling or the wav profile.\n    /// arch-196t item 4 (2026-11-15): real-media matrix - DTS, AC3, EAC3,\n    /// AAC, Opus, FLAC, TrueHD, MP3, PCM. Admission requires the pinned\n    /// FFmpeg to carry the matching decoder; a missing decoder is a typed\n    /// \"no decoder for admitted codec\" refusal at open, never a guess.\n    /// Non-pcm codecs decode through FFmpegSoftwareAudioDecoder's L3 path and\n    /// are converted to the sink contract (packed s16le stereo 44.1 kHz).\n    public static let audioCodecs: Set<String> = [\"pcm_s16le\", \"aac\", \"dts\", \"ac3\", \"eac3\", \"opus\", \"flac\", \"truehd\", \"mp3\"]\n    /// Codecs that attempt VideoToolbox with the measured software fallback\n    /// (L4, block 168 m2). mpeg4 has no VT hwaccel and av1 stays\n    /// software-by-policy. Off-Darwin the shim refuses and decode proceeds in\n    /// software - receipt-recorded.\n    public static let hardwareAttemptCodecs: Set<String> = [\"h264\", \"hevc\"]\n\n    /// d4 rungs 2-7 (queue 30-35, ladder complete): source classes admitted: local,\n    /// remote, iptv, webTorrent, ytdl and archiveOrg (all but local only behind the\n    /// http/https scheme allowlist below; a webTorrent id is an HTTP(S) URL served\n    /// by the wt_server bridge, a ytdl id is an HTTP(S) URL resolved by the ytdl\n    /// step, an archiveOrg id is an HTTP(S) URL into the archive).\n    /// HLS/.m3u8 and torrent-protocol handling are out of scope: this is a\n    /// source-class admission decision only.\n    public static let admittedSourceKinds: Set<SourceDescriptor.Kind> = [.local, .remote, .iptv, .webTorrent, .ytdl, .archiveOrg]\n    /// Kinds that must also carry an admitted URL scheme.\n    public static let schemeGatedKinds: Set<SourceDescriptor.Kind> = [.remote, .iptv, .webTorrent, .ytdl, .archiveOrg]\n\n    /// d4 rung 3 (queue 31): remote schemes admitted. Scheme-prefix parse only.\n    public static let admittedRemoteSchemes: [String] = [\"http\", \"https\"]\n\n    /// The scheme of a source id (\"http\" for \"HTTP://x\"), lowercased; nil when\n    /// the id carries no \"scheme://\" prefix.\n    public static func remoteScheme(of url: String) -> String? {\n        guard let r = url.range(of: \"://\") else { return nil }\n        let scheme = url[url.startIndex ..< r.lowerBound]\n        guard !scheme.isEmpty else { return nil }\n        return scheme.lowercased()\n    }\n\n    /// Remote URL admission: case-insensitive scheme match against the\n    /// allowlist; nothing else is consulted.\n    public static func isAdmittedRemoteURL(_ url: String) -> Bool {\n        guard let scheme = remoteScheme(of: url) else { return false }\n        return admittedRemoteSchemes.contains(scheme)\n    }\n\n    /// Source-class admission: the single source of truth for the kind axis.\n    public static func isAdmittedSource(kind: SourceDescriptor.Kind) -> Bool {\n        admittedSourceKinds.contains(kind)\n    }\n\n    /// Muxed audio admission from demuxed facts.\n    public static func isAdmittedMuxedAudio(container: String, audioCodec: String) -> Bool {\n        muxedContainers.contains(container) && audioCodecs.contains(audioCodec)\n    }\n\n    /// Whether a session should try to attach VideoToolbox for the codec.\n    /// GORAV_L3_DISABLE_HW=1 forces the software path: the deterministic,\n    /// reproducible arm of the clean-fallback acceptance evidence.\n    public static func shouldAttemptHardware(videoCodec: String,\n                                             environment: [String: String] = ProcessInfo.processInfo.environment) -> Bool {\n        guard hardwareAttemptCodecs.contains(videoCodec) else { return false }\n        if environment[\"GORAV_L3_DISABLE_HW\"] == \"1\" { return false }\n        return true\n    }\n\n    /// P30/W2 (arch-196z E1, arch-197a item 2, arch-197b): whether an attached\n    /// VideoToolbox session keeps VT frames GPU-resident for the zero-copy\n    /// present path (CVPixelBuffer -> CVMetalTextureCache, YUV->RGB in the\n    /// shader BEFORE the colour stage) instead of transferring every frame to\n    /// software (a CPU copy). GORAV_VT_ZEROCOPY=1 arms it; the transfer path\n    /// stays the DEFAULT until the native E1 gate (VTRECEIPT cpuCopies=0\n    /// cpuYUVtoRGB=0 on h264/hevc/hevc10) has passed on the armed tree.\n    /// Inert off-Darwin: no VT-format frame exists there, so an armed\n    /// session's zero-copy receive passes software frames through untouched\n    /// (l4-hwdecode-tests prove the invariance on Linux).\n    public static func shouldArmVTZeroCopy(environment: [String: String] = ProcessInfo.processInfo.environment) -> Bool {\n        if environment[\"GORAV_L3_DISABLE_HW\"] == \"1\" { return false }\n        return environment[\"GORAV_VT_ZEROCOPY\"] == \"1\"\n    }\n}",
  "deps": [],
  "test_source": "import Foundation\nvar failures=0\nfunc check(_ ok:Bool,_ label:String){ print((ok ? \"PASS \":\"FAIL \")+label); if !ok {failures+=1} }\nlet p=DemuxerPolicy()\nif case .reject = p.evaluate(containerName:\"matroska,webm\",videoCodecName:\"h264\",videoStreamCount:1,audioStreamCount:0,otherStreamCount:0,subtitleStreamCount:-1) {check(true,\"negative subtitle count refused\")} else {check(false,\"negative subtitle count refused\")}\nif case .admit = p.evaluate(containerName:\"matroska,webm\",videoCodecName:\"h264\",videoStreamCount:1,audioStreamCount:0,otherStreamCount:0,subtitleStreamCount:1) {check(true,\"positive subtitle count unchanged\")} else {check(false,\"positive subtitle count unchanged\")}\nexit(failures==0 ? 0:1)\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=1
FAIL negative subtitle count refused
PASS positive subtitle count unchanged


```

```swift id=frozen_dependency_0
[product source removed 2026-12-25: 92 lines of product code; BLOCK 2536(a)]
```

```swift id=frozen_dependency_1
[product source removed 2026-12-25: 92 lines of product code; BLOCK 2536(a)]
```

Publication caveat: NONQUALIFIED. Own replay NOT_RUN; supplied starter is Linux source-only RED, not native/full caller execution. Read-only caller bindings independently checked at cf3: ShellFrameSource ledger/bridge; MetalPresenter cue consumer; FFmpegSoftwareDecoder demux policy/lease table. B32 reduced wrapper/provider double and B31/B34 declaration extraction only, no full module claim. B33-35 malformed ingress hardening, not observed runtime incidents. Single production path plus own test, no adoption or runtime closure.
