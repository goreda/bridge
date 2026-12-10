# 1ns-201 call sites (gor delivery 55985e88, exported from the committed tree)

## Where the geometry is called (inside Camera/Wireframe.swift)
- `archive/gor/Sources/gor/Camera/Wireframe.swift:259` `static func cover(aspect:in:)`: the centre-cover rect the card changes; its comment says the crop-fit case is not established.
- `archive/gor/Sources/gor/Camera/Wireframe.swift:246` `static func fit(aspect:in:)`: the aspect-fit rect beside it.
- `archive/gor/Sources/gor/Camera/Wireframe.swift:270` `static func viewPoint(_:in:mirrored:)`: maps a picture point into the fitted rect; the crop window must pass through here.
- `archive/gor/Sources/gor/Camera/Wireframe.swift:276` and `:1034`: the two places that choose between cover and fit when a path is built.

## External callers of the wireframe (CALLERS.txt, same base)
- `archive/gor/Sources/gor/Camera/CameraLive.swift:372` menu state.
- `archive/gor/Sources/gor/Camera/Pip.swift:408` `CameraWireframe.shared.retarget()`.
- `archive/gor/Sources/gor/Camera/PipLayer.swift:98`, `:132`, `:179` the PiP wire view.
- `archive/gor/Sources/gor/Controller/PPController.swift:2897` `CameraWireframe.shared.attach(cameraWireView)`.
- `archive/gor/Sources/gor/App/AppDelegate-Menu.swift:608`, `:638`, `:642-652` the camera wireframe menu and its five layer switches.

## Test target for the new lines
- `archive/gor/Tests/gorTests/CameraWireframeChecks.swift`: the gorTests unit target. `viewPoint` is checked at `:124-125`, `cover` at `:173` and `:181`. A new geometry case belongs here.
- Not included and not needed: `Tests/WireFrameStep` (separate executable reference target) and `Tests/Structure/test_wireframe_w1/w3/w4.py` (source-text drills, not geometry). See TESTS.txt.

Every file in files/ is the whole file at gor delivery 55985e88, exported from the committed tree, not from a working tree. The Dec-6 packet copy this packet carried in round 112b is removed.
