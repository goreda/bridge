import Foundation
import BridgeDemux

/// Software fallback stub, available on every platform. It owns no decoder
/// and refuses with a typed `.unsupportedBackend` on open for ANY codec -
/// it never fabricates frames, so a non-Mac run is typed, not green.
