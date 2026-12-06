// in2-3 family 4: ICtCp (ITU-R BT.2100-2) and delta E ITP (ITU-R BT.2124).
// Matrices per the Dolby ICtCp whitepaper (professional.dolby.com,
// ictcp_dolbywhitepaper_v071.pdf): integer-form BT.2020 RGB -> LMS,
// ST 2084 non-linearity, then ITP; metric = 720 * sqrt(dI^2 + 0.25 dCt^2
// + 0.25 dCp^2). Pure Float, Foundation only, no new imports.

import Foundation

