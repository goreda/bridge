"""A synthetic admission decision: eight facts in, admit or a named refusal out.

The malformed guards run first; every other rule reads the facts after them. This
is the case the review card is about. It is not the product tree.
"""
CONTAINERS = ("mov,mp4,m4a,3gp,3g2,mj2", "matroska,webm", "mpegts")
VIDEO = ("h264", "hevc", "av1")
AUDIO = ("aac", "pcm_s16le", "mp3", "ac3")


def decide(container, video_codec, video_count, audio_count, other_count,
           subtitle_count, audio_codec, source, url, guards="all"):
    """guards="all" is the shipped rule; "none" removes the malformed block."""
    if guards == "all":
        for name in (container, video_codec, audio_codec):
            if name is not None and name.strip() == "":
                return ("reject", "malformed-name")
        for count in (video_count, audio_count, other_count, subtitle_count):
            if count < 0:
                return ("reject", "malformed-count")
    if source in ("remote", "iptv"):
        if not url:
            return ("reject", "scheme-missing")
        if not url.startswith(("http://", "https://")):
            return ("reject", "scheme-not-admitted")
    if container not in CONTAINERS:
        return ("reject", "container-not-admitted")
    if other_count != 0:
        return ("reject", "other-streams")
    if audio_count >= 1 and (audio_codec not in AUDIO):
        return ("reject", "muxed-audio-profile")
    if video_count != 1:
        return ("reject", "video-count")
    if video_codec not in VIDEO:
        return ("reject", "video-codec-not-admitted")
    return ("admit", "admitted")

CASES = [
    ("M1", ("", "h264", 1, 0, 0, 0, None, "local", None), "reject"),
    ("M2", ("   ", "h264", 1, 0, 0, 0, None, "local", None), "reject"),
    ("M3", ("mov,mp4,m4a,3gp,3g2,mj2", "", 1, 0, 0, 0, None, "local", None), "reject"),
    ("M4", ("mov,mp4,m4a,3gp,3g2,mj2", "h264", 1, 1, 0, 0, "", "local", None), "reject"),
    ("M5", ("mov,mp4,m4a,3gp,3g2,mj2", "h264", -1, 0, 0, 0, None, "local", None), "reject"),
    ("M6", ("mov,mp4,m4a,3gp,3g2,mj2", "h264", 1, -1, 0, 0, None, "local", None), "reject"),
    ("M7", ("mov,mp4,m4a,3gp,3g2,mj2", "h264", 1, 0, -1, 0, None, "local", None), "reject"),
    ("M8", ("mov,mp4,m4a,3gp,3g2,mj2", "h264", 1, 0, 0, -1, None, "local", None), "reject"),
    ("R1", ("mov,mp4,m4a,3gp,3g2,mj2", "h264", 1, 0, 0, 0, None, "local", None), "admit"),
    ("R2", ("wav", "h264", 1, 0, 0, 0, None, "local", None), "reject"),
]

def run(guards="all"):
    failures = 0
    for cid, facts, want in CASES:
        got, rule = decide(*facts, guards=guards)
        if got != want:
            failures += 1
            print("FAIL %s want=%s got=%s rule=%s" % (cid, want, got, rule))
        else:
            print("PASS %s got=%s rule=%s" % (cid, got, rule))
    print("RECEIPT cases=%d failures=%d" % (len(CASES), failures))
    return 0 if failures == 0 else 1

if __name__ == "__main__":
    import sys
    args = sys.argv[1:]
    kw = {}
    for a in args:
        k, _, v = a.partition("=")
        kw[k.lstrip("-")] = v if v else True
    if "no-scope" in kw:
        kw.pop("no-scope"); kw["scope"] = False
    if "__MAIN__" in kw:
        kw.pop("__MAIN__")
    sys.exit(run(**kw))
