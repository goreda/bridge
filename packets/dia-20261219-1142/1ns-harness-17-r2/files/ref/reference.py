"""An independent reference: a deliberately dumb linear scan. It imports nothing from the engine and
shares no helper with it, so agreement between the two is evidence and not a tautology."""


def reference_answer(cues, pts):
    drawn = "NONE"
    drawn_start = None
    drawn_track = None
    drawn_index = None
    suppressed = []
    # First pass: which cues cover the point, written out inline, no helper.
    for index, cue in enumerate(cues):
        track = cue[0]
        start = cue[1]
        end = cue[2]
        text = cue[3]
        if start <= pts and pts < end:
            if drawn_start is None:
                drawn, drawn_start, drawn_track, drawn_index = text, start, track, index
            elif start > drawn_start or (start == drawn_start and track < drawn_track):
                suppressed.append((drawn_track, drawn_index, drawn))
                drawn, drawn_start, drawn_track, drawn_index = text, start, track, index
            else:
                suppressed.append((track, index, text))
    if drawn == "NONE":
        return "NONE", "NONE"
    # Second pass: name the losers in track order, and inside a track in file order. Written out
    # inline again, and never sorted by name: two losers on the same track keep the order they have
    # in the timeline.
    order = sorted(suppressed, key=lambda item: (item[0], item[1]))
    sup = "|".join(name for _track, _index, name in order) if order else "NONE"
    return drawn, sup
