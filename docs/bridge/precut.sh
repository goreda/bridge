#!/bin/sh
# Run every check that must be green BEFORE a card is cut. Red here means: do not cut.
#
# Why this exists: `queue-shape-check.py` was written and then, on the very next cut, the new row was
# written with four cells instead of five. The check worked - it just was not in the routine, so the
# first person to see the red was somebody else, in another repo, after the patch was delivered. A check
# that runs after delivery is a report, not a check.
#
# Usage (from the repo root, before committing a cut):
#   sh docs/bridge/precut.sh in2-222:NewFile.swift [more names...]
#
# Exit 0 = green, cut. Anything else = do not cut.
set -e
# The product parse gate needs a Swift toolchain and nothing else. This box keeps one at a known path that is not on
# PATH by default, and a gate that only runs for the person who remembers the path has a missing input (main, 2026-12-24).
for _sw in /tmp/swift-6.0.3/usr/bin "$HOME/.swift-check/bin" /usr/local/swift/usr/bin; do
  if [ -x "$_sw/swiftc" ]; then PATH="$_sw:$PATH"; export PATH; break; fi
done
fail=0
# Gates that could not run here, and the reason each could not: they are named in the last line, they never
# count as a pass, and they never print as a finding (main, 2026-12-24).
NOTRUN=""
NOTRUN_N=0
notrun() { NOTRUN="$NOTRUN $1"; NOTRUN_N=$((NOTRUN_N+1)); }
# 2026-12-24 (main): `-e` cannot see a failing stage; only pipefail can, and pipefail is not portable to
# the documented `sh docs/bridge/precut.sh` invocation. So a gate's status is captured on the same line
# that runs it: rc=0; out=$(cmd) || rc=$?  then the report line, then [ "$rc" -eq 0 ] || fail=1.
# A pipeline whose last stage is tail/head/grep reports that stage's status, never the gate's.
#
# Every gate below reads one of these inputs. A gate whose input vanished prints a line and exits 0, so
# the inputs are asserted once, here, before the first gate runs (main, 2026-12-24: gates were green
# tonight with nothing read). CLAIMS.tsv is not in this list because taken-check.sh treats it as optional.
for _f in QUEUE-IN2TINCT.md; do
  [ -s "$_f" ] || { echo "PRECUT_NO_INPUT $_f is missing or empty, so no gate below has anything to read" >&2; exit 1; }
