// G3 (arch-195l, dispatch L6): fullscreen / picture-in-picture on the gorav
// host window. Applies the Linux-tested WindowModeState decisions to AppKit.
// UNCOMPILED on Linux (no AppKit): reviewed source, not measured behavior.
// The policy, transitions and PiP sizing ARE Linux-tested
// (window-mode-tests W1-W21). PiP is a borderless floating always-on-top
// window that takes over the SAME layer-backed content view (one
// CAMetalLayer can live in exactly one window, so the view is reparented,
// never duplicated); PLAN.md P28: gor owns the window and its motion.
