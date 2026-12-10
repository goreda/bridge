# Export request 2026-12-10: gorav playback and render surface, one round

Desk request, single export, single round. Nothing is asked for twice.

Tree: `goreda/gorav` at main tip `5cb5d9a27a095a4215bed7be640254c5dc655c81`. The desk read `Package.swift` at that SHA (34.011 bytes) to resolve every target path below; the paths are from the GitHub code search index at the same tip, so the file counts are a measurement, not a guess.

Already in the desk's hands from the subtitle read, do not re-send: `Package.swift`, the ten files of `Sources/GorAVSubtitles/`, the five files of `Sources/subtitle-tests/`, `Sources/GorAVPlaybackCore/EmbeddedVolumeState.swift` and `Sources/embedded-volume-tests/main.swift`.

## What to export

1. `Sources/GorAVPlaybackCore/` recursively: 99 `.swift` files (one of them, `EmbeddedVolumeState.swift`, is already in hand; sending it again is harmless).
2. `Sources/GorAVMacShell/` recursively: 8 files.
3. `Sources/GorAVMetalPresenter/` recursively: 20 files.
4. `Sources/GorAVCore/` recursively: 22 files.
5. `Sources/GorAVEmbeddedShell/` recursively: 2 files (`GorAVEmbeddedSession.swift`, `StereoLookNativeBridge.swift`).
6. These test target directories, whole directory each:
   - `Sources/render-graph-tests/` (1 file: `main.swift`)
   - `Sources/color-stage-tests/` (1 file: `main.swift`)
   - `Sources/crop-tests/` (1 file: `main.swift`)
   - `Sources/seek-landing-tests/` (1 file: `main.swift`)
   - `Sources/timing-ledger-tests/` (3 files: `ClockScenarioReplay.swift`, `SPSCTests.swift`, `TimingLedgerTests.swift`)
   - `Sources/chapter-menu-tests/` (1 file: `main.swift`)
   - `Sources/hud-state-tests/` (1 file: `main.swift`)
   - `Sources/controlbus-tests/` (1 file: `main.swift`)
   - `Sources/hosttransform-tests/` (1 file: `main.swift`)
   - `Sources/uniform-packing-tests/` (1 file: `main.swift`)
   - `Sources/track-surface-tests/` (the desk could not enumerate this one before the GitHub search rate limit; send the whole directory)
   - `Sources/core-seek-tests/` (the desk could not enumerate this one before the GitHub search rate limit; send the whole directory)
   - `Sources/keypress-tests/` (the desk could not enumerate this one before the GitHub search rate limit; send the whole directory)
   - `Sources/chrome-state-tests/` (the desk could not enumerate this one before the GitHub search rate limit; send the whole directory)
   - `Sources/live-control-tests/` (the desk could not enumerate this one before the GitHub search rate limit; send the whole directory)
   - `Sources/timepos-tests/` (the desk could not enumerate this one before the GitHub search rate limit; send the whole directory)

Source files asked for: 151 under `Sources/`, plus the test directories above. The test directories are there so a card can name a target that exists and the desk can read the shape of the test it asks for; without them a card invents a target name.

## Why this slice

The subtitle side is read out: nine cards are open there and the tenth card from that tree would have been a second card on one parse path, one file or one seam. The playback and render side has never been read. `SubtitleSchedule` and the sidecar session are called from `RenderGraph` and `PlaybackCore`, so the callerless rows in `docs/gorav/callerless-triage-desk.tsv` cannot be closed without these files either.

## Shape of the export

- One tarball, `gorav-export-20261210.tar.gz`, plus a `SHA256SUMS` file covering every member and a `TIP.txt` holding the tip SHA above.
- No file outside the paths listed here, and no build products, no `.build/`, no `archive/`.
- The tarball's own sha256 pasted with the delivery, so the desk can compare it with the entry on the page before it reads anything.

## What the desk will do with it

Cut the ninth in2 card and the next refill from real defects with a call site, verified symbol by symbol against this tree and no other. Any symbol that is not in this tree is written NOT_RUN with the tree named, never as a finding.