done
[ -d packets ] || { echo "PRECUT_NO_INPUT packets/ is missing, so no gate below has anything to read" >&2; exit 1; }
echo "== queue shape"
python3 docs/bridge/queue-shape-check.py QUEUE-IN2TINCT.md || fail=1
echo "== queue rows read their packet's manifest (count and digest)"
# 2026-12-21: the 0746 v4 cut rewrote the digest in eleven earlier queue rows. Every count stayed right, so
# the count half was green and nothing read a digest at all. A green that only means "the count is right" is
# not a green: this now compares each row's digest with the MANIFEST.tsv in the packet directory itself.
# 2026-12-22: this now also reads the packet's own bytes (manifest byte column + manifest size == every file
# the packet holds), scoped with --changed to the cut in hand so four drifted 2026-12-20 packets do not make
# every later cut red; the whole-tree run reports them as a finding instead.
python3 tools/check-queue-manifest-counts.py --changed || fail=1
# Where each gate's verdict lives, and that precut runs nothing without a row saying so. The syntax gate writes into the tree
# it measures (goreda/instinct), every other gate prints to this run, and a reader should never have to guess which.
python3 tools/check-gate-artefacts.py || fail=1
python3 tools/test-check-gate-artefacts.py >/dev/null || fail=1
echo "== trailing whitespace in the queue"
if grep -n ' $' QUEUE-IN2TINCT.md; then echo "FAIL: trailing whitespace above" >&2; fail=1; else echo "ok   no trailing whitespace"; fi
echo "== file names are free (rule 71)"
if [ "$#" -gt 0 ]; then sh docs/bridge/precut-file-check.sh "$@" || fail=1; fi
echo "== card shape (rules 160-164)"
python3 tools/check-card-shape.py || fail=1
# A card with no integrator and no target tree is a card whose return nobody lands: refused at the cut, where the
# name can still be found (main, 2026-12-25).
python3 tools/check-cut-integrator.py --changed || fail=1
# A card that names no product path and no private route gives the integrator nowhere to apply it: 35 of the 112
# returned-unlanded cards said exactly that (main, 2026-12-25).
python3 tools/check-card-product-path.py || fail=1
echo "== card privacy on the card text this cut adds or changes (rule 100.4)"
# The whole packets/ tree carries findings on cards that are already on the bridge, and rule 100.4 keeps their
# text, so a whole-tree run would be red forever and teach the desk to read past it. This reads the packets this
# cut touches, and it has three answers rather than two: nothing pending, or nothing pending on a path a cut writes
# (packets/, deliveries/, archive/gor), is NO_CUT_PENDING and green, because a tools-only round cuts nothing and a red
# there is a red about nothing; a pending cut path with no card text is red, because that is a cut that forgot its
# card (rule 129); a pending packet is scanned normally.
python3 tools/check-card-privacy.py --changed || fail=1
echo "== every file in the packet is the bytes its own MANIFEST.tsv names (main, 2026-12-22)"
# in2 measured this gap on 7ba42402: a green gate set proved the queue rows agreed with the manifest, not that the
# manifest agreed with the bytes on disk. tools/check-packet-manifest.py reads every row (byte count and sha256) and
# refuses a packet with an unlisted file - but it had no caller and no argument, so with none it passed in silence.
# It now runs on the packets this cut writes. A packet whose manifest lists product source removed later (every
# 2026-12-19 packet) would fail here, which is why this reads the cut's own directories, not the whole tree.
# Deliberate tolerance (main, 2026-12-24): the `git diff origin/main...HEAD` below fails in a tree with no
# origin/main, and the pipeline's status is sort's, so the failure is absorbed and the cut is derived from the
# other two queries. A tree with no origin/main has to be able to run; the cost is that a broken git reads as
# "no cut", which the cut-in-hand guard below refuses when args name a cut.
PKT_DIRS=$( { git diff HEAD --name-only --diff-filter=ACMR; git diff origin/main...HEAD --name-only --diff-filter=ACMR; git ls-files --others --exclude-standard; } | awk -F/ '$1=="packets" && NF>=3 {print $1"/"$2"/"$3}' | sort -u )
# A cut named on the command line that derives no packet directory means every gate below that reports
# NO_CUT or NOTHING is green over nothing. Refuse the shape instead of printing it (main, 2026-12-24).
if [ "$#" -gt 0 ] && [ -z "$PKT_DIRS" ]; then
  echo "PRECUT_NO_CUT_IN_HAND args named a cut but no packets/<card>/<cut> directory was derived, so a NO_CUT green below would measure nothing" >&2
  exit 1
fi
if [ -n "$PKT_DIRS" ]; then
  # The secret-scan receipt is derived from the packet, never written by hand: a hand-written list cannot disagree with
  # the tree it describes, it can only go stale, and this packet's receipt went on naming files that had left it. The scan
  # runs here, before the manifest is read, because it rewrites the receipt and that receipt's own row.
  for d in $PKT_DIRS; do
    [ -d "$d" ] || continue
    python3 tools/scan-packet-secrets.py "$d" --update-manifest || fail=1
  done
  # 2026-12-25 (main): the manifest is derivable from the packet's own files, so the cut regenerates it rather
  # than leaving the row set to drift - 785 UNLISTED rows came from files added after the cut, and 3 MISMATCH rows
  # from a manifest written before the last edit of the file it names. A packet whose card text names a payload it
  # does not hold is refused by name and the cut stops: that is a missing payload, not a manifest to rewrite.
  for d in $PKT_DIRS; do
    [ -d "$d" ] || continue
    python3 tools/regen-packet-manifest.py --write "$d" || fail=1
  done
  python3 tools/check-packet-manifest.py $PKT_DIRS || fail=1
  # The receipt a tool writes is a receipt the tool declares: a packet with no receipt row used to get the file and
  # no row, so the gate above read its own chain's output as UNLISTED (packet 0039, 2026-12-25 02:24).
  python3 tools/test-scan-packet-secrets.py >/dev/null || fail=1
