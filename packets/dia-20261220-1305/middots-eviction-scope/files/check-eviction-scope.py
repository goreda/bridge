#!/usr/bin/env python3
# middots-eviction-scope: the LRU cap in recPut reads the whole store and deletes any record but the one just
# written, with no scope test - so a write under one profile can delete another profile's unconfirmed record.
import sys
from pathlib import Path

tree = Path(sys.argv[1])
host = tree / "sync.js"
if not host.is_file():
    print("REFUSED no sync.js under %s" % tree)
    print("CHECKS middots-eviction-scope checks=1 pass=0 fail=1")
    sys.exit(1)
lines = host.read_text(encoding="utf-8", errors="replace").splitlines()
n = len(lines)
fails = 0
checks = 0


def at(i):
    return lines[i - 1] if 1 <= i <= n else ""


def hits(needle):
    return [i + 1 for i, l in enumerate(lines) if needle in l]


def check(name, ok, detail=""):
    global fails, checks
    checks += 1
    if not ok:
        fails += 1
    print("CHECK %s %s%s" % (name, "PASS" if ok else "FAIL", (" " + detail) if detail else ""))


check(
    "cap_constants",
    "REC_MAX = 50" in at(65) and "REC_BYTES = 2000000" in at(65) and "'middots-recovery'" in at(65),
    "line=65",
)

check(
    "store_read_unfiltered",
    "st.getAll()" in at(117) and "scope" not in at(117) and "recAll = () =>" in at(117),
    "line=117",
)

check(
    "cap_reads_whole_store",
    "await recAll()" in at(104) and "scope" not in at(104),
    "line=104",
)

loop_scope = [i for i in range(107, 114) if "scope" in at(i)]
check("loop_body_names_no_scope", loop_scope == [], "scope_lines_in_loop=%s" % loop_scope)

check(
    "loop_skips_only_own_piece",
    "r.pieceId === rec.pieceId" in at(109) and "continue" in at(109),
    "line=109",
)

check("delete_has_no_scope_test", "st.delete(r.pieceId)" in at(110) and "scope" not in at(110), "line=110")

check("put_is_scoped", at(100).strip() == "rec.scope = scope;", "line=100")

check("promise_says_untouched", "unseen, untouched" in at(67), "line=67")

dels = hits("st.delete(")
check(
    "only_other_delete_is_scoped",
    dels == [110, 131] and "cur.scope === scope" in at(131),
    "delete_lines=%s" % dels,
)

leave_block = "".join(at(i) for i in range(322, 330))
check(
    "leave_keeps_the_store",
    "function leave()" in at(322) and "REC_DB" not in leave_block and "deleteDatabase" not in leave_block,
    "leave_lines=322-329",
)

check("no_store_wipe_anywhere", hits("indexedDB.deleteDatabase") == [], "wipes=%s" % hits("indexedDB.deleteDatabase"))

print("CHECKS middots-eviction-scope checks=%d pass=%d fail=%d" % (checks, checks - fails, fails))
sys.exit(0 if fails == 0 else 1)