## Full path list, `Sources/GorAVPlaybackCore/`

- `Sources/GorAVPlaybackCore/ArchiveItemSource.swift`
- `Sources/GorAVPlaybackCore/AudioOutputDeviceTransaction.swift`
- `Sources/GorAVPlaybackCore/AudioTrackPlan.swift`
- `Sources/GorAVPlaybackCore/CacheAccounting.swift`
- `Sources/GorAVPlaybackCore/CacheParity/CachePolicyConsumption.swift`
- `Sources/GorAVPlaybackCore/CacheParity/CacheTuningPolicy.swift`
- `Sources/GorAVPlaybackCore/CacheParity/HLSCacheBudget.swift`
- `Sources/GorAVPlaybackCore/CaptureStats/CaptureHUDFeed.swift`
- `Sources/GorAVPlaybackCore/CaptureStats/CaptureHeatReport.swift`
- `Sources/GorAVPlaybackCore/CaptureStats/CaptureStats.swift`
- `Sources/GorAVPlaybackCore/CaptureStats/HeatComparison.swift`
- `Sources/GorAVPlaybackCore/CaptureStats/HeatProducer.swift`
- `Sources/GorAVPlaybackCore/CaptureStats/HeatTrialCapture.swift`
- `Sources/GorAVPlaybackCore/CaptureStats/PlatformHeatSources.swift`
- `Sources/GorAVPlaybackCore/ChapterMenuStep.swift`
- `Sources/GorAVPlaybackCore/ChapterNavigation.swift`
- `Sources/GorAVPlaybackCore/ChromeStateModel.swift`
- `Sources/GorAVPlaybackCore/ColorMathTests.swift`
- `Sources/GorAVPlaybackCore/ColorStage.swift`
- `Sources/GorAVPlaybackCore/ControlBus.swift`
- `Sources/GorAVPlaybackCore/CoreSeekDriver.swift`
- `Sources/GorAVPlaybackCore/CropStage.swift`
- `Sources/GorAVPlaybackCore/DecodeHeartbeat.swift`
- `Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift`
- `Sources/GorAVPlaybackCore/DecodedFrameTap.swift`
- `Sources/GorAVPlaybackCore/DeltaEITP.swift`
- `Sources/GorAVPlaybackCore/EmbeddedVolumeState.swift`
- `Sources/GorAVPlaybackCore/ExactElapsed.swift`
- `Sources/GorAVPlaybackCore/FrameLeaseStore.swift`
- `Sources/GorAVPlaybackCore/FrameUniformABI.swift`
- `Sources/GorAVPlaybackCore/GamutMap2020to709.swift`
- `Sources/GorAVPlaybackCore/HLSVODSource.swift`
- `Sources/GorAVPlaybackCore/HUDStateModel.swift`
- `Sources/GorAVPlaybackCore/HostTransform.swift`
- `Sources/GorAVPlaybackCore/LabColorCurves.swift`
- `Sources/GorAVPlaybackCore/LabCropEngine.swift`
- `Sources/GorAVPlaybackCore/LabHLSPlaylist.swift`
- `Sources/GorAVPlaybackCore/LabMarginOracle.swift`
- `Sources/GorAVPlaybackCore/LabMusicMode.swift`
- `Sources/GorAVPlaybackCore/LabPGSDecoder.swift`
- `Sources/GorAVPlaybackCore/LabPTSDuration.swift`
- `Sources/GorAVPlaybackCore/LabStereoMetaFeed.swift`
- `Sources/GorAVPlaybackCore/LabStereoResolver.swift`
- `Sources/GorAVPlaybackCore/LabVobSubDecoder.swift`
- `Sources/GorAVPlaybackCore/LabYtdlpAdapter.swift`
- `Sources/GorAVPlaybackCore/Lane0Contract.swift`
- `Sources/GorAVPlaybackCore/LifetimeRegistry.swift`
- `Sources/GorAVPlaybackCore/LiveControlActuator.swift`
- `Sources/GorAVPlaybackCore/LookParameters.swift`
- `Sources/GorAVPlaybackCore/MPVDefaultKeymap.swift`
- `Sources/GorAVPlaybackCore/MenuCapabilityPolicy.swift`
- `Sources/GorAVPlaybackCore/MinimizeRoutePlanner.swift`
- `Sources/GorAVPlaybackCore/MobiusToneCurve.swift`
- `Sources/GorAVPlaybackCore/NodeSourcePreparation.swift`
- `Sources/GorAVPlaybackCore/ObservationSurface.swift`
- `Sources/GorAVPlaybackCore/OpenIntentClassification.swift`
- `Sources/GorAVPlaybackCore/OpenIntentDispatch.swift`
- `Sources/GorAVPlaybackCore/PCMOutputBoost.swift`
- `Sources/GorAVPlaybackCore/PhotonAdmission.swift`
- `Sources/GorAVPlaybackCore/PhotonAdmissionP22Binding.swift`
- `Sources/GorAVPlaybackCore/PhotonGrainClock.swift`
- `Sources/GorAVPlaybackCore/PhotonGrainRuntime.swift`
- `Sources/GorAVPlaybackCore/PhotonMeasurementP22.swift`
- `Sources/GorAVPlaybackCore/PhotonParameterPublisher.swift`
- `Sources/GorAVPlaybackCore/PhotonPresenterProducer.swift`
- `Sources/GorAVPlaybackCore/PhotonSceneFeed.swift`
- `Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift`
- `Sources/GorAVPlaybackCore/PhotonSharpShaderGenerator.swift`
- `Sources/GorAVPlaybackCore/PhotonSourceMeasurement.swift`
- `Sources/GorAVPlaybackCore/PhotonV4Model.swift`
- `Sources/GorAVPlaybackCore/PlayArguments.swift`
- `Sources/GorAVPlaybackCore/PlaybackCore.swift`
- `Sources/GorAVPlaybackCore/PlayerControlPlane.swift`
- `Sources/GorAVPlaybackCore/PlayheadObservers.swift`
- `Sources/GorAVPlaybackCore/PlayheadPosition.swift`
- `Sources/GorAVPlaybackCore/PreparedAdoption.swift`
- `Sources/GorAVPlaybackCore/PreparedShotSession.swift`
- `Sources/GorAVPlaybackCore/PreparedVideoFrameSource.swift`
- `Sources/GorAVPlaybackCore/ReadinessAnchorSession.swift`
- `Sources/GorAVPlaybackCore/RenderGraph.swift`
- `Sources/GorAVPlaybackCore/SPSC.swift`
- `Sources/GorAVPlaybackCore/SeekLandingStateMachine.swift`
- `Sources/GorAVPlaybackCore/SeekLegDriver.swift`
- `Sources/GorAVPlaybackCore/SeekTagAdapter.swift`
- `Sources/GorAVPlaybackCore/ShellSeekBridge.swift`
- `Sources/GorAVPlaybackCore/StageGeometry.swift`
- `Sources/GorAVPlaybackCore/StereoLookDistanceTrace.swift`
- `Sources/GorAVPlaybackCore/StereoLookFramePayload.swift`
- `Sources/GorAVPlaybackCore/StereoLookProducer.swift`
- `Sources/GorAVPlaybackCore/StereoLookStageAdapter.swift`
- `Sources/GorAVPlaybackCore/StereoLookStageSource.swift`
- `Sources/GorAVPlaybackCore/StereoLookStageSubmission.swift`
- `Sources/GorAVPlaybackCore/TapCropDetector.swift`
- `Sources/GorAVPlaybackCore/TimingLedger.swift`
- `Sources/GorAVPlaybackCore/TrackSurface.swift`
- `Sources/GorAVPlaybackCore/TransferFunctions.swift`
- `Sources/GorAVPlaybackCore/UniformPacking.swift`
- `Sources/GorAVPlaybackCore/WindowModePlan.swift`
- `Sources/GorAVPlaybackCore/YtdlpProcessSource.swift`