else
  echo "PACKET_MANIFEST_NO_CUT_PENDING no pending packet, so no bytes to read"
fi

echo "== a card patch carries the change, not the private base (main, 2026-12-22)"
# in2 stopped a card whose public card.patch was a full-file replacement: 204 of its base's 219 lines carried back out,
# so a "source-free" packet published the owner's file line by line. The threshold: changed lines that already exist in
# the base must stay under 30%, and a patch that deletes more than half the base is a rewrite whatever its percentage says.
# The base bytes are never in a public packet, so this needs them from outside: set PATCH_BASE_DIR to a directory holding
# them (the desk's private drop) and every card.patch in the cut is measured; without it the line says UNMEASURED, which
# is not a pass and must be said in the report.
if [ -n "${PATCH_BASE_DIR:-}" ] && [ -n "$PKT_DIRS" ]; then
  ovl=0
  for d in $PKT_DIRS; do
    [ -f "$d/files/card.patch" ] || continue
    base=$(awk -F'\t' 'NR==2{print $1}' "$d/files/pins.tsv" 2>/dev/null | grep -oE '[A-Za-z0-9_./-]+\.(swift|sh)' | head -1)
    bf="$PATCH_BASE_DIR/$(basename "${base:-none}")"
    # 2026-12-31: the capture and the case cannot be two statements under `set -e`. `python3 ...` on its own is a
    # statement whose status is the gate's, so rc=1 (an overlap finding) and rc=2 (no base bytes) killed the run here
    # BEFORE the case could read them: on a cut that has a patch base, the overlap red never set ovl, the unmeasured
    # note never printed, and the run ended with no PRECUT verdict line - the same defect as the check-public-coordinates
    # line below, in the path that decides whether a card is cut. The status is captured on the guarded line, and a run
    # that could not measure is a named not-run rather than a line nobody counts.
    po_rc=0; python3 tools/check-patch-overlap.py --base "$bf" "$d/files/card.patch" || po_rc=$?
    case $po_rc in
      0) ;;
      1) ovl=1 ;;
      2) echo "PATCH_OVERLAP_UNMEASURED_NOTE $d (no base bytes for $base)"; notrun "check-patch-overlap.py:no base bytes for $base" ;;
      *) echo "PATCH_OVERLAP_UNMEASURED_NOTE $d (the gate exited $po_rc)"; notrun "check-patch-overlap.py:exit=$po_rc" ;;
    esac
  done
  [ "$ovl" -eq 0 ] || fail=1
elif [ -z "$PKT_DIRS" ]; then
  echo "PATCH_OVERLAP_NO_CUT_PENDING no pending packet, so no card.patch to measure"
else
  echo "PATCH_OVERLAP_UNMEASURED PATCH_BASE_DIR is not set, so no card.patch was measured against its base"
fi
echo "== the parse gate, and the sentence that keeps it from being read as a typecheck"
# The population check first, and it needs nothing: a manifest that has stopped covering a file is the one failure a parse
# gate cannot report, because it passes over exactly the files it does not read. This runs whether or not a toolchain exists.
python3 rig/syntaxgate --tree . --manifest rig/syntaxgate-manifest.txt --check-manifest --exclude snapshots || fail=1
# The product parse gate's home is this rig (owner order 2026-12-25 00:56: "derleme isleri icin kopru reposunda rig
# yaptik"). Its population is generated here, at run time, from the ref of the tree this run is handed: a file list
# kept in this repository would be the product's own layout copied into a public tree, and a list typed by hand
# silently stops covering a file nobody added to it. Both the tree and the scope it is measured over come from the
# run, never from a path written down here; a run with no product source says so and goes red rather than measuring
# whatever tree happens to sit at some path. The list is read from the ref while the parse walks the working tree, so
# an uncommitted file is UNLISTED and a line whose file is gone is STALE - a drift is red and names the file, and the
# fix is to look at the drift, not to edit the list.
PR="${INSTINCT_REPO:-}"
PS="${INSTINCT_SCOPE:-}"
if [ -z "$PR" ] || [ -z "$PS" ]; then
  echo "SYNTAXGATE_PRODUCT_NOT_RUN no product source given (INSTINCT_REPO and INSTINCT_SCOPE name the tree and the scope it is measured over), so the product parse gate did not run"
  fail=1
