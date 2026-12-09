import Foundation
var fails = 0, n = 0
func check(_ c: Bool, _ name: String) { n += 1; print("\(c ? "PASS" : "FAIL") \(name)"); if !c { fails += 1 } }
let display = CGRect(x: 10, y: 20, width: 1000, height: 500), chrome = CGRect(x: 0, y: 30, width: 480, height: 270)
// 1 unchanged when published is nil or empty, over a grid
var same = true
for repl in [false, true] { for film in [false, true] { for shift in [CGFloat(0), 480.5] { for m in [CGFloat(0), 0.1, 0.3] {
    let o = WireEyeLayoutOrig.rects(display: display, chrome: chrome, eyeShift: shift, replicating: repl, filmFrame: film, eyeMargin: m)
    let a = WireEyeLayout.rects(display: display, chrome: chrome, eyeShift: shift, replicating: repl, filmFrame: film, eyeMargin: m)
    let b = WireEyeLayout.rects(display: display, chrome: chrome, eyeShift: shift, replicating: repl, filmFrame: film, eyeMargin: m, published: [])
    let c = WireEyeLayout.rects(display: display, chrome: chrome, eyeShift: shift, replicating: repl, filmFrame: film, eyeMargin: m, published: nil)
    if !(o == a && o == b && o == c) { same = false }
}}}}
check(same, "published nil / empty / absent equals the original rects on 24 input combinations")
// 2 resolver output used exactly for a film frame
let out = EyeRectResolver.resolve(lines: ["eye=L 12.3456789 7.1 400.25 300.5", "eye=R 500.75 7.1 400.25 300.5"], frameWidth: 1920, frameHeight: 1080)
check(out.published, "resolver publishes both eyes")
let r = WireEyeLayout.rects(display: display, chrome: chrome, eyeShift: 480, replicating: true, filmFrame: true, published: out.cgRects)
check(r.count == 2 && r[0].origin.x.bitPattern == Double(12.3456789).bitPattern && r[0].width == 400.25 && r[1].minX == 500.75 && r[1].height == 300.5, "film frame: both rects exactly as published (bit-identical x), no drift")
check(r != WireEyeLayoutOrig.rects(display: display, chrome: chrome, eyeShift: 480, replicating: true, filmFrame: true), "published differs from the old drift-based result")
// 3 not a film frame: published ignored
let r2 = WireEyeLayout.rects(display: display, chrome: chrome, eyeShift: 480, replicating: true, filmFrame: false, eyeMargin: 0.1, published: out.cgRects)
check(r2 == WireEyeLayoutOrig.rects(display: display, chrome: chrome, eyeShift: 480, replicating: true, filmFrame: false, eyeMargin: 0.1), "no film frame: published ignored")
// 4 only L published: resolver says missing, published == false (caller passes nil)
let out1 = EyeRectResolver.resolve(lines: ["eye=L 1 2 3 4"], frameWidth: 1920, frameHeight: 1080)
check(!out1.published && out1.log == "[wire] eye-rect missing", "only L: not published, missing log")
check(out1.cgRects.count == 1, "only L: cgRects has the left rect")
print("TOTAL \(n) fails \(fails)"); print(fails == 0 ? "ALL PASS" : "FAILURES")