## Full path list, `Sources/GorAVMacShell/`

- `Sources/GorAVMacShell/AudioUnitSink.swift`
- `Sources/GorAVMacShell/CoreAudioOutputInventory.swift`
- `Sources/GorAVMacShell/DisplaySink.swift`
- `Sources/GorAVMacShell/FrameTap.swift`
- `Sources/GorAVMacShell/ShellClock.swift`
- `Sources/GorAVMacShell/ShellFrameSource.swift`
- `Sources/GorAVMacShell/TappedFrameLuma.swift`
- `Sources/GorAVMacShell/WindowModeController.swift`

## Full path list, `Sources/GorAVMetalPresenter/`

- `Sources/GorAVMetalPresenter/cli/MetalCheck.swift`
- `Sources/GorAVMetalPresenter/core/AspectFit.swift`
- `Sources/GorAVMetalPresenter/core/CVPixelBufferTap.swift`
- `Sources/GorAVMetalPresenter/core/HDRSurfaceState.swift`
- `Sources/GorAVMetalPresenter/core/MetalPresenter.swift`
- `Sources/GorAVMetalPresenter/core/MetalPresenterTelemetry.swift`
- `Sources/GorAVMetalPresenter/core/MetalRenderer.swift`
- `Sources/GorAVMetalPresenter/core/PhotonExportReadbackBinding.swift`
- `Sources/GorAVMetalPresenter/core/PhotonMeasurementShader.swift`
- `Sources/GorAVMetalPresenter/core/PhotonMetalEffects.swift`
- `Sources/GorAVMetalPresenter/core/PhotonP22ApplyShader.swift`
- `Sources/GorAVMetalPresenter/core/PhotonP22UpdateConsumer.swift`
- `Sources/GorAVMetalPresenter/core/PhotonSourceMeasurementStage.swift`
- `Sources/GorAVMetalPresenter/core/PhotonWorkingGraph.swift`
- `Sources/GorAVMetalPresenter/core/RendererTargetSize.swift`
- `Sources/GorAVMetalPresenter/core/StagePass.swift`
- `Sources/GorAVMetalPresenter/core/StereoLookPresenterBinding.swift`
- `Sources/GorAVMetalPresenter/core/StereoProjectionPass.swift`
- `Sources/GorAVMetalPresenter/core/SurfaceContract.swift`
- `Sources/GorAVMetalPresenter/core/VTTextureCacheFlushPolicy.swift`