elif [ ! -d "$PR/.git" ]; then
  echo "SYNTAXGATE_PRODUCT_NOT_RUN INSTINCT_REPO is not a git clone, so no ref could be read and the product parse gate did not run"
  fail=1
else
  PM=$(mktemp)
  # syntaxgate refuses a list that declares no scope, because a list without one cannot tell a file it meant to read
  # from a file it forgot. The scope line is the one the run was given, and the tree is named by the path the run was
  # given - neither is written down in this repository.
  { printf '# scope: %s\n' "$PS"; git -C "$PR" ls-tree -r --name-only HEAD -- "$PS" 2>/dev/null | grep '\.swift$' || true; } > "$PM"
  PN=$(grep -vc '^#' "$PM" 2>/dev/null || true)
  if [ "${PN:-0}" -eq 0 ]; then
    echo "SYNTAXGATE_PRODUCT_NOT_RUN the scope INSTINCT_SCOPE names carries no .swift file at that tree's HEAD, so the product parse gate did not run"
    fail=1
  else
    python3 rig/syntaxgate --tree "$PR" --manifest "$PM" --check-manifest || fail=1
  fi
fi
# The list is removed after the parse above has had it. A run with no product source leaves PM empty, the parse half
# is skipped, and the population half has already gone red, so the run cannot pass with nothing measured.
[ -n "${PM:-}" ] && rm -f "$PM"
# rig/syntaxgate needs a Swift toolchain and nothing else - no SDK, no Apple frameworks - so it can run on a box that cannot
# build the product. It prints what it catches, what it cannot catch, and that a parse pass is not a typecheck, with every
# verdict. When there is no toolchain it says so; a gate that did not run is not a pass.
if command -v swiftc >/dev/null 2>&1 || [ -n "${SWIFT_HOME:-}" ]; then
  python3 rig/syntaxgate --tree . --manifest rig/syntaxgate-manifest.txt --selfcheck || fail=1
  # The parse itself needs a toolchain, so it lives here and not with the population check above. The list is the one
  # that check generated from the ref, so the parse measures exactly the population just verified.
  if [ -n "${PM:-}" ]; then
    python3 rig/syntaxgate --tree "$PR" --manifest "$PM" --selfcheck || fail=1
  fi
