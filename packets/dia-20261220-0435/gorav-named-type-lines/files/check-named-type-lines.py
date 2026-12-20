import os, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
target = os.path.join(root, "Sources/GorAVPlaybackCore/PlaybackCore.swift")
# The six names and lines are MAIN-SHA.txt's own claim, copied here so the claim has a checker.
claims = [("SeekBarrierOutcome", 116), ("SeekRefusal", 357), ("EndOfStreamRefusal", 541),
          ("PauseRefusal", 618), ("PaceAnchorRefusal", 681), ("PushOutcome", 1573)]
if not os.path.isfile(target):
    print(f"SCOPE FAIL: {target} is not there")
    sys.exit(1)
lines = open(target, encoding="utf-8", errors="replace").read().split("\n")
print(f"SCOPE file Sources/GorAVPlaybackCore/PlaybackCore.swift {len(lines)} lines, "
      f"{len(claims)} name/line claims from MAIN-SHA.txt")
print("SCOPE method a line scan at the named line only; the claim is that the name is declared "
      "exactly there, not somewhere in the file")
ok = bad = 0
for name, ln in claims:
    text = lines[ln - 1] if ln - 1 < len(lines) else ""
    if name in text:
        ok += 1
        print(f"OK {name} at {ln}")
    else:
        found = [i + 1 for i, l in enumerate(lines) if name in l]
        print(f"line drift {name} expected {ln} found {found[:3] or 'nowhere'}")
        bad += 1
print(f"{'LINES_OK' if bad == 0 else 'LINES_FAIL'} {ok}/{len(claims)}")
sys.exit(0 if bad == 0 else 1)
