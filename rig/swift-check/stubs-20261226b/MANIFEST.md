# gor stub set - versioned input for rig/swift-check

**Set `gor-stubs-20261226b`** = `gor-stubs-20261226a` + a CoreFoundation module. The manifest below is the
set's history and still describes the base it was derived from; the only structural change in `20261226b`
is the added module, recorded in `DELTA-20261226b.tsv` and explained in `VERSION.md`.

# gor stub set - versioned input for rig/swift-check

Set: gor-stubs-20261222e plus `os`, added 2026-12-24. 34 Swift modules + 2 Clang modules (IOKit, OpenGL).

`os` was added on 2026-12-24 to both this set and the default set, with the same bytes, because
`Diag.swift` imports it and, with no `os` module at all, every one of the 75 manifest files
read as `blocked-by-module: os` and the typecheck lane measured nothing (0 of 75, measured 04:20Z on tree
8bf5b58745). The delta table below is unchanged for every file that was already here: the module is new, not
altered.

This set is not the default one in this tree. `rig/swift-check/stubs` is the default; this directory is the
set that makes the one file named in the rig README's reproduce section measure clean with no baseline. A run
names the set it measured in its own provenance line, so a reader can tell the two apart without this file.

It is not a superset of the default set. Some modules here carry more declarations, and three carry fewer:
the per-file counts, and every file that differs, are in SET-E-DELTA.txt in this directory. Do not merge the two
sets or replace one with the other without that table in hand: a set that makes one file measure clean can make
another file measure clean for the wrong reason.

Build (deterministic in names, count and sources):

    ./build-all-stubs.sh <out-dir>

Module bytes differ between runs (Swift embeds paths and timestamps), so version this input by the source hashes
below, not by .swiftmodule hashes. The builder prints the two Clang modules' flags and the printed line is checked:
a file importing IOKit and OpenGL typechecks with it as printed.