else
  # The product parse gate has a home on gdb-mac and writes its verdict into the tree it measures, goreda/instinct, at
  # docs/bridge/SYNTAX-GATE.txt. This box may hold no route to that file, and a box with no route is not a gate that did not
  # run: it is a record this box cannot read. Three states, three sentences - a record that is missing is red, a record this
  # box cannot reach is not this run's verdict, and either way the line names the route that would read it. The route is also
  # in docs/bridge/GATE-ARTEFACTS.tsv, so the next reader does not have to guess which repo to look in.
  # 2026-12-25 (desk order): no default path. A gate that falls back to a local working copy measures whatever tree
  # sits at that path, and on a box without one it reads a route nobody chose and reports it as the record. The product
  # source is given by the run or the gate goes red with its reason.
  SG_REPO="${INSTINCT_REPO:-}"
  if [ -z "$SG_REPO" ]; then
    echo "SYNTAXGATE_NOT_RUN no product source given (INSTINCT_REPO unset), so there is no record route to read and nothing was measured"
    # Red, and still counted as a gate that did not run: a reader who sees the red must not lose the fact that nothing
    # was measured, and the summary line is where this tree says how many gates that was.
    notrun "syntax-gate(instinct tree)"
    fail=1
  else
    # 2026-12-23: absence in a working tree is not absence at the ref. A clone that exists but is behind reports the
    # record missing and turns a green gate red - a box reading a stale checkout is reporting on its checkout, not on
    # the tree. So the record is read from the ref first, and only a ref that carries no record at all is a record
    # never written.
    SG_FILE="$SG_REPO/docs/bridge/SYNTAX-GATE.txt"
    SG_TMP=""
    if [ -d "$SG_REPO/.git" ]; then
      SG_TMP=$(mktemp)
      if git -C "$SG_REPO" show origin/main:docs/bridge/SYNTAX-GATE.txt > "$SG_TMP" 2>/dev/null; then
        SG_FILE="$SG_TMP"
      else
        rm -f "$SG_TMP"; SG_TMP=""
      fi
    fi
    if [ -n "$SG_FILE" ] && [ -f "$SG_FILE" ]; then
      SG=$(grep -m1 -E '^SYNTAXGATE_(RAN|NOT_RUN)' "$SG_FILE" 2>/dev/null || true)
      if [ -z "$SG" ]; then
        echo "SYNTAXGATE_NOT_RUN the record at $SG_FILE carries no verdict line, so no parse was reported"
        fail=1
      else
        # A recorded verdict is not this run's verdict (main, 2026-12-24). Printed bare, "SYNTAXGATE_RAN swiftc=..."
        # reads as a parse that happened here; it did not - this box has no toolchain and is quoting another box's
        # record. So the line names itself as recorded and names where it came from, and the verdict is still read.
        echo "SYNTAXGATE_RECORDED source=$SG_FILE not-this-run: this box has no swiftc, so the line below is another box's parse of the tree it measured"
        case "$SG" in
          SYNTAXGATE_NOT_RUN*)
            # 2026-12-24: this printed "ran and did not parse" for a record that says NOT_RUN, on a box with no swiftc.
            # A gate that did not run is not a red finding either - it is a gate that did not run, named with its
            # reason and its source, and it cannot satisfy a gate.
            echo "NOT_RUN syntax-gate: the record says '$SG', recorded at $SG_FILE by another box; this run has no swiftc and measured nothing"
            notrun "syntax-gate(instinct tree)" ;;
          *errors=0*) : ;;
          *)
            echo "SYNTAXGATE_RED the product parse gate reported parse errors - the line above is the verdict"
            fail=1 ;;
        esac
      fi
    elif [ -d "$SG_REPO/.git" ]; then
      echo "NOT_RUN syntax-gate: no verdict record at $SG_REPO/docs/bridge/SYNTAX-GATE.txt, in the working tree or at origin/main; the gate has written none at this ref"
      notrun "syntax-gate(instinct tree)"
    else
      echo "NOT_RUN syntax-gate: it writes docs/bridge/SYNTAX-GATE.txt on goreda/instinct main and this box has no clone at $SG_REPO, so there is nothing to read and nothing was measured"
      notrun "syntax-gate(instinct tree)"
    fi
    [ -n "$SG_TMP" ] && rm -f "$SG_TMP"
  fi
fi
echo "== the claim's fields are read by the checker (rule 177)"
# Rule 177 is a gate, and this is where it runs: every packet this cut adds or changes must carry
# files/claim-fields.txt, and every field on that list must appear in the card's own checker. A field the claim
# names and the checker never reads is the shape that cost nine re-cut rounds on 2026-12-21.
# 2026-12-22 (main's ruling): rule 177 binds a card the cut CREATES, or one whose CLAIM TEXT the cut changes.
# A packet whose manifest was re-measured, and whose card text was not touched, is not a card this cut is making
# a claim about - the same defect as a receipt gate that read every row as a new claim. So this list is the
# packets whose SPEC.md this cut adds or changes, and a manifest-only repair does not enter it.
CLAIM_DIRS=$( { git diff --name-only --diff-filter=AM HEAD -- 'packets/*/SPEC.md'; git diff --name-only --diff-filter=AM origin/main...HEAD -- 'packets/*/SPEC.md'; git ls-files --others --exclude-standard -- 'packets/*/SPEC.md'; } | awk -F/ '$1=="packets" && NF>=3 {print $1"/"$2"/"$3}' | sort -u )
if [ -n "$CLAIM_DIRS" ]; then
  python3 tools/check-claim-fields.py $CLAIM_DIRS || fail=1
