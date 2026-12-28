BASE a1b15f6a3f5b35316a14e3441c43974c7c75171d

This base is **goreda/gorav main at a1b15f6a3**. It is NOT the lab delivery tree and not the instinct
delivery archive. Every byte under files/ was read from that commit.

## The runner both cards extend

`Sources/e1-headless-tests/` - the headless runner that is actually on this base. The two targets named in the
cut instruction, `play-headless-tests` and `playback-gate-tests`, are not on main and not in this repository's
history; they exist only in a cut batch that has not landed. Nothing here refers to them.

Its main.swift imports, directly: Foundation, Dispatch, BridgeDemux, AudioMasterScheduler, CFFmpeg, GorAVCore,
GorAVPlaybackCore, GorAVLab, GorAVFFmpegAdapter.

## Two edit points, so the returns cannot overlap

- **1ns** adds `Sources/e1-headless-tests/StallCases.swift` and its own synthetic sink file. It does not edit
  `main.swift`.
- **in2** adds `Sources/e1-headless-tests/SeekCases.swift`. It does not edit `main.swift` either.
- `Package.swift` registration lines are the **desk's**, added at landing. Neither lab touches `Package.swift`.

## Fixture

`archive/fixtures/seekcheck-src.mp4` - 67,344 B, a real MP4 (`ftypisom`). There is no generator script for it at
this base, so the bytes are in the packet rather than a recipe.

## What is in the packet, and what is named only

In the packet: the whole runner directory, `Package.swift`, the fixture, and the two module directories the
runner leans on for playback - `Sources/GorAVPlaybackCore/` and `Sources/GorAVFFmpegAdapter/`.

Named only, because the runner imports them and they are not the card's subject: `Sources/BridgeDemux/`,
`Sources/AudioMasterScheduler/`, `Sources/CFFmpeg/`, `Sources/GorAVCore/`, `Sources/GorAVLab/`.

## Files, with sha256 at the base