| module | kind | source | bytes | sha256 |
|---|---|---|---|---|
| AVFoundation | Swift | AVFoundation/AVFoundation.swift | 24071 | dedf5748fba99887bcecb856a162e7c80aa6a864fb1b541e094749ea6c5541cb |
| AVKit | Swift | AVKit/AVKit.swift | 2091 | d76693867de8b78a7c4cb4fd44ff5eb4366d236fc0e06bf091b7a6a86761aaed |
| Accelerate | Swift | Accelerate/Accelerate.swift | 1523 | 9d17a7bcc313e06203db3be22da23c5367b451b134fcf44d810c4ba08b2b7185 |
| AppKit | Swift | AppKit/AppKit.swift | 68496 | 0f6c679cbf4751ec1f03b3aa688f1a568ae5bd01f396bc71e83e95d50adfb559 |
| ApplicationServices | Swift | ApplicationServices/ApplicationServices.swift | 7271 | 795d619e0b48ee3be716a81b86d0c7924fa230847344bb5b66dbaf0873343693 |
| AudioToolbox | Swift | AudioToolbox/AudioToolbox.swift | 279 | 136d24c45368637eded467bd63ee2c6da008b50f89bcdcee150ccc54df67d16e |
| AudioUnit | Swift | AudioUnit/AudioUnit.swift | 8627 | 0aa07da4813e79a6f0fe25f431a4b6db2cc60fe406c2f205a07537dada440e93 |
| Cocoa | Swift | Cocoa/Cocoa.swift | 251 | 77d661c258688f6e3f04f23af5fcc43ea802a25ed4ef51209c3571d9e37fcf94 |
| CommonCrypto | Swift | CommonCrypto/CommonCrypto.swift | 1157 | d448a7fb898b5ee4646cbf7549626fc5501444ba80c28af418fbce61cd30a708 |
| Compression | Swift | Compression/Compression.swift | 2219 | f439d2fbe6b6e8f4e576164b2932f6d213a46c24de144e4813102dcb27cda1e4 |
| CoreAudio | Swift | CoreAudio/CoreAudio.swift | 6251 | b0e64b7364c79ea659d57fe96ddac9b318b0524db69f75af83939262103028e3 |
| CoreGraphics | Swift | CoreGraphics/CoreGraphics.swift | 17011 | d1be67e5bcfbcc2f467838c2092a314bc5db4d7e9a252119324c2eb88588e9e3 |
| CoreImage | Swift | CoreImage/CoreImage.swift | 5314 | e1dc1b68786e897782c29fc6060a0e5dcca310183157465fbb013de1bd36358d |
| CoreML | Swift | CoreML/CoreML.swift | 7981 | 1c35fef7daaf5023d4f45be021f196563f80f028d428c5e5f7d229415e52c9a7 |
| CoreMedia | Swift | CoreMedia/CoreMedia.swift | 7342 | 65ba38ac310b1ea6f9dcfce8421966a2b42fbb2e5e98f230e2258172ead7ce3c |
| CoreText | Swift | CoreText/CoreText.swift | 12983 | 2a3595002ea36dc9f775d98e75532c5880fae109c1f515926736c26381409149 |
| CoreVideo | Swift | CoreVideo/CoreVideo.swift | 9417 | dab7890df25caa642808cea8f3c5cbbbb3930d62534c8e0277106f461be1f831 |
| CryptoKit | Swift | CryptoKit/CryptoKit.swift | 2335 | ada05cc4edf8b114be6ab60e380cc94aac13607e2763bc735befc3c4042aa706 |
| Darwin | Swift | Darwin/Darwin.swift | 4421 | 8a27558c1003dbac3615251f1f2ece473a066d572f1ef703f22cf648149fa680 |
| IOKit | Clang | IOKit/iokit.h | 1335 | 677df3951fd705b9d39b4129efdfc7b790d2948a0c069fa1f61d1f70b836a9ed |
| IOKit | Clang | IOKit/module.modulemap | 336 | fb3e6df7f5643603827f1b1d49cdb483611ed59dad4242adcde1ee08f040d56d |
| IOKit | Clang | IOKit/ps.h | 246 | 6c0ba9fa8270cb8c2617dde40f16869d0580b331eb03506734c007aea02a58d9 |
| ImageIO | Swift | ImageIO/ImageIO.swift | 3304 | e60b24aac4c3c40b8a33cb4f0f229d02c7e94418d25b63f56c0d32407f2a92e1 |
| Metal | Swift | Metal/Metal.swift | 15921 | ebe94a6ce132689fc3b5a07732d932c94c082c7bc851ed8005ceeb84d5ed3e04 |
| MetalKit | Swift | MetalKit/MetalKit.swift | 1446 | ce4105ed036d73ed437da0785b7d976710d538705458a738e78f10fd839b354e |
| ObjectiveC | Swift | ObjectiveC/ObjectiveC.swift | 720 | df1042063405f5d09e9be6b18f5410c7d09326b0bf7fc1d8e99009257de71ecd |
| OpenGL | Clang | OpenGL/gl3.h | 1896 | 20c9390c50db08338371e7c4a5467a41fdb5d90554b7f2b2e20dd2c97d208184 |
| OpenGL | Clang | OpenGL/module.modulemap | 268 | 1162e3379a393d2013ae0283e7cb7f4b868aef056828e199978ff9fb44cd62c9 |
| os | Swift | os/os.swift | 4921 | 3c25f5a00ce5badb5b390ba5d35b267fe773102818808e33700fa1da4d618502 |
| PDFKit | Swift | PDFKit/PDFKit.swift | 1545 | dfc3be0cb8e9fbb771fecd92d34ebc9a392293b3c80429988afd39db559f232c |
| QuartzCore | Swift | QuartzCore/QuartzCore.swift | 13554 | 92d902f4875158b1e20a0951f946cfb4848c371d14c4d61e27b0f379efa37a55 |
| README.md | Swift | README.md | 485 | b1410734cad55316a53d553f7ccdb9e32be4fc29af5cc4b46c39592074297387 |
| ScreenCaptureKit | Swift | ScreenCaptureKit/ScreenCaptureKit.swift | 7002 | fdb58120744934b574295ed2c578f6e1712cbfb456ee8f307c6f62c18f6a1a70 |
| Security | Swift | Security/Security.swift | 282 | 3611a3360254f3e258bc8631da05deffbfd6f6f08fbc6f44a86c908bb3a44332 |
| SwiftUI | Swift | SwiftUI/SwiftUI.swift | 3493 | 55ecc3e127652841b117143bd20d6d7fdc71bc0610abc8543c23792ab053a549 |
| UniformTypeIdentifiers | Swift | UniformTypeIdentifiers/UniformTypeIdentifiers.swift | 1745 | 1c1c4e0b3ce9319d6f832fd73a0d5286529b6dec5d4ba4b7359002cd36af42e5 |
| VideoToolbox | Swift | VideoToolbox/VideoToolbox.swift | 286 | 58c1997c3348d601aa32ff7e90e4c5a75e63e6baffa67c46cb037fabd6ccd908 |
| Vision | Swift | Vision/Vision.swift | 9711 | 927fa40c305775dbe2aa58d2fe01d8d753af6fe018880b8e9d53eb7fee66ee74 |
| WebKit | Swift | WebKit/WebKit.swift | 280 | 7e2301e55919d53a731f4b07c708a61d4740eaf94415bea23f1832ee582e5082 |
| XCTest | Swift | XCTest/XCTest.swift | 7575 | 879b618fd2e677276a75824a437022758801a4bf5e308d44c53b94a30f37e980 |