else
  echo "CLAIM_FIELDS_NO_CUT_PENDING no pending packet, so no claim to read"
fi
echo "== a receipt names the image it measured (acceptance side, 2026-12-21 14:23)"
# A receipt belongs to a byte image, not to a card name. 1355 interval-walk was re-cut inside the hour after its
# acceptance, and that acceptance only holds against the new bytes; unreadable-status was re-cut too but its bytes
# did not move, so its acceptance stood. A line that names only the card cannot tell those two apart. This reads the
# receipt lines this cut adds or changes and refuses one that does not carry the sha256 of the packet MANIFEST it
# measured, or that carries a digest this packet's MANIFEST.tsv has never had.
python3 tools/check-receipt-manifests.py --changed || fail=1
python3 tools/check-spec-absolutes.py --changed || fail=1
python3 tools/check-spec-location.py --changed || fail=1
sl_rc=0; sl_out=$(python3 tools/check-spec-location.py --all) || sl_rc=$?
printf '%s\n' "$sl_out" | tail -1
[ "$sl_rc" -eq 0 ] || fail=1
python3 tools/check-spec-location.py --packet || fail=1
python3 tools/check-feed-coordinates.py || fail=1
echo "== a returned row names where it landed (rule 186, 2026-12-23 03:10)"
python3 tools/check-returned-landing.py || fail=1
python3 tools/test-check-receipt-manifests-rule188.py >/dev/null || fail=1
python3 tools/test-check-returned-landing.py >/dev/null || fail=1
echo "== a landed row carries its own coordinates (2026-12-27, after in2-226)"
# A row said `landed` with an empty verdict_source, target_tree, integrator and verified_at, and a note that
# said the card was retired. Every gate asked about the verification type; none asked whether the row says
# who landed it, where and when. This one asks the shape.
python3 tools/check-landed-schema.py || fail=1
echo "== a card packet carries a landing target (rule 187, 2026-12-23 03:15)"
python3 tools/check-landing-target.py || fail=1
python3 tools/check-dangling-landing-label.py || fail=1
bash tools/tests/dangling-label/run.sh >/dev/null || fail=1
python3 tools/check-packet-no-base-bytes.py || fail=1
python3 tools/test-check-packet-no-base-bytes.py >/dev/null || fail=1
nb_rc=0; nb_out=$(python3 tools/check-packet-no-base-bytes.py --all) || nb_rc=$?
printf '%s\n' "$nb_out" | tail -1
[ "$nb_rc" -eq 0 ] || fail=1
# check-verdict-targets.py is out of precut until the right workflow path is named (main, 2026-12-24).
# Its default input is .github/workflows/gor-full-tests.yml, which does not exist in this repo, so every
# run would print VERDICT_TARGETS_NO_INPUT; it returns 3 on a missing input now and goes back in when
# the path is known.
python3 tools/check-packet-carries-base.py $CLAIM_DIRS || fail=1
python3 tools/test-check-packet-carries-base.py >/dev/null || fail=1
# 2026-12-23: --ref reads origin/main...HEAD, and the desk commits its cuts straight to main, so a desk-side
# cut is never in that diff and this gate printed CUT_QUEUED_NO_CUT over one that had no queue row. --window 24
# reads every cut directory stamped inside the last day, wherever it was committed. At 48 h it is also green;
# at 168 h it reports 85 historical rows, which is why the window is a day and not a week.
python3 tools/check-cut-is-queued.py --ref --window 24 || fail=1
python3 tools/test-check-cut-is-queued.py >/dev/null || fail=1
python3 tools/test-check-landing-target.py >/dev/null || fail=1
python3 tools/test-check-landing-target-bridge.py >/dev/null || fail=1
python3 tools/check-returns-row-shape.py || fail=1
python3 tools/test-check-returns-row-shape.py >/dev/null || fail=1

