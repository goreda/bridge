"""An independent reference: a deliberately dumb linear scan. It imports nothing from the engine and
shares no helper with it, so agreement between the two is evidence and not a tautology."""


def reference_answer(cues, pts):
    drawn = "NONE"
    drawn_start = None
    drawn_track = None
    suppressed = []
    # First pass: which cues cover the point, written out inline, no helper.
    for cue in cues:
        track = cue[0]
        start = cue[1]
        end = cue[2]
        text = cue[3]
        if start <= pts and pts < end:
            if drawn_start is None:
                drawn, drawn_start, drawn_track = text, start, track
            elif start > drawn_start or (start == drawn_start and track < drawn_track):
                suppressed.append((drawn_track, drawn))
                drawn, drawn_start, drawn_track = text, start, track
            else:
                suppressed.append((track, text))
    if drawn == "NONE":
        return "NONE", "NONE"
    # Second pass: name the losers in track order, written out inline again.
    order = sorted(suppressed)
    sup = "|".join(name for _track, name in order) if order else "NONE"
    return drawn, sup
