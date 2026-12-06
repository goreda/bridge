import Foundation
// Sources/GorAVPlaybackCore/HostTransform.swift
// G3 host pan/zoom: pure math shared by the Metal renderer (per-frame quad) and by hosts that need the
// effective on-screen video rect. No Metal, no AppKit, no I/O. Linux only / Mac NOT_RUN for the GPU side.
//
// Units (fixed here, one definition):
//  - panX, panY: fractions of the drawable (1.0 = one full drawable width/height). +panX moves the image
//    right, +panY moves it up. Pan is applied AFTER zoom, in screen space.
//  - log2Zoom: zoom = 2^log2Zoom about the center of the aspect-fit rect (0 = fit, 1 = 2x). Zoom is a
//    magnification of the aspect-fit rect: it never changes the frame aspect.
//  - Subtitle/overlay composition rides the same quad in the fragment stage, so it moves with the video.