echo "== a return names its tree and its integrator, and words alone are not a return (rule 208)"
# 2026-12-23: 112 rows had returned and named no tree and no integrator; 111 of them were over 24 hours old and the
# oldest 105 hours, and nothing had failed, because nothing reads a cell that is empty. This reads it. The rows that
# were already there are listed by name in docs/bridge/RETURN-ROUTE-GRANDFATHERED.tsv and printed on every run, and
# that list may only shrink - a row that has been routed or has left the ledger makes this red until its entry goes.
python3 tools/check-return-route.py || fail=1
python3 tools/test-check-return-route.py >/dev/null || fail=1
echo "== every row's named commit carries its bytes, and every DISPATCH verdict names where it came from"
# 2026-12-23: commit 59c608467 rewrote a DISPATCH row so it would start with its state, and the verdict_source cell
# became a sentence ("see the returns ledger row for this card in the private record") instead of the sanctioned
# shape, either <file>:<line> or `private ledger <id>#<line>` coupled to a return-evidence= cell. This gate caught it
# and precut did not run this gate, so precut said GREEN over a row it had just written wrong. A check that only one
# seat runs is not a gate in front of the desk (main, 2026-12-23 12:51).
# Cost, measured at 4282a902b: about 9-12 s, almost all of it reading the three repositories' blobs.
echo "== a dispatched row names who cleared its public half, and when (rule 29, 2026-12-23)"
python3 tools/check-dispatch-clearance.py || fail=1
# The tool that DERIVES the clearance column is the tool that CHECKS it. Until 2026-12-24 precut ran the
# reader and never the writer, so a cell that disagreed with the table passed because nobody looked.
python3 tools/sync-clearance-column.py --check || fail=1
# A public row says what state a thing is in; it may not say where the bytes are held.
python3 tools/check-no-desk-locators.py || fail=1
# 2026-12-25: no default local working-copy path in a public repository. The two product trees are named by the run
# (GOR_REPO, INSTINCT_REPO); a run that names neither gets the NOT_RUN line below with its reason, never a
# measurement of whatever tree happens to sit at a path written down here.
GOR="${GOR_REPO:-}"
INST="${INSTINCT_REPO:-}"
if [ -d "$GOR/.git" ] && [ -d "$INST/.git" ]; then
  python3 tools/verify-croupier.py --gor-repo "$GOR" --instinct-repo "$INST" || fail=1
else
  # Two trees outside the repository: one is product source, one is a delivery tree, and neither can live in a public
  # clone. Without them the croupier's rows are still checked, but the cross-repository half is not measured at all -
  # so the gate is named as not run rather than passed or failed (main, 2026-12-24).
  MISSING=""
  [ -d "$GOR/.git" ] || MISSING="$MISSING gorav=$GOR"
  [ -d "$INST/.git" ] || MISSING="$INST"
  echo "NOT_RUN verify-croupier: no clone at$MISSING; the rows were not checked against the product trees"
  notrun "verify-croupier(gorav+instinct trees)"
fi
echo "== a row may not claim a landing it cannot name (rule, 2026-12-24)"
# A control, not a count: it prints one warning per row that says "landed" with an empty landing_commit,
# and exits 0, so the shape is visible on every precut run instead of passing silently.
python3 tools/check-landing-claim.py || fail=1
echo "== a landed row says what built it (2026-12-31)"
# check-landed-built.py was written on 2026-12-28 and called by nothing, so it fired on nothing: a gate with no
# caller is the same defect as a comment that names a cause the code never tests (main, 2026-12-31: wire it, do not
# delete it, and let a red hold a delivery instead of a push). Its inputs are the ledger and docs/LANDED-UNBUILT-*.tsv,
# both here, so the delivery path is where it belongs. rc 3 is "no build file in docs/": it could not measure, so it is
# counted as not run - never a pass, and never a finding about a row.
lbb_rc=0; lbb_out=$(python3 tools/check-landed-built.py 2>&1) || lbb_rc=$?
printf '%s\n' "$lbb_out" | tail -n 1
case $lbb_rc in
  0) ;;
  3) notrun "check-landed-built.py:no build file in docs/"; echo "NOT_RUN check-landed-built: no build file in docs/, so no landed row was asked what built it" ;;
  *) fail=1 ;;
