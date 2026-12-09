# REPORT team2-01: mapping the in2-86 embedded-cue counter onto the product tree

Team 2 lane. Card: packets/dia-20261207-1415/team2-01/TASK.md. No push, nothing applied.
Product base: goreda/gorav main branch, files read 2026-12-09 05:44-05:47 UTC (Package.swift, Sources/GorAVSubtitles/{SubtitleController,SubtitleCue,SubtitleCueOutput,SubtitleCueDelivery,SubtitleSidecarSession,SRTParser,ASSParser,VTTParser}.swift, Sources/GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift, Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift, Sources/GorAVMetalPresenter/core/MetalPresenter.swift, the unlanded G-060 backlog row). Names and file:line only; no product source text on the bridge.

## Headline

The product tree has NO embedded-packet-to-cue path at all. EmbeddedCuePacket.swift / EmbeddedCueDecoder exists nowhere in gorav main (code search hits only the unlanded G-060 backlog row; Package.swift:59 lists the GorAVSubtitles sources and the file is not among them). The in2-86 patch's target file is itself unlanded backlog row G-060a. So (e) is mostly "no counterpart", and (f) decides the shape: on the product's only existing cue source (parsed sidecar documents) identities are already unique; the counter must be built into G-060a's interface when that row lands, not patched onto existing product code.

## (a) Where an embedded packet becomes a cue and gets its CueIdentity

NO product code point exists. Named points checked:

- P1 - packet routing: FFmpegSoftwareDecoder.swift:1126-1155 only COUNTS subtitle streams in the inventory walk (:1133); no AVMEDIA_TYPE_SUBTITLE packet ever leaves the read loop. The tap is unlanded row G-060b (the unlanded G-060 backlog row).
- P2 - decoder: no EmbeddedCuePacket.swift / EmbeddedCueDecoder in the tree (Package.swift:59 source list; code search). Unlanded row G-060a.
- P3 - selection: session subtitle API is sidecar-path only, GorAVEmbeddedSession.swift:633 selectSubtitle(path:slot:). The embedded-track variant is unlanded row G-060c.
- P4 - CueIdentity type: SubtitleController.swift:13-20.
- P5 - the only product site that ASSIGNS a CueIdentity: SubtitleController.activeCueIdentity, SubtitleController.swift:95-99, fed by parsed documents via the slot schedules, never by packets.

## (b) What index and identity each packet gets

NO packet path, so per-packet: n/a. For the product's actual cue producers (parsed documents):

- SRT: the file's own index line - SRTParser.swift:45 (read) and :59 (assigned).
- ASS: running document order - ASSParser.swift:134 (:212 assigns).
- WebVTT: running document order - VTTParser.swift:202.
- Identity = (trackContentID, cue.index), SubtitleController.swift:95-98.

Does the product wrap each packet in a one-cue document like the lab file? NO - no packet wrapping exists anywhere in the product; that wrapping is the lab's G-060a draft only.

## (c) Decoder/session object lifecycle

No EmbeddedCueDecoder counterpart exists, so the question lands on the nearest live objects:

- P1 SubtitleController: owned by SubtitleSidecarSession (SubtitleSidecarSession.swift:23). A NEW controller is installed on source replace (:47) and on close (:134). It is NOT recreated on seek: seekBegan (:127-130) only invalidates loads, bumps the producer generation and clears filmTime. Identity is seek-stable by design (the type's own header comment, SubtitleController.swift:3-6).
- P2 SubtitleCueProducer: SubtitleSidecarSession.swift:25, created once in init (:39); one per sidecar session.
- P3 SubtitleSidecarSession: created by GorAVEmbeddedSession at GorAVEmbeddedSession.swift:932 and :1345 (per session open). A new track enters through replaceSource (SubtitleSidecarSession.swift:45-63), which installs a fresh controller; a track change is therefore a new identity space even without a new session.

Is the in2-86 judgment (counter on the instance, NOT reset on seek) the same thing in the product? YES - it matches the product's existing rule: seeks bump only the delivery GENERATION (seekBegan :127-130 -> producer.advance via :142 -> SubtitleCueDelivery.swift:37-41) and never touch the identity space. Provided the future decoder instance's lifetime equals the loaded track's lifetime (new track = new trackContentID anyway), "counter on the instance, no reset on seek" is exactly the product's semantics.

## (d) Consumer keyed on the identity; late disappear for an earlier cue (in2-84 rows 06, 09)

- P1 SubtitleCueConsumer, SubtitleCueDelivery.swift:58-89. Held by the presenter at MetalPresenter.swift:293, created per session at :426-429, fed by consumeSubtitleCues (:431-434) from the session's emit closure (GorAVEmbeddedSession.swift:932-934 and :1345-1347).
- On a late .disappeared: the slot is cleared ONLY when the active cue's identity EQUALS the event's identity (SubtitleCueDelivery.swift:81-83; documented intent :55-57). A stale disappear carrying a DIFFERENT identity is ignored.
- Additional fence: batches from an older generation are rejected outright (SubtitleCueDelivery.swift:72-73) - this is in2-84 row 11 covered.
- Consequence: rows 06/09 can only go wrong when identities COLLIDE. On today's product path (parsed documents, distinct indices) they cannot occur. They are exactly the failure the unlanded G-060a file would introduce with its fixed index 1 - so the counter belongs in G-060a before it lands.

## (e) Hunk-by-hunk mapping of in2-86 FIXES.diff

- Hunk 1 (cues(payload:pts:duration:index:) signature; SubtitleCue(index: index, ...)): NO counterpart. The target file is unlanded (G-060a, the unlanded G-060 backlog row); the row's pinned interface is the PRE-patch signature cues(payload:pts:duration:). The identity-construction concept maps to SubtitleController.swift:95-98 (the only product CueIdentity assignment), which is document-fed, not packet-fed.
- Hunk 2 (identityCounter property, decode(), resetIdentityCounter()): NO counterpart. No decoder instance exists to carry a counter. The product rule the counter must follow is the seekBegan pattern at SubtitleSidecarSession.swift:127-130: a seek never resets identity state.
- Process note, not a hunk: if the owner approves in2-86, G-060a's backlog interface line should be updated to the patched signature at land time.

## (f) Does the product already give unique identities?

YES for the only cue source that exists today (parsed sidecar documents: SRT file indices, ASS/VTT document order; consistent with in2-84 file-26 through SubtitleCueOutput). For embedded packets there is no product path, so there is nothing to patch in place. The lab finding applies to the UNLANDED G-060a file: if that row ever lands with the lab's always-1 identity, it would introduce the in2-84 06/09 collisions against a consumer (SubtitleCueDelivery.swift:81-83) that is otherwise already correct. Recommendation the card's format supports: the in2-86 counter is a requirement FOR G-060a's landing interface, not a patch to current product code.

## NOT_RUN / not checked

Darwin builds and presenter behavior on Mac; any session code outside the files listed above; whether G-060a/b/c have landed after the read window (branch ref main, not a pinned sha - the parent can pin the tip at delivery time).
