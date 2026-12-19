// Tests/portable/VR180NudgeWireParity/main.swift
// Parity between the former hand-built nudge strings and VR180LookWire.nudge/nudgeFov.
// Byte parity only. Not native, not AppKit.
import Foundation
func rawNudge(_ dyawRad: Double,_ dpitchRad: Double,_ deltaRollDegrees: Double) -> String { "{\"command\":[\"script-message-to\",\"vr180_look\",\"vr180-look-nudge\",\"\(dyawRad)\",\"\(dpitchRad)\",\"0\",\"\(deltaRollDegrees * Double.pi / 180)\"]}" }
func rawFov(_ d: Double) -> String { "{\"command\":[\"script-message-to\",\"vr180_look\",\"vr180-look-nudge\",\"0\",\"0\",\"\(d)\"]}" }
var bad = 0, n = 0
for (a,b,c) in [(0.0,0.0,0.0),(0.01745329,-0.5,1.5),(1e-7,3.14159,-90),(123456.789,2.0/3.0,45)] {
    n += 1; if rawNudge(a,b,c) != VR180LookWire.nudge(yawRad:a,pitchRad:b,rollRad:c*Double.pi/180).json { bad += 1; print("MISMATCH nudge",a,b,c) }
    n += 1; if rawFov(a) != VR180LookWire.nudgeFov(a).json { bad += 1; print("MISMATCH fov",a) }
}
print("cases \(n) mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
