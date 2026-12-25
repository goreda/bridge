# implement-audio-selection-wiring-receipt

Project: gorav. Kind: change.
Base: gorav ac632b0278e7cb337b7882f6842d60e152d3e704

Repository: `goreda/gorav`, main, at `ac632b0278e7cb337b7882f6842d60e152d3e704`.

**Plan number: not assigned.** The line this card carries is: "plan number not assigned - the plan could not be read".

**Which landed card this completes.** It completes the audio half of the 8fdefc2a96 admission work: `AdmissionTable.chooseAudioStream`
and `AudioStreamCandidate` decide which stream to bind, `FFmpegSoftwareAudioDecoder` records the decision in
`audioAdmissionFallback`, and nothing reads it. This card makes the decision reach the session, the surface and the diagnostic line.

**The finding, and its scope.** `audioAdmissionFallback` is written and never read: it appears twice in the file that writes it
(`FFmpegSoftwareAudioDecoder.swift:273` declaration, `:517` assignment) and **zero times in
`the product file`**, the only consumer of the decoder in this card's scope. gorav architecture
measured the same absence across the whole tree; the desk could repeat it only for these files and says so. So today, when a file's
default audio stream is not supported, playback silently moves to another stream and the owner is told nothing.

**What the change locks.** Automatic audio selection that binds a stream other than the file's default becomes a typed state the
session surfaces and writes to the diagnostic line, naming the dropped stream and its codec and the stream that replaced it. There
is no silent substitution. An explicit choice by the user never falls back: the gate refuses it typed.

**The owner's sentence**, exactly this shape and no longer if it can be shorter:
`playing a different audio track (aac, stream 4) - the file's default (dts, stream 3) is not supported`
Family first, the facts in parentheses; internal tokens belong in the log, not in the sentence.

**Files and symbols, measured at the base (06:57 +0300).**

| file | what it carries today |
| --- | --- |
| `the product file` (57 lines, sha256 `1b26c4e506...`) | the single `videoOnlyStatus` token at `:22`, and `status` at `:39` whose contract is "non-nil exactly when the leg is not live" |
| `the product file` (1027 lines, sha256 `65149b76...`) | `AudioOpenError` `:159`, `selectedAudioStreamIndex` `:267` written `:559`, `audioAdmissionFallback` `:273` written `:517` |
| `the product file` (2902 lines, sha256 `8786d6a5...`) | local audio-leg open `:1030-1038` with `preferredAudioStreamIndex: audioPreferred` `:1033` and video-only on failure `:1037`; the `audioTrack:` switch `:1293-1308` with `AudioTrackPlan.select` `:1294` and a fresh open at `:1307-1308`; the remote path `:1488-1500`; `publishTrackSurface(videoStreamIndex:audioStreamIndex:)` `:538`; `audioUnavailableStatus` `:319`, `audioStatus` `:322`, `videoOnlyStatus = AudioLegPlan.videoOnlyStatus` `:325`; `seekTrace` `:160` |
| `the product file` (575 lines, sha256 `857b5627...`) | A5a-A5f at `:554-571` |

**The second property, decided.** `AudioLegPlan` gains `fallbackStatus: String?`. Its contract, exactly:
`fallbackStatus` is non-nil exactly when the leg is live AND the automatic selection bound a stream other than the one it would
have played. An explicit user selection of a supported stream is normal success and leaves `fallbackStatus` nil. An explicit
selection of an unsupported stream is refused by the admission gate as a typed refusal, never a fallback.
`status` keeps its contract unchanged: it still means "the leg is not live", and the single-token rule at
`GorAVEmbeddedSession.swift:325` still holds. "There is no audio" and "there is audio, but not the one the file would have played"
are two different facts and must not share one field.

## What the change must do

1. `AudioLegPlan` carries `fallbackStatus: String?` beside `status`, with the dictionary that builds the sentence kept in one copy
   in that value.
2. `FFmpegSoftwareAudioDecoder` fills it from the decision it already records in `audioAdmissionFallback`, and the session reads it
   at both audio-leg opens (local `:1030-1038`, remote `:1488-1500`) and at the `audioTrack:` switch (`:1293-1308`), publishing it
   through `publishTrackSurface` and writing it to the `seekTrace` diagnostic line.
3. An explicit choice never produces a fallback: the gate's typed refusal stays a refusal.

## Acceptance, measured, media-free

Five required behaviours, measured by a seventeen-case witness; four mutants must each go red. The witness is Linux-only, on the
pure value and the decoder-note mapping, with no media and no container. The behaviours:
(i) the selected stream equals the requested one: no status;
(ii) a fallback: `fallbackStatus` names the dropped index and codec and the replacement index and codec;
(iii) an explicit choice: no fallback and no status, the refusal stays at the gate;
(iv) no candidate admitted: no fallback status, the refusal stays a refusal;
(v) a fallback and a video-only state do not overwrite each other: the two fields are independent.

Four mutants, each of which must turn a case red: M1 `fallbackStatus` always nil (kills (ii)); M2 the status reports the requested
stream instead of the bound one (kills (ii)); M3 an explicit choice falls back (kills (iii)); M4 the fallback overwrites the
video-only status (kills (v)).

## What this card does not measure

Candidate collection and the real `aIndex` rebinding need a real multi-track container and FFmpeg: that stays on the desk and the
Mac. The on-screen drawing of the status is not measured here. The Darwin leg-open path keeps its preferred index as it stands.

## How the three layers are separated

A source fact is what the table above states, and both sides can check it. The lab's own run is the five Linux cases in its own box
with Swift 6.0.3, which the lab installs itself. A real-tree module build is the desk's, because the module graph (`GorAVCore`,
`GorAVFFmpegAdapter`, `GorAVEmbeddedShell`) cannot be assembled in a box without the product tree. The desk has already run
`swiftc -parse` on all four pinned files at this base and all four parse clean; that is a syntax fact, not a build.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `ac632b0278e7cb337b7882f6842d60e152d3e704`, the acceptance tests named above, and one LEDGER row.
