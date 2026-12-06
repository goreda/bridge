import Foundation

/// r15 converter variant (design, never compiled by its author before the owner's Mac run).
/// yuv420p -> RGBA, BT.601 limited range, same integer matrix as YUV420Converter, but chroma is
/// reconstructed by bilinear interpolation: co-sited LEFT horizontally (even luma column x=2k uses
/// chroma k, odd x averages chroma k and k+1), CENTER vertically (row 2j weights 1/4 chroma j-1 and
/// 3/4 chroma j, row 2j+1 weights 3/4 chroma j and 1/4 chroma j+1). Edges clamp. All integer:
/// horizontal pass H = 2*c (even x) or c[k]+c[k+1] (odd x), vertical pass (a*H1 + b*H2 + 4) >> 3.
/// The existing YUV420Converter is unchanged; this is an additional type, kept in the frame-dump target.
