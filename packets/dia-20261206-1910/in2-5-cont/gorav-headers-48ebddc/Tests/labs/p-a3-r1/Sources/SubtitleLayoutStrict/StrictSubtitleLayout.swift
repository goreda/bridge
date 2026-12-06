// P-A3-R1: strict configuration validation layered on the unchanged P-A3
// FixedCellSubtitleLayout. Fails explicitly with named errors instead of
// producing layout boxes from unchecked configuration.
//
// Original P-A3 package is vendored byte-identical under Vendor/; this file
// is new in R1 and changes nothing in the original.

import Foundation
import SubtitleLayout

/// Named errors for unchecked configuration, raised before any box is made.
