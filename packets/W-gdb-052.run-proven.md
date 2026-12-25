# W-gdb-052 195b-B10 music mode classification + artwork identity: consuming pin (identity/classification-only scope)
state: candidate
solver lab: 1nstinct
reviewer lab: unclaimed
id: W-gdb-052

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
music mode classification and artwork presence (195b-B10) need a pinned session/identity seam; without it audio-only files mis-present and artwork presence is guessed from unrelated signals.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0287/B10; the lab module implements against the pinned interface below.

## expected behaviour
a music-mode module on the pinned inventory surface, IDENTITY/CLASSIFICATION ONLY: MediaInventory.Track.isAttachedPicture marks artwork tracks (pinned); a music session is typed when the inventory has audio and NO non-attached-picture video track (attached-picture artwork tracks do not count as video for this rule); artwork is reported as PRESENCE IDENTITY only (which track index carries the attached picture + its declared codec string from the pinned Track fields); artwork absence stays nil; the session surface reports music mode through existing inventory/session types (additive reporting only). Artwork BYTE extraction is explicitly OUT OF SCOPE for this packet: at pin 2112af0d there is no pinned track-bytes read API (verified: CFFmpeg/shim.h exposes no av_read_frame/packet read wrapper and no artwork reader exists in the adapter tree), so no honest read(trackIndex...) contract, lifetime rule or caller excerpt can be pinned here; extraction needs a future packet that pins a real read contract plus source fixture first. The module must NOT invent one.

## exact call site and interface
MediaInventory.swift (pinned excerpt) is the inventory seam; the module consumes the inventory and session metadata; delivery as module code + kits/b10-music-pin/ fixtures.

## behaviour that must not change
MediaInventory field semantics (language/title/isDefault/isAttachedPicture) untouched; artwork never synthesized; no artwork byte API is invented (identity/classification only).

## acceptance test (from the product repo)
python3 kits/b10-music-pin/check.py kits/b10-music-pin/fixtures.json exits 0; the three golden containers map to their typed session/artwork-identity outcomes.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVFFmpegAdapter/MediaInventory.swift (sha256 bbc46476, lines 11-45 of 210)
```swift id=source1
[product source removed 2026-12-25: 30 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: 1nstinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"container": "audio-only mp4 with attached picture", "expect": "music session typed (no NON-attached-picture video track); artwork presence = identity of the attached-picture track (index + declared codec); no byte extraction"}, {"container": "audio-only, no picture", "expect": "music session typed; artwork presence nil (honest absence)"}, {"container": "video(non-attached)+audio", "expect": "not a music session (non-attached-picture video present); artwork presence still reported as identity if an attached-picture track exists"}]
```

```python id=kit1
[product source removed 2026-12-25: 43 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"name": "audio-plus-artwork", "tracks": [
   {"index": 0, "kind": "audio", "codec": "flac", "isDefault": true},
   {"index": 1, "kind": "video", "codec": "mjpeg", "isAttachedPicture": true}],
  "expect": {"musicSession": true, "artwork": {"index": 1, "codec": "mjpeg"}}},
 {"name": "audio-only", "tracks": [
   {"index": 0, "kind": "audio", "codec": "mp3", "isDefault": true}],
  "expect": {"musicSession": true, "artwork": null}},
 {"name": "audio-plus-real-video", "tracks": [
   {"index": 0, "kind": "video", "codec": "h264", "isDefault": true},
   {"index": 1, "kind": "audio", "codec": "aac"}],
  "expect": {"musicSession": false, "artwork": null}}
]

```

```text id=actual_run_log
PASS audio-plus-artwork music=True artwork=(1, 'mjpeg')
PASS audio-only music=True artwork=None
PASS audio-plus-real-video music=False artwork=None
PASS negative control: mutated expectation fails (row changed to {'musicSession': False, 'artwork': None})
b10-music-pin: 3/3 rows PASS
```
