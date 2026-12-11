# gorav main tip 5d90e4a7: playback/render source export, landed as source 2026-12-11

The export arrived as one tarball and the inbound gate held it as binary content, correctly. It is landed here as the expanded source tree, one row per file, so the desk can cut cards from it without an archive in the repo.
Source: `goreda/gorav` main `5d90e4a7fd7ecb1304e9a01eb54fb87866b693fe`.
Source archive sha256: `1ee7e37eb54b90982dedeb1292b8877f11402a2b1fdafa4768058fc52129ae15` (`gorav-5d90e4a7-playback-render.tar.gz`, 393816 B, not committed).
Files: 119 .swift sources, 1442375 bytes total. Every sha256 below was computed from the expanded bytes here.

| File | bytes | sha256 |
| --- | --- | --- |
| `Sources/GorAVMetalPresenter/cli/MetalCheck.swift` | 33604 | `da47a5b5c6592b882513d7c109b4560846f502343ce729f06074e99bcc26d14a` |
| `Sources/GorAVMetalPresenter/core/AspectFit.swift` | 2437 | `f677d4fa45f25af0ea127613524025507c62a5b02e9df7720305b6c4b3a17266` |
| `Sources/GorAVMetalPresenter/core/CVPixelBufferTap.swift` | 6764 | `deb3286ee09dfaf3e8f032cff05cf833fc3bba46bd34889cad961032ea4a6938` |
| `Sources/GorAVMetalPresenter/core/HDRSurfaceState.swift` | 12263 | `252cc8a437f3aaa8681c842b8df5b47dd34a18d4f4b9ac9ea889ff2f989af6c3` |
| `Sources/GorAVMetalPresenter/core/MetalPresenter.swift` | 87602 | `a2adba08d6a6be7604cda329e3f9853c7403158e712386a7ccfceb64902b9edc` |
| `Sources/GorAVMetalPresenter/core/MetalPresenterTelemetry.swift` | 6563 | `8614772792fec5d4821eac17f72a9b03d1824c75afd75db1b4ed709437d6d644` |
| `Sources/GorAVMetalPresenter/core/MetalRenderer.swift` | 154286 | `c55620179b0974c040d3410d7c7d9fe5f98c76e75610e246acdcbda03f1f239c` |
| `Sources/GorAVMetalPresenter/core/PhotonExportReadbackBinding.swift` | 20795 | `4e084a9c668c4c2169b3ad40e0e014d319e975560d14c160c48e24e893f478e8` |
| `Sources/GorAVMetalPresenter/core/PhotonMeasurementShader.swift` | 2357 | `1df48726d4de59b790c0d24ae7df91ee03c0c216676c5009153c17b818daa8c9` |
| `Sources/GorAVMetalPresenter/core/PhotonMetalEffects.swift` | 65877 | `472413c667ed599d27fdd49258ff8bb29a0d153651e14dd44ccad55312fcff95` |
| `Sources/GorAVMetalPresenter/core/PhotonP22ApplyShader.swift` | 1980 | `a3119b56832691088bafe23161d4e6ccfb81ed5bf0467683fe6a2b7b7172adf0` |
| `Sources/GorAVMetalPresenter/core/PhotonP22UpdateConsumer.swift` | 5496 | `82608bd1cd5cca0f2c47fe8179f797782c722c63835a8093115bff68751034a7` |
| `Sources/GorAVMetalPresenter/core/PhotonSourceMeasurementStage.swift` | 5237 | `2924001be7cdad51e49be7e2d4047c0dd9624c103e218fa5430f928006141359` |
| `Sources/GorAVMetalPresenter/core/PhotonWorkingGraph.swift` | 7244 | `dcfde85b46fb5638ee7caa3a24009de2b6b86e1dd5fe55c0c202c9e7b09f9e93` |
| `Sources/GorAVMetalPresenter/core/RendererTargetSize.swift` | 622 | `9f34008e2616f98d25caaa6e4a10011e8ad905f5d3f7ba5b9f917b2d89810096` |
| `Sources/GorAVMetalPresenter/core/StagePass.swift` | 6249 | `9d3a46b3644a4bf435a1cb2ea0a8a486e8e1a1272213df837979f9a84fcb3303` |
| `Sources/GorAVMetalPresenter/core/StereoLookPresenterBinding.swift` | 2930 | `7f47d62b094fcd9efedf023e5b6d3631d9a29491e24bff052027dc0ef3a595a9` |
| `Sources/GorAVMetalPresenter/core/StereoProjectionPass.swift` | 19550 | `27d4a71a35e8302d43f78f10f6e6503c88b777d979730c87ad8e7fd73e91b0c9` |
| `Sources/GorAVMetalPresenter/core/SurfaceContract.swift` | 23436 | `a5e39b91084b30922621b3c3bc418bd83f7c243b7fc503d1a449854a244f3417` |
| `Sources/GorAVMetalPresenter/core/VTTextureCacheFlushPolicy.swift` | 941 | `5a68939972360671cc8ded81e4014f50e4f8de14c55b08c597d11c4a64967029` |
| `Sources/GorAVPlaybackCore/ArchiveItemSource.swift` | 6296 | `b3ceab524aed7067e6744c6885cf14f343cf52b09300bb87e6a676ae4c5781bd` |
| `Sources/GorAVPlaybackCore/AudioOutputDeviceTransaction.swift` | 7077 | `2056f0ccc1e65532d7db1954a51f421904800309e9ba5824ff2dc66d8148be33` |
| `Sources/GorAVPlaybackCore/AudioTrackPlan.swift` | 5035 | `f8b7d8d18e3e81ffcb36245a2472f4f82bb8d765e98dc21c330339b1740bd380` |
| `Sources/GorAVPlaybackCore/CacheAccounting.swift` | 9968 | `fd0eabc795e6b8b8c1a72309f26db0c4b2e557bab224517e2581830a4038241e` |
| `Sources/GorAVPlaybackCore/CacheParity/CachePolicyConsumption.swift` | 4709 | `70519a1763ac06db6ce617bdc9e7de2fd7b2b628ea84ee86f410cdc421a4c5ab` |
| `Sources/GorAVPlaybackCore/CacheParity/CacheTuningPolicy.swift` | 17202 | `798739d590394e0ed4d32128c58d135b0ddb9f629e2b9465b6475afb6f8da643` |
| `Sources/GorAVPlaybackCore/CacheParity/HLSCacheBudget.swift` | 2976 | `f3b668dbfcd1df02f707d1a43f28e58782196be63ab145e8420d67745b5db376` |
| `Sources/GorAVPlaybackCore/CaptureStats/CaptureHUDFeed.swift` | 1717 | `b1d98d2c795fb26a89bd35267003e3837895c927b1f931e9503d2b3e788bc5a4` |
| `Sources/GorAVPlaybackCore/CaptureStats/CaptureHeatReport.swift` | 3180 | `75aeeb18c0f61e9f62a11b57ab1437e95e3aa41d3b5783d982012a684700a806` |
| `Sources/GorAVPlaybackCore/CaptureStats/CaptureStats.swift` | 3269 | `5c3137980915d12e301e46b6897ea21a965e015187a282582354e53e65364ecc` |
| `Sources/GorAVPlaybackCore/CaptureStats/HeatComparison.swift` | 4236 | `2bafabeaec770520c8c8e5e416a976d3866cbab19681214cccd9279b6305755b` |
| `Sources/GorAVPlaybackCore/CaptureStats/HeatProducer.swift` | 5665 | `356bdce98976eb99c5e486af10cd36497132dc0a9717877d67a56c64b60fbdc6` |
| `Sources/GorAVPlaybackCore/CaptureStats/HeatTrialCapture.swift` | 4440 | `f890d66c26eef499c3ec4ef5d553f95dda6fb68e52ef3e6bc1107a286d31bbd6` |
| `Sources/GorAVPlaybackCore/CaptureStats/PlatformHeatSources.swift` | 1404 | `0bcf08e141c48cf1b8922199f0ea2f9f6c968fa0b68d0f46d0440f6db1c01a83` |
| `Sources/GorAVPlaybackCore/ChapterMenuStep.swift` | 1897 | `f39e2bc8bd8d867087114f5d2219dcd6103dae4c9d90da75955c15892872409c` |
| `Sources/GorAVPlaybackCore/ChapterNavigation.swift` | 2326 | `cca7eafbe8bfae8bf5b87b4e0d751f963c65b77ca487f4390c4fe31452c1614a` |
| `Sources/GorAVPlaybackCore/ChromeStateModel.swift` | 15892 | `d84e80064f7536d1135227044348ceee2377c9da3883fcbceac0544dd2d627e7` |
| `Sources/GorAVPlaybackCore/ColorMathTests.swift` | 11801 | `dd879fb3b49e99a87bc09e0e7e6b8579658f1f0f1f5f73eb5122e646a6b7fa97` |
| `Sources/GorAVPlaybackCore/ColorStage.swift` | 5136 | `daf6de8af2d598408d621bb687b542d47583dc458f9a462ed4648720193be081` |
| `Sources/GorAVPlaybackCore/ControlBus.swift` | 12768 | `eded915407feb11e4e2c57245b2f7a58b0fcc255e6cc6c8fe35f6c4cbd615eb3` |
| `Sources/GorAVPlaybackCore/CoreSeekDriver.swift` | 6116 | `6505465380fa3c9c4faaf8761d94c7a3a262903f698a6108253f3f8d51a78059` |
| `Sources/GorAVPlaybackCore/CropStage.swift` | 5541 | `f42207d0d730a7469a4cbf3ea7f2a6d2423301ee49c96df733fcc73b319362bb` |
| `Sources/GorAVPlaybackCore/DecodeHeartbeat.swift` | 3476 | `1c5ed5f1b1d7a75132b5295d7640736a180d0c63720fd0f5cf7785f30d271d2b` |
| `Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift` | 13459 | `a438c511cfe57e5d670481cc0a5810f23af5e9ef7b2d1a37c67ca9e20a8b59df` |
| `Sources/GorAVPlaybackCore/DecodedFrameTap.swift` | 8741 | `53593d5f38172bf07298c5a51a4d7ae3842c720fcf248e0779b5327243e45168` |
| `Sources/GorAVPlaybackCore/DeltaEITP.swift` | 1545 | `7a6410caba22df6ddaf6ff254a82b7080b582c8dc704d55285442351e62dc788` |
| `Sources/GorAVPlaybackCore/EmbeddedVolumeState.swift` | 9257 | `e95c97abbc107372c6ff5228a2398338c58bc7d2b5771b9815eaa69ea68a15a5` |
| `Sources/GorAVPlaybackCore/ExactElapsed.swift` | 1807 | `fb318c21d63b0c36df799eeb532f73400455fbf8113ffbe27a742bf27650f296` |
| `Sources/GorAVPlaybackCore/FrameLeaseStore.swift` | 18086 | `1d1fd822acb7994a8d8ea2a3536651f596c2c5da1e3cc9f6feb931421bb34a07` |
| `Sources/GorAVPlaybackCore/FrameUniformABI.swift` | 6926 | `4a179d6eea3fabe5608983eac586b38cb3e1fb3229b9fb34ed70028d7ee3abaf` |
| `Sources/GorAVPlaybackCore/GamutMap2020to709.swift` | 5895 | `9e12f295b0840722eb980fc54906763d7dd07a3d6f7c0b884e50924ccc0eff54` |
| `Sources/GorAVPlaybackCore/HLSVODSource.swift` | 9802 | `f67ee45ee86448c0e896d865dabbccebcec333145ce3ee30596f20ee192ca1a1` |
| `Sources/GorAVPlaybackCore/HUDStateModel.swift` | 37133 | `56cab7c372f9077382f3f5440b3f63673274d21ae0cad1c47750b7e3214d8a04` |
| `Sources/GorAVPlaybackCore/HostTransform.swift` | 4427 | `7d9e3f3f355689d6f1e558f1a14c5d096c931ba02ca3d5dbfa712f19bddd2d49` |
| `Sources/GorAVPlaybackCore/LabColorCurves.swift` | 2299 | `3c0b037a22038fb6ffb6f3a325138520c334d33c81ef29c90ac1369f8fb7f60b` |
| `Sources/GorAVPlaybackCore/LabCropEngine.swift` | 9704 | `3d55228042fe10505de07b52537a4ca4b7863393f31713ec228de222c95bba7e` |
| `Sources/GorAVPlaybackCore/LabHLSPlaylist.swift` | 15520 | `69d3253200aa3a241193fffec4134abfa1c7b80c41d24aa245f3789b41a090a0` |
| `Sources/GorAVPlaybackCore/LabMarginOracle.swift` | 15002 | `dad334530c95edb8ec26130eb041ab0af4a3ab52814237ad9e7e131bae5dcbc9` |
| `Sources/GorAVPlaybackCore/LabMusicMode.swift` | 4299 | `9d958e1c85daeb927c0f3ebc099b554ab6cd5ecdf62edeb621e0f6c94b9f83bd` |
| `Sources/GorAVPlaybackCore/LabPGSDecoder.swift` | 18116 | `2f4bc0a68a5ec35599ca9827f6d044ca20f5a172a25b4ba4296e962692b1a0ba` |
| `Sources/GorAVPlaybackCore/LabPTSDuration.swift` | 19147 | `17798240ef3c71a6e366b13f5b1ef2d0fc0baac4322b494cc7af163e0f7ffa3d` |
| `Sources/GorAVPlaybackCore/LabStereoMetaFeed.swift` | 7058 | `2c41e1f15fa9c8c1a49c001e9762de17c4647045bc7375909e137cef8730640b` |
| `Sources/GorAVPlaybackCore/LabStereoResolver.swift` | 7942 | `c8d842db19e33bb10cf2c46394b9d69ef36db837cb4df45faf799d65b40a1331` |
| `Sources/GorAVPlaybackCore/LabVobSubDecoder.swift` | 18473 | `4c9b9ab9b5c5c638531b8de2b31b4e77ee23a85f333227cac95ad106c73daa4b` |
| `Sources/GorAVPlaybackCore/LabYtdlpAdapter.swift` | 11865 | `dc04b472b9feb7e36d8b3596e3d60f81b6f719a91221eab96c290a9af66c3217` |
| `Sources/GorAVPlaybackCore/Lane0Contract.swift` | 9631 | `d8ed4ffa8b186855ce19522f91bed980f226d718bdc75795ad61797a2686132b` |
| `Sources/GorAVPlaybackCore/LifetimeRegistry.swift` | 16513 | `e1845d11d671ff83daa627a499c3db6294c35bd7d2fbaca1cf0641ef4d5d575d` |
| `Sources/GorAVPlaybackCore/LiveControlActuator.swift` | 10361 | `aeb444e8423792f5372e3c850f400588271f5f9816c4ee23affbfc91aab5c9bc` |
| `Sources/GorAVPlaybackCore/LookParameters.swift` | 33297 | `466f5f0fd05691b8d3ad91f1ec459b798e73ce43088052d8705e438e0ed9ef70` |
| `Sources/GorAVPlaybackCore/MPVDefaultKeymap.swift` | 2079 | `bf52c10e77d61548300c277c37747a938720161166a3343e75ce36ac239c20c2` |
| `Sources/GorAVPlaybackCore/MenuCapabilityPolicy.swift` | 3554 | `c36513825245f4cdb87c4cc9f20c1d43a25f7c08c315a98672f7bdb88ca84822` |
| `Sources/GorAVPlaybackCore/MinimizeRoutePlanner.swift` | 1145 | `53dec8f4e1db834a5c94c772df899b926af8e080dda5d3a377046060f6070080` |
| `Sources/GorAVPlaybackCore/MobiusToneCurve.swift` | 2070 | `84839b2958cf1b6a03a34d483a65bba6b581f31d829aec219f7b4a9556251f9c` |
| `Sources/GorAVPlaybackCore/NodeSourcePreparation.swift` | 10349 | `d8292cd6fa0a43e0aeef228e8dd384653cc22046d3788db26e78e6d399e9251c` |
| `Sources/GorAVPlaybackCore/ObservationSurface.swift` | 5851 | `0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc` |
| `Sources/GorAVPlaybackCore/OpenIntentClassification.swift` | 2723 | `c8371157ac369ffbc7f46ea707a57147b2fb349c2af04a9fee95c387a2e3600d` |
| `Sources/GorAVPlaybackCore/OpenIntentDispatch.swift` | 1864 | `57b52baebc0daa19be9f5953df839200be1b49c9d9895634982e4a9cef8afbbf` |
| `Sources/GorAVPlaybackCore/PCMOutputBoost.swift` | 890 | `759477469f6b3122f8df28b207a8d303e93110baf68d27f91eba04eed15da17c` |
| `Sources/GorAVPlaybackCore/PhotonAdmission.swift` | 22541 | `d2b814639d359754765eea98ef36326b98d5dbf589bd2778f94737b85b9756f0` |
| `Sources/GorAVPlaybackCore/PhotonAdmissionP22Binding.swift` | 1398 | `f3bd5cd5747be05720f07e386e1e2fc1e358915ff4584016d437b9dde374d160` |
| `Sources/GorAVPlaybackCore/PhotonGrainClock.swift` | 3575 | `b2c82e4356c385bd6d2e1f2c6257afe7131105743c702e7b9ead1caee603ffd9` |
| `Sources/GorAVPlaybackCore/PhotonGrainRuntime.swift` | 14895 | `37ee77bd9377fe0f5a6d6998e07509893c1a213e13a6564c6aacc80e59cf4b93` |
| `Sources/GorAVPlaybackCore/PhotonMeasurementP22.swift` | 4803 | `d936897eef77483fb28395c5326d283437fb05c14c751666878d2e0ee1d09d47` |
| `Sources/GorAVPlaybackCore/PhotonParameterPublisher.swift` | 2063 | `4c9c32a384a4b41134d2fceaeea1c32fcc68c029a09899a15610c385128cc133` |
| `Sources/GorAVPlaybackCore/PhotonPresenterProducer.swift` | 10639 | `aba35db3918f9825c34684950a6a1978581ac185c6819909f4a47ebaad24512f` |
| `Sources/GorAVPlaybackCore/PhotonSceneFeed.swift` | 1511 | `495fe016974d88939f85f396ca74e3542a37f6be3e5fff70e7bb9f4a9960f692` |
| `Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift` | 9259 | `0cd42dc18175eed329b2f4d1ee66e8ae9a20a136f8b15e18eba04f3949385e82` |
| `Sources/GorAVPlaybackCore/PhotonSharpShaderGenerator.swift` | 28624 | `1a596d389891e825941971244b29ddeff6e43e2c773294bd3c7fc6ebed5c3d59` |
| `Sources/GorAVPlaybackCore/PhotonSourceMeasurement.swift` | 4185 | `cc9c3cc0d796ce591d0b6d51655323387b3faf6cbe08cdc80d54914dadb16c22` |
| `Sources/GorAVPlaybackCore/PhotonV4Model.swift` | 2701 | `6446be75d53f03282a0ee22f217008ab36adb9ab257c35543c881d408aafeea8` |
| `Sources/GorAVPlaybackCore/PlayArguments.swift` | 1966 | `b4f2feb2a2768b496b1b326dd8af6a7063fed581907e398ffe8f90030f5de3f2` |
| `Sources/GorAVPlaybackCore/PlaybackCore.swift` | 78668 | `bf5e709bcf79be5f02a0800c3f56589f18b04088788e88a9d6585f4140ef5c77` |
| `Sources/GorAVPlaybackCore/PlayerControlPlane.swift` | 4921 | `39b9a597dc994ff60b37c2c890604b6cda7277e9a297b142e3a365ada1e601a2` |
| `Sources/GorAVPlaybackCore/PlayheadObservers.swift` | 2211 | `5d8c618cb6449405d528a9d9d1744d4d52ff291625ec5e0206791c93ed63ea49` |
| `Sources/GorAVPlaybackCore/PlayheadPosition.swift` | 4239 | `0376f99fffa86c3433093a40ecadecea461d934782b787b2f546b76d8716bb15` |
| `Sources/GorAVPlaybackCore/PreparedAdoption.swift` | 1422 | `111949fc7b840f823e2bba5a6108f7cae70ad879bcea770142d4dbc43650708b` |
| `Sources/GorAVPlaybackCore/PreparedShotSession.swift` | 8613 | `d7e6636475d4e1565e43b9741d7946e8d6615642ec92325c457ffd079d3ffb74` |
| `Sources/GorAVPlaybackCore/PreparedVideoFrameSource.swift` | 1256 | `4cf79f5e4c93ec48087fa5e858ab9ae5d31d1103a6c62a2ba42b493ee1f6d1c0` |
| `Sources/GorAVPlaybackCore/ReadinessAnchorSession.swift` | 2455 | `84ab7c80c17d441405756e2fe7d4ed61d54a7c9219c496c3fcf61a9b249e2db3` |
| `Sources/GorAVPlaybackCore/RenderGraph.swift` | 9658 | `7eb0dfd705c11bd4ebacce0f6543882800472889e8315171ad4ba52d5f25b19e` |
| `Sources/GorAVPlaybackCore/SPSC.swift` | 18052 | `fcba3646ae6ce3430069c5153f26e3653d9692b97f1be61c7353b4f04919415a` |
| `Sources/GorAVPlaybackCore/SeekLandingStateMachine.swift` | 46013 | `b19f42e284c99b76db138353f7648100416f9e9ccebf6524135948e94bd4e2af` |
| `Sources/GorAVPlaybackCore/SeekLegDriver.swift` | 24460 | `76cef048e732378ed241031ba569f082847ede79afc3255a5f687f6a799540cf` |
| `Sources/GorAVPlaybackCore/SeekTagAdapter.swift` | 8840 | `da663d37d5556ef0bb98f1497d3e865de5c2ec2401584cacffd5768d5275b8e8` |
| `Sources/GorAVPlaybackCore/ShellSeekBridge.swift` | 8318 | `5689ac8756464a2fc412562749041ceb20384e2748ed60c49b41b5a715eb6dfe` |
| `Sources/GorAVPlaybackCore/StageGeometry.swift` | 4235 | `62ebbb571ab2bc1386229eb70bf6d37f0a59d8355ca5175618a5125aa92d86a1` |
| `Sources/GorAVPlaybackCore/StereoLookDistanceTrace.swift` | 4926 | `4bb14d9b4c2a5a2471ab2d903d1bf67343a1506717a460e4eba9d9a8dbda5f51` |
| `Sources/GorAVPlaybackCore/StereoLookFramePayload.swift` | 3298 | `6ba21719b82ea3a246b93c16f34587bfd145aa354c2bfb333472d8c03931fff4` |
| `Sources/GorAVPlaybackCore/StereoLookProducer.swift` | 20812 | `e186c615ed80d3accd7a95e8a0a2f3fc12e3483650caebfeac340a378d404296` |
| `Sources/GorAVPlaybackCore/StereoLookStageAdapter.swift` | 5704 | `926894dcfc6c7e0eac947d218d22df08d539869dce19c637e7f201576ca527e5` |
| `Sources/GorAVPlaybackCore/StereoLookStageSource.swift` | 14605 | `20f3d9dc7b741942fb5306b29c6c9571df79d58d7011fc989b594771b8d4501d` |
| `Sources/GorAVPlaybackCore/StereoLookStageSubmission.swift` | 7753 | `5af8f8bc305c42be0d9d06e39f34a86c8c5916254880316a8a09ba9c03ef8732` |
| `Sources/GorAVPlaybackCore/TapCropDetector.swift` | 11343 | `648d03d4fd0cdfff34cabd7f52e97e6c8282963b8ba2e6cab018ab6892423f53` |
| `Sources/GorAVPlaybackCore/TimingLedger.swift` | 38385 | `cfbcffdee47c245f98d0a6f203004df08c494bdf0ad17000bf562cecfaa77b16` |
| `Sources/GorAVPlaybackCore/TrackSurface.swift` | 30240 | `9c2b40f3d5225487c149ea60ed0e707b8416629135a733cb5db697b3ed31fb1b` |
| `Sources/GorAVPlaybackCore/TransferFunctions.swift` | 1980 | `1bd19a0351c39181a9f6b612e7d3c733d3ff379718b5d648d3084925c4420952` |
| `Sources/GorAVPlaybackCore/UniformPacking.swift` | 1039 | `5b99a191943f414ec50a54da5ca769341977789155ed4a0d8f34151b5e80f44e` |
| `Sources/GorAVPlaybackCore/WindowModePlan.swift` | 8349 | `34ae95ec28c8e6d830ffc99d0e105bb57706fa4d77f8b85d1a5ab0b9c79006d0` |
| `Sources/GorAVPlaybackCore/YtdlpProcessSource.swift` | 7230 | `cf2f1c3ca2079c7995e288f3b0790fae33f8ec86cbd228f0a2fc2e013b22e8eb` |

## Addendum 2026-12-11 14:51 +03 (writer, on the architect's instruction)

The export was missing the embedded-session file one card needs. It is here now, taken from the same source
sha this export was cut at (`5d90e4a7`), so it is that tree's bytes and not a later revision.

| File | bytes | sha256 |
| --- | --- | --- |
| `Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift` | 152393 | `813693cca26906dea2bfd782fef1c3a1493e696c62a312d3f1f2dd9837e80e82` |

With it the export holds 120 .swift sources, 1594768 bytes. The bytes are identical at `5d90e4a7` and at gorav main
`a8d866d5` (both read: same size, same sha256), so a card cut from this file does not depend on which of the
two it is read against. Nothing else in the export changed; the 119 rows above are the ones the desk cut.
