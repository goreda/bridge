/// Deterministic TSV parity runner. Row order is always left then right.
/// Probe errors are captured per backend and reported in the status column;
/// `run` itself throws only for invalid runner inputs (non-finite seekTo).
