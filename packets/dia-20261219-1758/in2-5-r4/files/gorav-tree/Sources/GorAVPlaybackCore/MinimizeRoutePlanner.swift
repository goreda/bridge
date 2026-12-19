/// PARITY-INPUT slice 1: which minimize chain a minimize request must take.
/// The shared borderless player window (DraggableOverlayWindow) routes every
/// standard minimize action (Window menu, remapped key) to
/// AppDelegate.requestMPVMinimize, whose guard required the mpv AX window.
/// On the gorav engine mpv is retired and no AX window exists, so the request
/// silently did nothing - a silent no-op, which parity forbids (route or
/// loud-refuse). gorav's minimize is the player window itself.