## Full path list, `Sources/GorAVCore/`

- `Sources/GorAVCore/AdmissionTable.swift`
- `Sources/GorAVCore/Boundary.swift`
- `Sources/GorAVCore/DecodePathCounter.swift`
- `Sources/GorAVCore/DecoderInventory.swift`
- `Sources/GorAVCore/GorAVLogLines.swift`
- `Sources/GorAVCore/GorAVLogSink.swift`
- `Sources/GorAVCore/LabSwrConverter.swift`
- `Sources/GorAVCore/NativeFrameOwnership.swift`
- `Sources/GorAVCore/OffscreenExportPolicy.swift`
- `Sources/GorAVCore/OpenURLRouter.swift`
- `Sources/GorAVCore/PhotonExportReadback.swift`
- `Sources/GorAVCore/PhotonExportReadbackCore.swift`
- `Sources/GorAVCore/PresentSampler.swift`
- `Sources/GorAVCore/SeekTarget.swift`
- `Sources/GorAVCore/SourceFrame.swift`
- `Sources/GorAVCore/SourceSession.swift`
- `Sources/GorAVCore/SpmetaFieldObs.swift`
- `Sources/GorAVCore/StereoSideDataMap.swift`
- `Sources/GorAVCore/StereoStreamMetadataBridge.swift`
- `Sources/GorAVCore/StereoStreamMetadataTransport.swift`
- `Sources/GorAVCore/VTFramePayload.swift`
- `Sources/GorAVCore/YUV420Converter.swift`
