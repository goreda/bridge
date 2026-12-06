import XCTest
@testable import BridgeDemux

/// P-A1-R1: malformed-container safety and reopen-state regression.
///
/// Two layers for every crafted fixture:
///  1. In-process: open()/next() throw a *named* DemuxError (never a trap).
///  2. Subprocess: the BridgeDemuxProbe executable is fed the same bytes in a
///     disposable process; exit status must be 0 with an "ERROR ..." line -
///     a fatal-error trap or OOM kill would surface as a nonzero status.
///     Probe runs are wrapped in `ulimit -v` so an allocation explosion is
///     contained and shows up as a kill instead of destabilizing the host.
///
/// The reopen tests open a good stream, drain packets, then attempt to open
/// a malformed one: the reopen must throw the named error, and next() must
/// afterwards throw (no packets from the previous stream may leak through).