| path | bytes | sha256 |
|---|---|---|
| `Package.swift` | 55674 | `fad638fa4a8bc3fb32df5a79e947bcae9c6116fb25a7dc9001c1c8128e7cf2a8` |
| `Sources/GorAVFFmpegAdapter/ActiveTransportSnapshot.swift` | 2103 | `5f0ea2a183c96dad7d224199ebde579d934af2984ff1a237c55ebad87f7c0109` |
| `Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift` | 75446 | `0156456cd8936ad8ea94b9b6e05c21d7d74f53816bee13ebbeca218bce3fd2ac` |
| `Sources/GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift` | 196749 | `225c2cb8c8d69183900cf9bea79aab495fdbe6141c7ec5efc63f1cbaaa10b981` |
| `Sources/GorAVFFmpegAdapter/FrameObservation.swift` | 2522 | `be334edb495a9558371d20bde9b301a35071bb43c1e2521dcc0ce5791ff3fa8b` |
| `Sources/GorAVFFmpegAdapter/L3AVCoordinator.swift` | 5100 | `c3172758f299856929884966ea42d147a1a46cf7ab1e50c2e831b3980814932a` |
| `Sources/GorAVFFmpegAdapter/L3Admission.swift` | 1638 | `a99be5ffe4480da5ebdf1565c4baf65038fc35c90f7fe5dcf46b93efb107f2b6` |
| `Sources/GorAVFFmpegAdapter/L3HardwareDecode.swift` | 20230 | `557cd1b70b8e2ee022372f13aa3cc2549654a215a6b92221f128ac9fd89bb8db` |
| `Sources/GorAVFFmpegAdapter/L3PixelConvert.swift` | 1976 | `876b5df7e1fe8038002f16fc6280440c26f87495046d4873180801e91f6ca7dd` |
| `Sources/GorAVFFmpegAdapter/L3SampleConvert.swift` | 6081 | `15250acf14ee91f8c7528ec08c5f20bb18d3833c277c9b7986c71601a63a6ca7` |
| `Sources/GorAVFFmpegAdapter/MediaInventory.swift` | 13736 | `6fb6537e778266c44f49f0da3a9da3688f49af4fb5786fc4a8e85577c50ae3b3` |
| `Sources/GorAVFFmpegAdapter/SnapshotAVIOOwner.swift` | 5175 | `5d4e8a9173d67ab9a75d3640c30fab0750a4c92d4cb571927d941cbddcc88e8a` |
| `Sources/GorAVFFmpegAdapter/SnapshotInput.swift` | 12868 | `60e41cf930269db9cb5ff6f09e0213befa027f496606064ebc3b2bfb3d7e43ab` |
| `Sources/GorAVFFmpegAdapter/SourceOpenOptions.swift` | 6599 | `59302203659c7f3b54378fbf4e6ded8a3931253e3e45865bf390c6076e44c9c2` |
| `Sources/GorAVFFmpegAdapter/StreamPayloadMeasure.swift` | 7621 | `a53dba29a71cca00b932905e7163fdc55f86fc1d4741341d0d2639cac41cbac5` |
| `Sources/GorAVFFmpegAdapter/VTHardwareFrameProducer.swift` | 10731 | `a8cc6724ef3c429d94231110361b2eae494a6a0965bbfc8ee8d9a069e881cf28` |
| `Sources/GorAVPlaybackCore/AudioOutputDeviceTransaction.swift` | 7077 | `2056f0ccc1e65532d7db1954a51f421904800309e9ba5824ff2dc66d8148be33` |
| `Sources/GorAVPlaybackCore/AudioTrackPlan.swift` | 8210 | `e8e1e1603d05a1d70400b655365001462b43e865bc25bf0b9723dc528f09cbba` |
| `Sources/GorAVPlaybackCore/CaptureStats/CaptureHUDFeed.swift` | 1717 | `b1d98d2c795fb26a89bd35267003e3837895c927b1f931e9503d2b3e788bc5a4` |
| `Sources/GorAVPlaybackCore/CaptureStats/CaptureHeatReport.swift` | 3180 | `75aeeb18c0f61e9f62a11b57ab1437e95e3aa41d3b5783d982012a684700a806` |
| `Sources/GorAVPlaybackCore/CaptureStats/CaptureStats.swift` | 3269 | `5c3137980915d12e301e46b6897ea21a965e015187a282582354e53e65364ecc` |
| `Sources/GorAVPlaybackCore/CaptureStats/HeatComparison.swift` | 4236 | `2bafabeaec770520c8c8e5e416a976d3866cbab19681214cccd9279b6305755b` |
| `Sources/GorAVPlaybackCore/CaptureStats/HeatProducer.swift` | 5665 | `356bdce98976eb99c5e486af10cd36497132dc0a9717877d67a56c64b60fbdc6` |
| `Sources/GorAVPlaybackCore/CaptureStats/HeatTrialCapture.swift` | 4440 | `f890d66c26eef499c3ec4ef5d553f95dda6fb68e52ef3e6bc1107a286d31bbd6` |
| `Sources/GorAVPlaybackCore/CaptureStats/PlatformHeatSources.swift` | 1404 | `0bcf08e141c48cf1b8922199f0ea2f9f6c968fa0b68d0f46d0440f6db1c01a83` |
| `Sources/GorAVPlaybackCore/ChapterMenuStep.swift` | 1897 | `f39e2bc8bd8d867087114f5d2219dcd6103dae4c9d90da75955c15892872409c` |
| `Sources/GorAVPlaybackCore/ChapterNavigation.swift` | 2326 | `cca7eafbe8bfae8bf5b87b4e0d751f963c65b77ca487f4390c4fe31452c1614a` |
| `Sources/GorAVPlaybackCore/ChapterObservation.swift` | 4176 | `39a2f12eed9d2a8d7eab67c70d780a579cf0fa1d1e5a699fda1a24f1517ee24d` |
| `Sources/GorAVPlaybackCore/ColorStage.swift` | 10364 | `76d4206fc69feff11cc74c52846e42fd0381da610dbf9305453483079c41ef75` |
| `Sources/GorAVPlaybackCore/ControlBus.swift` | 12768 | `eded915407feb11e4e2c57245b2f7a58b0fcc255e6cc6c8fe35f6c4cbd615eb3` |
| `Sources/GorAVPlaybackCore/CoreSeekDriver.swift` | 6384 | `9ec3ac3fb46cd7dd51b703f0fdb711665cd6e538cabfb27d31cecad735aa537c` |
| `Sources/GorAVPlaybackCore/CropEvidenceGate.swift` | 4936 | `fbdde7f199c635e0a4e75fcb1c850033b9b01a428092bad904e3bec9460234df` |
| `Sources/GorAVPlaybackCore/CropFrameEvidence.swift` | 3741 | `6576358fa35564b3cfead385c464f387c10dd23664ee128653ec1bc0fb37128e` |
| `Sources/GorAVPlaybackCore/CropStage.swift` | 5541 | `f42207d0d730a7469a4cbf3ea7f2a6d2423301ee49c96df733fcc73b319362bb` |
| `Sources/GorAVPlaybackCore/DecodeHeartbeat.swift` | 3476 | `1c5ed5f1b1d7a75132b5295d7640736a180d0c63720fd0f5cf7785f30d271d2b` |
| `Sources/GorAVPlaybackCore/DeltaEITP.swift` | 1545 | `7a6410caba22df6ddaf6ff254a82b7080b582c8dc704d55285442351e62dc788` |
| `Sources/GorAVPlaybackCore/FrameUniformABI.swift` | 6926 | `4a179d6eea3fabe5608983eac586b38cb3e1fb3229b9fb34ed70028d7ee3abaf` |
| `Sources/GorAVPlaybackCore/GamutMap2020to709.swift` | 5895 | `9e12f295b0840722eb980fc54906763d7dd07a3d6f7c0b884e50924ccc0eff54` |
| `Sources/GorAVPlaybackCore/HostGeometryPolicy.swift` | 8801 | `658bb3cc3949f3f97ec70c1db41f71c3149c720decca19f7814f26328091b019` |
| `Sources/GorAVPlaybackCore/HostTransform.swift` | 4427 | `7d9e3f3f355689d6f1e558f1a14c5d096c931ba02ca3d5dbfa712f19bddd2d49` |
| `Sources/GorAVPlaybackCore/Lane0Contract.swift` | 9631 | `d8ed4ffa8b186855ce19522f91bed980f226d718bdc75795ad61797a2686132b` |
| `Sources/GorAVPlaybackCore/LifetimeRegistry.swift` | 16513 | `e1845d11d671ff83daa627a499c3db6294c35bd7d2fbaca1cf0641ef4d5d575d` |
| `Sources/GorAVPlaybackCore/LiveControlActuator.swift` | 10763 | `74a1cd81bfae957cdcf2aee1822b1bfaeeefd2dad9e67bfe9443143ca455f7a4` |
| `Sources/GorAVPlaybackCore/LoadPausePlan.swift` | 2039 | `f64ad6fc97b8bfe7bd96fcd5c78bfa34a92b22c570c04fba01606283f3fdd7cf` |
| `Sources/GorAVPlaybackCore/LookParameters.swift` | 33297 | `466f5f0fd05691b8d3ad91f1ec459b798e73ce43088052d8705e438e0ed9ef70` |
| `Sources/GorAVPlaybackCore/MPVDefaultKeymap.swift` | 2079 | `bf52c10e77d61548300c277c37747a938720161166a3343e75ce36ac239c20c2` |
| `Sources/GorAVPlaybackCore/MenuCapabilityPolicy.swift` | 3554 | `c36513825245f4cdb87c4cc9f20c1d43a25f7c08c315a98672f7bdb88ca84822` |
| `Sources/GorAVPlaybackCore/MinimizeRoutePlanner.swift` | 1145 | `53dec8f4e1db834a5c94c772df899b926af8e080dda5d3a377046060f6070080` |
| `Sources/GorAVPlaybackCore/MobiusToneCurve.swift` | 2147 | `8032af3913308544f7c5957557a0046e208eee91d1307190f3f825ca9e560adb` |
| `Sources/GorAVPlaybackCore/OpenIntentClassification.swift` | 2723 | `c8371157ac369ffbc7f46ea707a57147b2fb349c2af04a9fee95c387a2e3600d` |
| `Sources/GorAVPlaybackCore/OpenIntentDispatch.swift` | 1864 | `57b52baebc0daa19be9f5953df839200be1b49c9d9895634982e4a9cef8afbbf` |
| `Sources/GorAVPlaybackCore/PCMOutputBoost.swift` | 890 | `759477469f6b3122f8df28b207a8d303e93110baf68d27f91eba04eed15da17c` |
| `Sources/GorAVPlaybackCore/PauseControlPlan.swift` | 3161 | `8dc7f8d45ea9851a50bb605d49598448d0670abe2261236e9f3eab5dce871d6d` |
| `Sources/GorAVPlaybackCore/PhotonAdmissionP22Binding.swift` | 1398 | `f3bd5cd5747be05720f07e386e1e2fc1e358915ff4584016d437b9dde374d160` |
| `Sources/GorAVPlaybackCore/PlayArguments.swift` | 1966 | `b4f2feb2a2768b496b1b326dd8af6a7063fed581907e398ffe8f90030f5de3f2` |
| `Sources/GorAVPlaybackCore/PlaybackCore.swift` | 95954 | `fbf82867d93d397d6118ae0ddcd2d37c6aee0cdcdcb999991fd44ac5520d6dc2` |
| `Sources/GorAVPlaybackCore/PlayerControlPlane.swift` | 4921 | `39b9a597dc994ff60b37c2c890604b6cda7277e9a297b142e3a365ada1e601a2` |
| `Sources/GorAVPlaybackCore/PreparedAdoption.swift` | 1422 | `111949fc7b840f823e2bba5a6108f7cae70ad879bcea770142d4dbc43650708b` |
| `Sources/GorAVPlaybackCore/PreparedShotSession.swift` | 8589 | `2e69ef0a7aeba473721d06202b04f7804939891e30e0f8db2ba77d853a5f8ef6` |
| `Sources/GorAVPlaybackCore/PreparedVideoFrameSource.swift` | 1256 | `4cf79f5e4c93ec48087fa5e858ab9ae5d31d1103a6c62a2ba42b493ee1f6d1c0` |
| `Sources/GorAVPlaybackCore/ProductWitness.swift` | 3836 | `c90ba65387059349f78db92c932cc2c2e22ba25fcf17acc9959274f66ab0e568` |
| `Sources/GorAVPlaybackCore/RateGrainLedger.swift` | 5524 | `360f7abb91720386cc231355872bc698b9059b39d605a8bbba3ea98d7df3a2c5` |
| `Sources/GorAVPlaybackCore/ReadinessAnchorSession.swift` | 2455 | `84ab7c80c17d441405756e2fe7d4ed61d54a7c9219c496c3fcf61a9b249e2db3` |
| `Sources/GorAVPlaybackCore/RenderGraph.swift` | 9658 | `7eb0dfd705c11bd4ebacce0f6543882800472889e8315171ad4ba52d5f25b19e` |
| `Sources/GorAVPlaybackCore/SPSC.swift` | 18052 | `fcba3646ae6ce3430069c5153f26e3653d9692b97f1be61c7353b4f04919415a` |
| `Sources/GorAVPlaybackCore/ShellSeekBridge.swift` | 8314 | `cbf53ba59950c4841740b82a4a69e37b42803b184dc746aa41f4d38b63708b57` |
| `Sources/GorAVPlaybackCore/StageGeometry.swift` | 18781 | `dc2a3b5d14aea6d35c0bf1227c3c6d0b4754bbf6fa8b6fcffb2fa3c5bd6fb3a4` |
| `Sources/GorAVPlaybackCore/StereoLookFramePayload.swift` | 3330 | `40aa337d452e2b852532491744e9eef67e51c133b103abfa64c88c3914156a86` |
| `Sources/GorAVPlaybackCore/StereoLookProducer.swift` | 15602 | `79e65ee264787392598e63d25e781005006c50d8a876436b2771be8b5133cc9b` |
| `Sources/GorAVPlaybackCore/StereoLookStageAdapter.swift` | 5736 | `65992d1dd3fcbac21c18637028422769bc1a1596da3b048ad25933b1a335344b` |
| `Sources/GorAVPlaybackCore/StereoLookStageSource.swift` | 4802 | `e7bcf45adf05164ff31821fbcca88984a4f518c6728ca1b3793295790c77ada8` |
| `Sources/GorAVPlaybackCore/StereoLookStageSubmission.swift` | 7785 | `8859fcd6e929f222f2c813a47c4360813243c1be004f80b1fdb4262b43a7d51f` |
| `Sources/GorAVPlaybackCore/SubtitleRecord.swift` | 1374 | `f06818c2d33ac366ff24d5e6eea9535aecf94145fc64fe3a0ccabd2738d315ff` |
| `Sources/GorAVPlaybackCore/TapCropDetector.swift` | 14801 | `5cf5b3cd648c7058ab80a6e9b0feedc8e21f91d928c17834237d38318097ecce` |
| `Sources/GorAVPlaybackCore/TimingLedger.swift` | 42243 | `fde604df0862412acdba7dc06718be723d82f5aee6367b3521f97371687f7d5d` |
| `Sources/GorAVPlaybackCore/TrackChapterState.swift` | 14777 | `2b09d59740e3d513b34dfd366faa89cb21c1a8a29e898bc26c6c2b763eb39721` |
| `Sources/GorAVPlaybackCore/TrackObservation.swift` | 1573 | `d227bfad99f2927ec68a47a6b2479e25fa7c39ce75f4c761ee764d5fe184b295` |
| `Sources/GorAVPlaybackCore/TrackSurface.swift` | 30264 | `1f1fd9877371f73c68c407e7cc6eebef2b71f16b28ea9554c3c2c5ad719cdaa7` |
| `Sources/GorAVPlaybackCore/TransferFunctions.swift` | 1980 | `1bd19a0351c39181a9f6b612e7d3c733d3ff379718b5d648d3084925c4420952` |
| `Sources/GorAVPlaybackCore/UniformPacking.swift` | 1039 | `5b99a191943f414ec50a54da5ca769341977789155ed4a0d8f34151b5e80f44e` |
| `Sources/GorAVPlaybackCore/VolumeControlPlan.swift` | 5666 | `c3680305b0a06ab4feb438cbdd6579b4b520ae286227a10d9f093b3b3b579e93` |
| `Sources/GorAVPlaybackCore/WindowModePlan.swift` | 8349 | `34ae95ec28c8e6d830ffc99d0e105bb57706fa4d77f8b85d1a5ab0b9c79006d0` |
| `Sources/e1-headless-tests/E1AudioOut.swift` | 7342 | `ad9c9e47c55d55321aaa060b028bf883726ba51ded8c4d8798627e873b5d259b` |
| `Sources/e1-headless-tests/decode-vt-mac.swift` | 12478 | `a49d24e1a67ac6f654171728940093b7a195c6eda9de2c246ff6a3b2232e9787` |
| `Sources/e1-headless-tests/main.swift` | 46571 | `dd4d6c06a72abb5d46fb5da6755343be255552117cca5295154649cc60daa162` |
| `Sources/e1-headless-tests/presenter-embed-mac.swift` | 4675 | `0ac6402a77acf5745fde6545e9550f31068aabf406e367d2950f37055ff04343` |
| `Sources/e1-headless-tests/presenter-mac.swift` | 6705 | `246c73206e61b637a9c30d7e60fd11b17b2a6d717d7d3e1d5f11251c948409e4` |
| `archive/fixtures/seekcheck-src.mp4` | 67344 | `8fdf584348b1b1e14c2da0760c60e28b3d7ec6ffe5da5ea25bcb9e6c7bbe0f52` |
