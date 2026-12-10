# 1ns-194 standalone harness for PacketFeedMachine and LeaseTable (lab 1ns)
Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Products: Sources/GorAVNativeProbeKit/PacketFeedMachine.swift (117 lines)
and LeaseTable.swift (83 lines), both AUTHORED_R2 members.
Grep of the d323efd5 tree: no test target references either type; the
card's statement holds. Caller in the public tree:
Sources/GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift (both types).
Imports: Foundation only, available on Linux.
Files: main.swift (33 checks, check(name, ok) style, TOTAL line),
Package.diff (executable target lab-packet-feed-tests after
seek-ring-reset-tests, Package.swift:138; test wiring, judgment call).
Desk-log note honored: the FAIL in2 reported was a host defect around a
fenced reset (barrierPullFence); the fence lives in the adapter caller,
not in these files, so this host drives the types directly and makes no
fence claims. All sizes/handles are invented lab data.
Feed checks: F1-F3 initial state and high-water (:35, :42-43, :63-65),
F4 negative rejected (:56), F5-F7 budget saturation by bytes and count
(:59-61), F6 resume on consume (:86), F8-F9 EOF while saturated then
drain (:73-76, :86), F10-F11 no admission after EOF (:53, :73),
F12 done (:87), F13 overflow saturates (:57-58), F14-F16 clean EOF path
(:91-94), F17-F18 close reports dropped and refuses (:111-116),
F19 reset (:102-107).
Lease checks: L1-L3 acquire and refusals (:151-155), L4 entry copy
(:181-183), L5-L6 transfer (:165-169), L7-L8 accounting and high water
(:157-160, :147), L9-L10 release and double release (:173-177),
L11 leaks sorted (:196-199), L12-L13 removeAll (:190-193), L14 overflow
rollback (:157-158).
Every check is derived from the source, not a run; all NOT_RUN.