esac
# 2026-12-24: both of these ended in `| tail -1`, so precut saw tail's exit status and never the gate's -
# a gate wired in as a comment, the same mistake rule 75 names. The pipe still trims the coordinate report's
# volume, but the status is now read from the command, not from tail.
# 2026-12-31: the capture and the test cannot be two statements under `set -e`. `pc_out=$(...)` alone is a statement
# whose status is the gate's, so a non-zero gate killed the script on that line before `[ $? -eq 0 ]` could run: the
# run stopped with rc=2 and never printed PRECUT GREEN or RED at all (measured on the tree at 26d7b5c91, both with
# and without the landed-built step added below). A check that dies before the verdict line is the same defect as a
# check nobody wired in. The status is captured on the guarded line, as every other gate here does.
pc_rc=0; pc_out=$(python3 tools/check-public-coordinates.py) || pc_rc=$?
[ "$pc_rc" -eq 0 ] || fail=1; printf '%s\n' "$pc_out" | tail -1
# 2026-12-25: the gate resolves a pin only in a repository the run names, so a run with no trees reports the pins it
# could not check and goes red. This line says which trees it was given, so that red is read as "no trees here" and
# not as a new defect in the rows (main, 2026-12-25 01:19).
echo "PIN_FOLLOWS trees GOR_REPO=${GOR_REPO:-<unset>} INSTINCT_REPO=${INSTINCT_REPO:-<unset>}"
python3 tools/check-pin-follows.py || fail=1
echo "== a card's public prose may not fingerprint the private code or place the change (2026-12-24)"
# SPEC.md was covered by check-spec-location.py; README.md and files/dependencies.txt were not, and the
# two holds of 2026-12-24 06:37 both lived there. Baselines may only shrink.
python3 tools/check-packet-public-language.py || fail=1
# Block 2536 item 6: no product source on the public bridge - a whole source file, a product diff, or a code
# block over 20 lines. It runs here, on our side, never on a self-hosted macOS runner.
python3 tools/check-bridge-no-source.py --changed || fail=1
# Rule 5 has two cases and they are cheap: a bare sha in a public row is refused, the same sha named as a pin is
# not (main, 2026-12-25 05:25). A pattern nobody tests is the blind spot it was written to close.
python3 tools/test-check-bridge-no-source-sha.py >/dev/null || fail=1
echo "== a packet that carries product source says which basis it travels under (2026-12-24)"
# The bridge is public and the product tree is not, so carrying source is publishing it. The owner's
# 2026-12-22 decision allows source with a lab card; this gate makes each new packet name that basis.
# Existing packets are baselined and the list may only shrink.
python3 tools/check-packet-product-source.py || fail=1
echo "== a packet is fit to be public, or it says why it is not (2026-12-25)"
# Clearance's three measures - the pin, the shape, the manifest - measure the packet's integrity, not whether its
# content may sit on a public bridge. On 2026-12-25 a card cleared green while its packet carried a product source
# file and its slice; the older no-source gate's language list stopped at .mjs, so a packet carrying .js passed it.
python3 tools/check-public-surface.py || fail=1
echo "== recorded / taken (rule 72)"
# This one is a GATE, not a report: if the counter itself cannot run, the cut does not happen. It used to
# end in `|| true`, which made the fourth gate a comment - the same mistake rule 75 names, one line down.
sh docs/bridge/taken-check.sh || fail=1
if [ "$fail" -ne 0 ]; then echo "PRECUT RED (repo-only gates; $NOTRUN_N gates not run:$NOTRUN) - do not cut" >&2; exit 1; fi
echo "PRECUT GREEN (repo-only gates; $NOTRUN_N gates not run:$NOTRUN)"

