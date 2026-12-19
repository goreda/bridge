CARD - independent measurement, no engine verdict in it

TITLE: How far may a captured contour arc bow before a straight span stops being that contour's own edge?

QUESTION: Take closed contours as they come out of a raster capture. Between two points that a fitter would keep as span endpoints, the contour arc has interior samples. Measure the perpendicular bow of that arc from its chord. The question is not "what threshold should be used" - it is "what does the bow distribution actually look like on real captured glyph contours, and how much of it sits above the capture tolerance".

RULER (one, stated, nothing else allowed):
- em 1000 units -> 512 px; canvas x[-400,1000], y[-400,1000]; 4x supersample; ink = coverage >= 0.5; no bbox normalisation; no per-glyph shift.
- contours are the captured ones; state the capture tolerance you used and where it came from.

OUTPUT (one TSV plus one summary block):
- rows: glyph, ring index, arc sample count, chord length px, max perpendicular bow px, arc length px
- summary: quantiles of bow (p50, p90, p99, max) for arcs of at least 4 samples; the count of arcs whose bow exceeds 1.0 px and 2.0 px; and the count of arcs whose bow exceeds 2.0 px while the chord is longer than 8 px.

ACCEPTANCE:
- the whole result must be reproducible from the ruler above alone, by someone who has only the ruler and the inputs;
- the report must name which input the contours came from and how the tolerance was chosen;
- if a requested quantity cannot be derived under this ruler, say so explicitly instead of substituting a different measure;
- do not use any engine verdict, receipt or threshold as an input.
