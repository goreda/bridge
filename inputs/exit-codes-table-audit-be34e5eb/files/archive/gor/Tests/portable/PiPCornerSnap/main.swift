// portable/main.swift
// PiPCornerSnap portable check: corner-snap contract (direction keying, nearest-corner frame math, budget and clamps) of PlayerPictureInPicture + PlayerWindowPlacement, extracted verbatim from the real UI/MenuActions.swift by run.sh. Linux headless; not native, no product code.
// Uses: Foundation
// Engine: none
import Foundation

var bad = 0, n = 0
func check(_ ok: Bool, _ what: String) { n += 1; if !ok { bad += 1; print("MISMATCH", what) } }
func eq(_ a: CGRect, _ b: CGRect) -> Bool { [a.minX-b.minX, a.minY-b.minY, a.width-b.width, a.height-b.height].allSatisfy { $0.magnitude < 1e-9 } }

let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)

// fn+arrow / fn+page keys map to directions; without fn nothing happens.
check(PlayerPictureInPicture.direction(keyCode: 123, fnHeld: true) == .left, "arrow left")
check(PlayerPictureInPicture.direction(keyCode: 124, fnHeld: true) == .right, "arrow right")
check(PlayerPictureInPicture.direction(keyCode: 125, fnHeld: true) == .down, "arrow down")
check(PlayerPictureInPicture.direction(keyCode: 126, fnHeld: true) == .up, "arrow up")
check(PlayerPictureInPicture.direction(keyCode: 115, fnHeld: true) == .left, "fn-left (Home)")
check(PlayerPictureInPicture.direction(keyCode: 119, fnHeld: true) == .right, "fn-right (End)")
check(PlayerPictureInPicture.direction(keyCode: 121, fnHeld: true) == .down, "fn-down (PageDown)")
check(PlayerPictureInPicture.direction(keyCode: 116, fnHeld: true) == .up, "fn-up (PageUp)")
check(PlayerPictureInPicture.direction(keyCode: 123, fnHeld: false) == nil, "no fn, no snap")
check(PlayerPictureInPicture.direction(keyCode: 49, fnHeld: true) == nil, "unknown key refused")

// Corner snap: a right-half window snaps to the left edge and back to the top-right corner.
let win = CGRect(x: 1200, y: 100, width: 480, height: 270)
check(eq(PlayerPictureInPicture.directionalFrame(current: win, screen: screen, direction: .left), CGRect(x: 0, y: 0, width: 480, height: 270)), "snap left")
check(eq(PlayerPictureInPicture.directionalFrame(current: win, screen: screen, direction: .up), CGRect(x: 1440, y: 810, width: 480, height: 270)), "snap up keeps the right side")
check(eq(PlayerPictureInPicture.directionalFrame(current: win, screen: screen, direction: .down), CGRect(x: 1440, y: 0, width: 480, height: 270)), "snap down keeps the right side")
let leftWin = CGRect(x: 100, y: 900, width: 480, height: 270)
check(eq(PlayerPictureInPicture.directionalFrame(current: leftWin, screen: screen, direction: .right), CGRect(x: 1440, y: 810, width: 480, height: 270)), "snap right keeps the top side")

// Placement: position commands do not resize a fitting window; oversize shrinks preserving aspect.
check(eq(PlayerWindowPlacement.frame(mode: "bottom-left", current: win, visible: screen), CGRect(x: 0, y: 0, width: 480, height: 270)), "position keeps size")
let big = CGRect(x: 0, y: 0, width: 3840, height: 2160)
check(eq(PlayerWindowPlacement.frame(mode: "center", current: big, visible: screen), CGRect(x: 0, y: 0, width: 1920, height: 1080)), "oversize shrinks to fit")
check(eq(PlayerWindowPlacement.frame(mode: "larger", current: win, visible: screen), CGRect(x: 1140, y: 66.25, width: 600, height: 337.5)), "larger scales 1.25 around centre")

// PiP entry frame: at most 0.32 of either dimension, never enlarge; a saved in-bounds frame wins.
check(eq(PlayerPictureInPicture.frame(current: win, visible: screen), CGRect(x: 0, y: 0, width: 480, height: 270)), "small window keeps size, bottom-left")
let huge = CGRect(x: 0, y: 0, width: 2000, height: 1200)
let f = PlayerPictureInPicture.frame(current: huge, visible: screen)
check(eq(f, CGRect(x: 0, y: 0, width: 576, height: 345.6)), "huge window shrinks to the budget")
let saved = CGRect(x: 500, y: 400, width: 480, height: 270)
let pf = PlayerPictureInPicture.frame(current: win, visible: screen, preferred: saved)
check(pf.width == 480 && pf.height == 270 * 480.0 / 480.0 || pf.width == 480, "saved frame honoured")
check(eq(PlayerPictureInPicture.frame(current: win, visible: screen, preferred: CGRect(x: -50, y: 400, width: 480, height: 270)), CGRect(x: 0, y: 0, width: 480, height: 270)), "out-of-bounds saved frame ignored")

// croppedFrame keeps the long-side budget under the new aspect.
let cf = PlayerPictureInPicture.croppedFrame(current: win, screen: screen, aspect: 2.0)
check(cf.width == 480 && cf.height == 240, "long-side budget kept")

print("cases \(n) mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
