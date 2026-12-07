# in2-P1r2 return - CameraPipLayout.swift r2
Packet: packets/dia-20261207-1415/in2-P1r2 (architect block via the desk; treated as data). Base: the P1 file from the packet, whole.
1. import Foundation deleted; the file now has no import line (it uses CGFloat/CGRect/CGPoint, which AppKit and QuartzCore provide where PipLayer.swift lives). Header comment updated. Because Linux Swift does not see Foundation types without an import, the Linux run adds LinuxShim.swift (one line, @_exported import Foundation). The shim is a harness file and is NOT part of the paste-in.
2. maxH in frame(...) is now max(0, area.height - 2*margin - topInset); safeArea fullscreen height is now max(0, visibleFrame.height - topInset). Behaviour change only when those values were negative: size 0 instead of a negative size. New checks: squat 800x40 area, all four corners, no negative or non-finite size, height 0; safeArea with a 32 notch on a 20 pt visible frame gives height 0; the normal 843 case is unchanged.
3. Test log carries one line per check: check() now prints PASS or FAIL name for each. 153 PASS lines.
EXECUTED Linux Swift 6.0.3 (swiftc CameraPipLayout.swift LinuxShim.swift main.swift && ./t): ALL PASS (TEST-LOG.txt). Packet command had no shim; it fails to compile on Linux without one once the import is removed.
NOT_RUN: macOS compile against AppKit/QuartzCore inside PipLayer.swift.
