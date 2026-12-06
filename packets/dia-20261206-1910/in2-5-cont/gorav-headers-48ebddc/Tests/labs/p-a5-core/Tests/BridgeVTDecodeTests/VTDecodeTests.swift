import XCTest
@testable import BridgeVTDecode
import BridgeDemux

/// P-A5 E2/E4: VT decoder wrapper tests.
///
/// What is asserted where (labeled, per packet):
///  - This package owns (owner split, P-A5 two workers): the protocol
///    surface (FrameDecoder/DecodedFrame/DecoderError), SoftwareStubDecoder,
///    PixelDigest, the fixtures/oracles, the demux->decoder pipeline tests
///    and the digest assertions. VTFrameDecoder, the avcC/hvcC extraction
///    helper and the .missingConfiguration refusal are the sibling worker's
///    package; the shared protocol surface was passed to them verbatim.
///  - This host (Linux): typed stub refusal everywhere, demux->decoder
///    pipeline boundary, fixtures vs ffprobe packet/frame oracles (exact
///    rationals), reorder grounding, digest-function determinism. No
///    native decode is claimed or counted.
