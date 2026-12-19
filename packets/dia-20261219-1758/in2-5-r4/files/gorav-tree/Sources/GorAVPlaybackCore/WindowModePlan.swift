// R8/G3 lane note: this file is the G3 (arch-195l, dispatch L6) pure-Swift
// core. "G3 fullscreen/pip on gorav": the gorav host window owns its own
// mode transitions (PLAN.md P28: gor owns the window and its motion; PLAN.md
// line 51: window fit spring, fullscreen, pip, ontop -> G3). This type is
// platform-free and Linux-tested; the AppKit application of a decision lives
// in GorAVMacShell.WindowModeController (Darwin-only).


/// Host window frame in screen points. Platform-free twin of CGRect so the
/// policy compiles and tests on Linux.
