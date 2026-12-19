// GorAVFirstFrameLine.swift (M1a): the first-frame line and its one-shot rule.
// Pure, Foundation only. Observation only: nothing here decides, delays or
// refuses a decode.
//
//   [gorav] first-frame ms=<one decimal>
//
// The number is the wall time from the open call's own start to the first frame
// the decoder DELIVERS to its caller. It is not the first frame decoded: a seek
// preroll decodes frames it never delivers, and a line counting those would
// report the film as faster than it is. One line per open; a reopened film
// prints it again. Nothing is printed when there is no honest number (no open
// mark, a reading that went backwards, non-finite or negative): silence beats
// an invented 0.0.
