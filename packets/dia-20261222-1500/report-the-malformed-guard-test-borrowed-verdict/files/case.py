"""A synthetic admission decision: nine facts in, admit or a named refusal out.

The malformed-name guard runs first, so a malformed name is refused by its own
rule. With CASE_MUTANT=names-off that guard is gone and the other rules still
answer, so four of the reviewed rows keep the same verdict for a different
reason. This is the case, not the product tree.
"""
import os

CONTAINERS = ("mov,mp4,m4a,3gp,3g2,mj2", "matroska,webm", "mpegts")
VIDEO = ("h264", "hevc", "av1")
AUDIO = ("aac", "pcm_s16le", "mp3", "ac3")
MUTANT = os.environ.get("CASE_MUTANT", "")


def decide(container, video_codec, video_count, audio_count, other_count,
           subtitle_count, audio_codec, source, url):
    if MUTANT != "names-off":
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
    if audio_count >= 1 and audio_codec not in AUDIO:
        return ("reject", "muxed-audio-profile")
    if video_count != 1:
        return ("reject", "video-count")
    if video_codec not in VIDEO:
        return ("reject", "video-codec-not-admitted")
    return ("admit", "admitted")


M = "mov,mp4,m4a,3gp,3g2,mj2"
CASES = [
    ("M1", ("", "h264", 1, 0, 0, 0, None, "local", None), "reject", "malformed-name"),
    ("M2", ("   ", "h264", 1, 0, 0, 0, None, "local", None), "reject", "malformed-name"),
    ("M3", (M, "", 1, 0, 0, 0, None, "local", None), "reject", "malformed-name"),
    ("M4", (M, "h264", 1, 1, 0, 0, "", "local", None), "reject", "malformed-name"),
    ("M5", (M, "h264", -1, 0, 0, 0, None, "local", None), "reject", "malformed-count"),
    ("M6", (M, "h264", 1, -1, 0, 0, None, "local", None), "reject", "malformed-count"),
    ("M7", (M, "h264", 1, 0, -1, 0, None, "local", None), "reject", "malformed-count"),
    ("M8", (M, "h264", 1, 0, 0, -1, None, "local", None), "reject", "malformed-count"),
    ("R1", (M, "h264", 1, 0, 0, 0, None, "local", None), "admit", "admitted"),
    ("R2", ("wav", "h264", 1, 0, 0, 0, None, "local", None), "reject", "container-not-admitted"),
]


def rows():
    for cid, facts, want, want_rule in CASES:
        got, rule = decide(*facts)
        yield cid, got, rule, want, want_rule


if __name__ == "__main__":
    import sys
    if "--dump" in sys.argv:
        for cid, got, rule, want, want_rule in rows():
            print("%s verdict=%s rule=%s" % (cid, got, rule))
    else:
        print("this file is the mechanism, not a test; run files/weak.py or run.sh")
