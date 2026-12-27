"""The stub set's identity, and the stub module directory's own record of which set built it.

Two questions this file answers from evidence rather than from a command line:

  * which set is this?  `set_identity` hashes every file's path and bytes. A name is not an identity: on
    2026-12-25 `gor-stubs-20261226a` existed as `ff9326511ffb` in one clone and `430ae91a73f5` in the
    landed tree, differing only in a delta table, so a pin written as a name pointed at two sets.

  * which set did the measurement use?  `verify_stubmod` reads the BUILD-STAMP the builder writes into the
    stub module directory. On 2026-12-25 a per-file run was handed a directory of modules compiled from the
    OLD set while `--stubs` named the new one; the run printed the new set's name and sha1 in its provenance
    line and measured 1432, a number belonging to the old set. The answer has to come from the compiled
    modules, not from the argument (main, 2026-12-25).
"""
import hashlib
from pathlib import Path

STAMP = "BUILD-STAMP"
STALE = "STALE"


def set_identity(base):
    """(file count, sha1) over every file under `base`, path and bytes both hashed.

    Path and size are not an identity: two sets whose files differ in content but not in length would hash
    the same, and a provenance line claiming both hosts measured one set would be an assertion nobody can
    check.
    """
    base = Path(base)
    h = hashlib.sha1()
    files = 0
    if base.is_dir():
        for f in sorted(base.rglob("*")):
            if f.is_file():
                files += 1
                h.update(("%s\x00" % f.relative_to(base)).encode())
                h.update(f.read_bytes())
                h.update(b"\x00")
    return files, h.hexdigest()[:12]


def read_stamp(stubmod):
    """The stamp as a dict, or None when the directory carries none."""
    p = Path(stubmod) / STAMP
    if not p.is_file():
        return None
    out = {}
    for line in p.read_text(errors="replace").splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            out[k.strip()] = v.strip()
    return out


def verify_stubmod(stubmod, stubs):
    """(ok, message): do these compiled stub modules belong to this set?

    A directory with no stamp is refused rather than trusted: "no stamp" and "stamp says another set" are
    different sentences, and both are reasons not to measure.
    """
    stubmod = Path(stubmod)
    if (stubmod / STALE).is_file():
        return False, ("the stub module directory %s is marked STALE: %s" % (
            stubmod, " ".join((stubmod / STALE).read_text(errors="replace").split())))
    stamp = read_stamp(stubmod)
    if stamp is None:
        return False, ("the stub module directory %s carries no %s, so which set built it is unrecorded; "
                       "build it with `rig/apptarget --stubs-only --stubs <set> --stub-modules %s`"
                       % (stubmod, STAMP, stubmod))
    files, sha1 = set_identity(stubs)
    got = stamp.get("stubs_sha1", "")
    if not got:
        return False, ("the %s in %s records no stubs_sha1 (it predates identity recording), so the set it "
                       "was built from cannot be checked against %s" % (STAMP, stubmod, stubs))
    # A set that did not finish building is refused whatever its sha1 says: the modules that DID build
    # carry the set's identity, so a sha1 match is not evidence that the set is whole. Measured
    # 2026-12-27: a stub edit left AppKit unbuildable, 29 of 34 modules built, and the stamp's sha1
    # matched the set - only the status line distinguished it.
    if stamp.get("status", "") != "ok":
        return False, ("the stub set did not finish building: %s in %s says status=%s (%s); rebuild with "
                       "`rig/apptarget --stubs-only --stubs %s --stub-modules %s`"
                       % (STAMP, stubmod, stamp.get("status", "unrecorded"),
                          stamp.get("note", "no note"), stubs, stubmod))
    if got != sha1:
        return False, ("the stub set changed: the modules in %s were built from sha1 %s (%s), and the set at %s "
                       "is sha1 %s now - rebuild with `rig/apptarget --stubs-only --stubs %s --stub-modules %s`, "
                       "because a number measured with the old modules would name a set they were not compiled "
                       "from" % (stubmod, got, stamp.get("stubs", "path unrecorded"), stubs, sha1, stubs, stubmod))
    return True, "built from %s sha1 %s (%d files)" % (stubs, sha1, files)
