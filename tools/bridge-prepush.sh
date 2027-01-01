#!/usr/bin/env bash
# Run before every push. There is no skip.
#
# Why this exists: tools/check-bridge-privacy.py had a MESSAGE_ID class, a negative test and a rule saying a hit is
# a stop, and it was wired only into tools/mirror-return.sh. Nothing ran it on the path that writes RETURNS-*,
# QUEUE-*, docs/DISPATCH.tsv or DESK-RULES.md, so four passes over one paragraph looked at rows and never at the
# tree, and the owner's private message identifier reached a public file.
#
# Then this script decided whether to run by matching a list of ledger files, and on 2026-12-23 a placement push
# that wrote docs/CROUPIER.tsv printed PREPUSH_SKIP and ran nothing - a ledger push skipping the check the ledger
# rule exists for, with a line that reads like a status rather than a refusal.
#
# So the default is inverted. Every push is checked. The only paths that can pass unread are named exactly in
# EXEMPT_PATHS with the reason, and the list is printed on every run so it has to be defended. A push whose
# changed set cannot be determined is refused: nothing measured is not a pass (rule 129).
set +e +u +o pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 2

# Exact paths, one per line, each with its reason. No prefixes: a prefix would hide every new file under it.
EXEMPT_PATHS=""

# 2026-12-25 (main): the base is resolved ONCE, to a sha, and handed to every gate below as GATE_BASE_SHA and
# CUT_REF_RANGE=<sha>...HEAD. A ref name is not passed down, because a name can be stale: the croupier's clone had an
# origin/main 43 commits behind and check-cut-is-queued read 43 commits of other people's work as "this push" and
# printed five violations for cards that push never touched. And if the base does not resolve, no gate runs at all:
# one line, no count, exit 1. A gate that cannot resolve its base is red and prints no number - "could not resolve
# its base" is a distinct outcome from pass and from fail.
base_ref="${CUT_BASE_REF:-origin/main}"
# 2026-12-25 (main): a base read from a stale ref measures the wrong range and then reports a verdict about it. That
# happened twice today - the croupier's clone and this one - so the ref is refreshed before it is resolved, and the
# line says whether it was. A fetch that fails does not stop the run, because a clone with no network is not a lie;
# it changes what the line claims, and the line says so.
refreshed="not-refreshed (no push URL to fetch from)"
if [ -n "${BRIDGE_PUSH_URL:-}" ]; then
    if git fetch -q "$BRIDGE_PUSH_URL" "main:refs/remotes/origin/main" 2>/dev/null; then
        refreshed="refreshed now from the push URL"
    else
        refreshed="NOT refreshed: the fetch failed, so this base is this clone's own ref and may be behind"
    fi
fi
if ! base_sha=$(git rev-parse --verify --quiet "${base_ref}^{commit}"); then
    echo "PREPUSH_REFUSED base unresolved: $base_ref"
    echo "  no gate ran and no count is printed: a gate that cannot resolve its base has measured nothing."
    exit 1
fi
export GATE_BASE_SHA="$base_sha"
export CUT_REF_RANGE="$base_sha...HEAD"
echo "PREPUSH base $base_ref = $base_sha ($refreshed)"
touched=$( { git diff --name-only "$CUT_REF_RANGE"; git diff --name-only; git ls-files --others --exclude-standard; } | sort -u )
if [ -z "$touched" ]; then
    echo "PREPUSH_REFUSED no changed path: a push that measured nothing has not passed"
    exit 1
fi

exempt_hit=""
while IFS= read -r p; do
    [ -z "$p" ] && continue
    if printf '%s\n' "$EXEMPT_PATHS" | grep -Fxq "$p"; then exempt_hit="$exempt_hit $p"; fi
done <<< "$touched"

echo "PREPUSH checking $(printf '%s\n' "$touched" | wc -l | tr -d ' ') changed path(s)"
if [ -n "$exempt_hit" ]; then
    echo "PREPUSH exempt by name:$exempt_hit"
fi

# THE DEBT POPULATION TRAVELS WITH THE REPOSITORY (main, 2026-12-29 14:25). The unresolved-pin baseline used to be a
# number somebody had to run the gate to refresh, and a number nobody runs cannot say whether it grew. So the push path
# writes it: this runs before any check reads the tree, regenerates tools/dispatch-pins-unresolved-debt.tsv from the
# gate's own population, and commits it under its own message when it changed - the way archive/gor/tools/push-gate.sh
# commits its delivery and manifest rows at the head of its run.
#
# It refuses rather than guesses. The population this clone can see depends on the objects it fetched: measured the same
# day, this clone finds 30 pins where the desk's finds 248, because a richer object set resolves more of them. A writer
# that took this clone's view as the truth would quietly delete 218 rows from the record. So a view that is NARROWER than
# the committed file refuses the push and says so; equal or larger, it writes and commits.
DEBT_REL="tools/dispatch-pins-unresolved-debt.tsv"
# A tree that carries no ledger is not this repository - a fixture, or a probe a gate runs against itself. The step
# says so on its own line rather than failing a generation it never attempted.
if [ ! -f docs/DISPATCH.tsv ]; then
  echo "DEBT_STEP_SKIPPED no docs/DISPATCH.tsv in this tree, so there is no unresolved-pin population to write here"
else
debt_work=$(mktemp "${TMPDIR:-/tmp}/debt.XXXXXX") || { echo "PREPUSH_REFUSED the debt file could not be staged in a temp file"; exit 1; }
python3 tools/check-dispatch-pins.py --write-debt "$debt_work" >/tmp/bridge-debt-write.log 2>&1
debt_rc=$?
debt_refused=""
# 2026-12-29 (main 15:23): rc=2 is a REFUSAL, not a failure, and the two must not share one exit. The writer refuses
# when this clone cannot reproduce the population the file records: a plain clone holds none of the 244 unrefed pins,
# and a prepared one resolves them and would write 4 rows over 248 (measured 15:21, b81e6917 -> c3f3dd6c). In both
# cases the file is byte for byte unchanged, so there is nothing to commit and nothing to lose, and a push that stopped
# here would close the whole delivery line to protect a file nobody touched. Every other non-zero still stops the push:
# a writer that crashed has not told us the file is intact.
# Two protections, and they are not the same sentence: the union below already keeps every row the file carries (measured
# 15:24, plain clone: `DEBT_VIEW_NARROWER view=248 pins, file=248 pins` -> `DEBT_UNCHANGED same bytes as the committed
# file`), and this refusal backs it up. The guard does not replace the union and the union is not the guard.
if [ "$debt_rc" -eq 2 ]; then
  debt_refused=1
  echo "DEBT_WRITE_REFUSED (the file is unchanged) - this clone cannot reproduce the population the file records, so the push continues on the committed file:"
  tail -3 /tmp/bridge-debt-write.log | sed 's/^/  /'
  rm -f "$debt_work"
elif [ "$debt_rc" -ne 0 ]; then
  echo "PREPUSH_REFUSED the unresolved-pin population could not be regenerated, so no debt row was written and the push stops:"
  tail -3 /tmp/bridge-debt-write.log | sed 's/^/  /'
  rm -f "$debt_work"
  exit 1
fi
if [ -z "$debt_refused" ]; then
# 2026-12-29: these two counted every line but the first, so once the file carried `#` lines the header and the
# comments were printed as pins ("file=253 pins" over 248 rows). A count names the rows it counted.
view_pins=$(awk -F'\t' '!/^#/ && $1 != "pin"{n++} END{print n+0}' "$debt_work")
file_pins=$(awk -F'\t' '!/^#/ && $1 != "pin"{n++} END{print n+0}' "$DEBT_REL" 2>/dev/null || echo 0)
missing=$(comm -23 <(awk -F'\t' 'NR>1{print $1}' "$DEBT_REL" 2>/dev/null | sort -u) <(awk -F'\t' 'NR>1{print $1}' "$debt_work" | sort -u) | wc -l | tr -d ' ')
if [ "$missing" -gt 0 ]; then
  # A view that is narrower than the record does not delete rows. This clone resolves 218 pins the desk's clone could
  # not, because it still holds the pre-rewrite objects under backup refs; taking its view as the truth would erase 218
  # rows nobody measured out. The file is the union: the committed rows stay, and a pin this clone cannot resolve is
  # added. Dropping a row needs a run that can show the pin resolved, which is a different measurement than this one.
  # The file is the record and it wins for every pin it already carries: a row's class is what the run that recorded it
  # measured, and this clone relabelling it would change the meaning of the count (measured here: relabelling the 30
  # overlapping rows moved `recorded` from 614 to 561 without a pin moving). The view only ADDS pins the file does not
  # carry, and the result is sorted by pin so the file's order does not depend on who wrote it last.
  # 2026-12-29 (main 15:02): this block assumed line 1 was the header and every other line a row. Once the file
  # carries `# measured_in=` and `# baseline`, that assumption drops the file's own account of itself: the first
  # comment was taken as the header, the rest were sorted in among the rows, and the header line was lost. The union
  # now carries every `#` line of the record in the record's own order (the view's comments only when the record has
  # none), writes the header itself, and sorts only the data rows.
  {
    grep '^#' "$DEBT_REL" 2>/dev/null || grep '^#' "$debt_work"
    printf 'pin\tclass\tcount\n'
    {
      awk -F'\t' '!/^#/ && $1 != "pin"' "$DEBT_REL" 2>/dev/null
      awk -F'\t' 'NR>1{print $1}' "$DEBT_REL" 2>/dev/null | sort -u > /tmp/bridge-debt-file.pins
      awk -F'\t' 'NR>1 && !($1 in seen)' "$debt_work" | while IFS= read -r line; do
        pin=$(printf '%s' "$line" | cut -f1)
        grep -qxF "$pin" /tmp/bridge-debt-file.pins || printf '%s\n' "$line"
      done
    } | sort -u -t"$(printf '\t')" -k1,1
  } > "$debt_work.union" && mv "$debt_work.union" "$debt_work"
  echo "DEBT_VIEW_NARROWER view=$view_pins pins, file=$file_pins pins, $missing of the file's pins resolve in this object set; the file is written as the union so no row is dropped by a narrower view"
fi
if ! cmp -s "$debt_work" "$DEBT_REL"; then
  if [ -n "$(git diff --cached --name-only)" ]; then
    echo "PREPUSH_REFUSED the debt file changed but something else is staged; the gate does not commit work it did not write."
    rm -f "$debt_work"
    exit 1
  fi
  cp "$debt_work" "$DEBT_REL"
  git add -- "$DEBT_REL"
  if git -c user.name=push-gate -c user.email=push-gate@instinct.local commit -q -m "pins: the unresolved population, committed before any check reads it" -- "$DEBT_REL"; then
    echo "DEBT_COMMITTED $(git rev-parse --short HEAD) $(awk -F'\t' 'NR>1{n++} END{print n+0}' "$DEBT_REL") pins - committed before any check reads the tree"
  else
    echo "PREPUSH_REFUSED the debt file changed and the commit failed; nothing was pushed."
    rm -f "$debt_work"
    exit 1
  fi
else
  echo "DEBT_UNCHANGED $DEBT_REL view=$view_pins pins, same bytes as the committed file, and the gate reads this same file below"
fi
fi
rm -f "$debt_work"
fi


# The restricted-value list is the second line of defence and it lives outside this repository: a checker that
# carries the values it looks for is the next disclosure. A push without it is refused, because the class this
# push can carry is the class the list knows about.
# 2026-12-25: no default local working-copy path in a public repository. The list is named by the run
# (BRIDGE_PRIVACY_VALUES, or INSTINCT_CLONE with the list inside it); with neither the push is refused and the
# reason is the missing name, not a path that happened to be empty.
values="${BRIDGE_PRIVACY_VALUES:-}"
values_source="BRIDGE_PRIVACY_VALUES"
if [ -z "$values" ] && [ -n "${INSTINCT_CLONE:-}" ]; then
    values="$INSTINCT_CLONE/returns/RESTRICTED-VALUES.tsv"
    values_source="INSTINCT_CLONE"
fi
if [ -z "$values" ]; then
    echo "PREPUSH_REFUSED no private restricted-value list given (BRIDGE_PRIVACY_VALUES, or INSTINCT_CLONE holding it)"
    # 2026-12-30 (main): a refusal names what it looked for, and this one looked in both variables and found
    # neither. The sentence after it says who holds the list - the seat that pushes, not a desk in general - because
    # a reader who assumes every desk holds it will unset nothing and learn nothing; docs/bridge/SECURITY.md carries
    # the measurement of the desk that does not hold it.
    echo "  PREPUSH_REFUSAL_SCOPE BRIDGE_PRIVACY_VALUES=unset INSTINCT_CLONE=unset list=absent - this refusal measured both variables and neither names a list"
    echo "  It lives in goreda/instinct (private) at returns/RESTRICTED-VALUES.tsv; the seat that pushes holds it, and a box that does not must be given the variable."
    exit 1
fi
if [ ! -r "$values" ]; then
    echo "PREPUSH_REFUSED the private restricted-value list is not readable at $values"
    echo "  PREPUSH_REFUSAL_SCOPE named_by=$values_source readable=0 path=$values - the variable is set and the file it names is not there"
    echo "  It lives in goreda/instinct (private) at returns/RESTRICTED-VALUES.tsv; the seat that pushes holds it, and a box that does not must be given the variable."
    echo "  Set BRIDGE_PRIVACY_VALUES to a readable copy, or check out goreda/instinct, and run again."
    exit 1
fi
# The locator gate's identity tier reads a private list (surface<TAB>token): with it, a token a public surface never
# carried is refused even when that surface's count matches its ceiling, so a swap cannot hide inside a reviewed number.
# The list is a list of tokens, so it lives in the private clone and never in this tree (main, 2026-12-28 10:22). It is
# derived from the private clone when the run did not name it, and its absence is not an error: the gate then says
# PUBLIC_LOCATORS_IDENTITY_UNMEASURED on its own line and judges the counts alone, which is a smaller check, not a
# silent one.
if [ -z "${BRIDGE_GATE_INPUT:-}" ]; then
    for _root in "${INSTINCT_CLONE:-}" "$(dirname "$(dirname "$values")")"; do
        if [ -n "$_root" ] && [ -d "$_root/gate-input" ]; then
            BRIDGE_GATE_INPUT="$_root/gate-input"
            export BRIDGE_GATE_INPUT
            echo "PREPUSH gate input from $_root/gate-input"
            break
        fi
    done
fi

# Block 2536 item 6: the public bridge carries no product source. This gate refuses a whole source file, a
# product diff and a code block over 20 lines before the push leaves the box.
# 2026-12-25 (main): the pass line counts the gates that ran and the ones that had nothing to look at. A green over
# four NOTHING verdicts and a green over four real verdicts are different animals, and until now the run could not
# tell them apart: `PREPUSH_OK` read the same either way.
gates=0
# A gate that had nothing to judge, or could not judge, is counted here and never inside the pass count.
not_measured=0
nothing=0
# A gate that PASSED while its own line says its population was zero is counted here (main, 2026-12-31 10:14). It is
# not the same animal as not_measured: that one says "I had nothing to measure", this one says "OK" over a scope of
# zero, and until this counter existed the pass line read the same over a push where twelve gates had no population and
# one where they had. It stays OUT of gates_ran's green and is named on the pass line with the fields it was read from.
zero_scope=0
nm_own_scope() {
    # Does the GATE's own line say it was handed an empty population? One place, so the vocabulary can be MEASURED
    # rather than trusted: a field named here is a field the twice rule can see, and a field that is not here makes a
    # fixed gate look unfixed. `commits` joined on 2026-12-31 (main), after the fifth gate turned out to be invisible.
    printf '%s\n' "$1" | grep -qE '(^|[^a-z_])(judged|packets|rows|cards|checked|measured|files_read|claims|cuts|commits)=0([^0-9]|$)' \
        && echo empty || echo nonempty
}

run_gate() {
    gates=$((gates + 1))
    local _out _rc _last _class _g _gbase _a
    _out=$("$@" 2>&1); _rc=$?
    [ -n "$_out" ] && printf '%s\n' "$_out"
    # A RUN THAT LEAVES NO VERDICT HAS NOT BEEN SHOWN TO MEASURE ANYTHING (main, 2026-12-31). Measured that night:
    # 50 gates ran, 14 of them left a line with counters and no pass/fail word, one had its verdict deleted by this
    # script's own `>/dev/null`, and four could-not-measure exits returned 2 with no word from the family. Every one of
    # those was read as a pass by the only reader there was. The class comes from tools/verdict-class.sh, which the
    # threshold can be measured against, and the refusal names the class it found.
    _g="${*##*/}"
    # The NAME in the counter lines is the script's own basename (main, 2026-12-31): `${*##*/}` strips the directory
    # from every argument and joins them, so the field read "python3 x.py" - an interpreter and a space, which made it
    # unreadable as a list of gates. The refusal lines keep $_g, which names the whole command a reader would run.
    _gbase=""
    for _a in "$@"; do case "$_a" in *.py|*.sh) _gbase="$(basename "$_a")" ;; esac; done
    [ -n "$_gbase" ] || _gbase="$(basename "$(printf '%s\n' "$@" | tail -1)")"
    _last=$(printf '%s\n' "$_out" | grep -v '^[[:space:]]*$' | tail -1)
    _tail_nm=$(printf '%s\n' "$_out" | grep -v '^[[:space:]]*$' | tail -2)
    _class=$(sh tools/verdict-class.sh "$_last")
    case "$_class" in
        none)
            echo "PREPUSH_REFUSED $_g no verdict token class=none last='$(printf '%s' "$_last" | cut -c1-70)' - the last line this gate left is not a verdict, and a run that leaves no verdict has not been shown to measure anything (docs/bridge/GATE-MEASUREMENT-RULES.md rule 4)"
            exit 1 ;;
        ok)
            if [ "$_rc" -ne 0 ]; then
                echo "PREPUSH_REFUSED $_g verdict and exit disagree class=ok exit=$_rc - the word says pass and the code says stop (rule 1)"
                exit 1
            fi
            # ZERO SCOPE UNDER AN OK (main, 2026-12-31 10:14). The fields read here are POPULATIONS everywhere in this
            # repo - rows judged, packets read, cards in scope - and never finding counts, which are named findings=,
            # bad=, violations=, red=, unrecognised= and are deliberately absent from the pattern. A gate that already
            # said NOTHING/NO_CUT is counted in not_measured instead, so the two counters never name the same run.
            # The population may sit on the verdict line or on the summary line above it: check-queue-row-agrees
            # prints `QUEUE_AGREES scope=changed judged=0 ...` and then `QUEUE_AGREES_OK failed=0 ...`, and a counter
            # that read only the last line missed exactly the gate main named. Two lines, not the whole output, so a
            # per-row line cannot stand in for a scope.
            _tail2=$(printf '%s\n' "$_out" | grep -v '^[[:space:]]*$' | tail -2)
            if ! printf '%s\n' "$_out" | grep -qE '_(NOTHING|NO_CUT|NO_CUT_PENDING|NO_SPEC)\b' \
               && printf '%s\n' "$_tail2" | grep -qE '(^|[^a-z_])(judged|packets|rows|cards|checked|measured|files_read|claims|cuts)=0([^0-9]|$)'; then
                zero_scope=$((zero_scope + 1))
                zeroscope_names="${zeroscope_names:-}${zeroscope_names:+,}$_gbase"
                zeroscope_fields="${zeroscope_fields:-}${zeroscope_fields:+,}$_gbase:$(printf '%s\n' "$_tail2" | grep -oE '(judged|packets|rows|cards|checked|measured|files_read)=0' | tr '\n' '+' | sed 's/+$//')"
            fi ;;
        red)
            if [ "$_rc" -eq 0 ]; then
                echo "PREPUSH_REFUSED $_g verdict and exit disagree class=red exit=0 - the word says stop and the code says pass (rule 1)"
                exit 1
            fi ;;
        not-measured)
            # 2026-12-31 (main): a gate that says NOT_RUN/NOTHING could not measure has not measured, but it also has
            # not refused - and blocking the push on it made an honest "my input is missing" indistinguishable from a
            # red. It continues on rc=0 or rc=2, it is counted, and its NAME goes on the pass line; anything else it
            # exits with is still a stop. The guard against rc=2 becoming an opt-out is the twice-in-a-row rule below.
            not_measured=$((not_measured + 1))
            notmeasured_names="${notmeasured_names:-}${notmeasured_names:+,}$_gbase"
            # The REASON travels with the name (main, 2026-12-31): 13 gates fired as "not-measured twice in a row" on
            # a push that touched no packet, which is the correct state for every packet-scoped gate and not a wiring
            # defect at all. A count that cannot say why it counted is the noise this run is supposed to remove.
            _nm_reason="$(printf '%s\n' "$_last" | grep -oE 'reason=[^ ]+' | head -1)"
            [ -n "$_nm_reason" ] || _nm_reason="$(printf '%s\n' "$_last" | awk '{print $1}')"
            # THE GATE'S OWN SCOPE, not the push's (main, 2026-12-31). A gate that was handed an empty population says
            # so in its own counters, and being handed nothing twice is a fact about the scope, never a defect in the
            # gate. `scope_files=` on the line is push-wide context and is never the fire condition.
            _nm_own="$(nm_own_scope "$_tail_nm")"
            notmeasured_pairs="${notmeasured_pairs:-}${notmeasured_pairs:+,}$_gbase:$_nm_reason:$_nm_own"
            if [ "$_rc" -eq 0 ] || [ "$_rc" -eq 2 ]; then
                _rc=0
            fi ;;
    esac
    if printf '%s\n' "$_out" | grep -qE '_(NOTHING|NO_CUT|NO_CUT_PENDING|NO_SPEC)\b'; then
        nothing=$((nothing + 1))
        # A COUNT IS NOT A DIAGNOSIS (main, 2026-12-30 10:55): "two gates were not applicable" says nothing about which
        # two, and a count nobody can attribute is the same noise as a count with no population. The gate names itself,
        # and the name travels to the pass line and to the history.
        notapp_names="${notapp_names:-}${notapp_names:+,}$_gbase"
        _reason=$(printf '%s\n' "$_out" | grep -oE '[A-Z_]+_NOTHING[^:]*: [^.]*' | head -1 | cut -c1-140)
        notapp_reasons="${notapp_reasons:-}${notapp_reasons:+ | }${_g}: ${_reason:-no reason line printed}"
    fi
    return $_rc
}

# The coverage counter and the push script must read one record file, and the write must be reachable. A counter that
# reports zero because its writer sits after `exit 0` is measuring the writer, not the pushes.
run_gate python3 tools/test-push-record-path.py || { echo "PREPUSH_REFUSED the push script and the coverage counter do not agree on one record file, or the write cannot run"; exit 1; }
# A commit message says what changed, not where the product keeps it. The coordinate form is refused; the bare file
# name stays, because naming the file a stub stands in for is legitimate and the last fifty commits showed it.
# A row that names its own packet as the one it superseded says the packet replaced itself. The four rows that carry
# it from before this check are listed as known-bad and kept; a new one is a named refusal.
# Bookkeeping must not hold the bridge, but it must not be silent either: this prints and never stops a push.
# NON-GATING PRINTER, NOT A GATE (main, 2026-12-28 16:23): it always exits 0 and this pipeline discards its status, so
# it must not sit in a list of gates where a reader would take its output for a verdict. The label is here so the list
# says which lines can refuse a push and which only print.
python3 tools/name-acceptance-transitions.py --repo . --from "${GATE_BASE_SHA}" --to HEAD \
    --lost docs/bridge/ACCEPTANCE-LOST.md --named docs/bridge/ACCEPTANCE-TRANSITIONS-NAMED.tsv \
    | grep -E '^ACCEPTANCE_TRANSITIONS |^ACCEPTANCE_CONTRADICTION' || true
run_gate python3 tools/check-supersede-self.py || { echo "PREPUSH_REFUSED check-supersede-self.py found a ledger row whose superseded_packet_commit equals its packet_commit"; exit 1; }
run_gate python3 tools/check-commit-coordinates.py || { echo "PREPUSH_REFUSED check-commit-coordinates.py found a commit message naming a product file and line"; exit 1; }
# A conflict marker in a changed file is a file whose bytes no longer mean what a reader thinks (2026-12-29: a commit
# went in with `<<<<<<<` at the top of a row in delivery.tsv; the two sides happened to be byte-identical, so nothing was
# lost - luck, not a rule). `=======` alone is not a marker, because it is also a markdown H1 underline: a file is judged
# a conflict only when it carries an opening or a closing marker, and then every marker line in it is named.
run_gate python3 tools/check-conflict-markers.py --changed || { echo "PREPUSH_REFUSED check-conflict-markers.py found a conflict marker in a changed file; a marker in a record is a silent corruption"; exit 1; }
# A ROW THAT MOVED MUST STILL CARRY ITS LEGACY BINDING (main, 2027-01-01). The gate asks only about the rows this
# push changed, and it does not repair them: a gate that writes the tree it measures hides the answer to "why did
# this tree change" inside the gate. Measured twice tonight: a hand edit to the ledger rewrote a row, the binding
# stayed on the old line hash, and the column gate went red for a reason that had nothing to do with the edit.
if printf '%s\n' "$touched" | grep -qx 'docs/DISPATCH.tsv'; then
  run_gate python3 tools/repair-legacy-bindings.py --changed --against HEAD --check || { echo "PREPUSH_REFUSED a row this push changed lost its legacy binding; run: python3 tools/repair-legacy-bindings.py --changed --against HEAD --rebind"; exit 1; }
fi
run_gate python3 tools/gen-acceptance-doc.py --check || { echo "PREPUSH_REFUSED the acceptance vocabulary and the doc disagree; edit docs/bridge/ACCEPTANCE-VALUES.tsv and run tools/gen-acceptance-doc.py"; exit 1; }
# An archive that leaves this box for another seat goes through the stripper (main, 2026-12-31 13:50). Measured today: the
# stripper landed with green arms and nothing called it, so the cut step was still someone's memory - and the archive that
# started this carried a live token in .git/config. Two gates: the tool's own arms, and a tree-wide reading that no
# archive-building tool skips it. `tools/cut-archive.sh` is the only path that builds one.
run_gate python3 tools/test-strip-archive-credentials.py || { echo "PREPUSH_REFUSED the credential stripper's own arms fail - a stripper that cannot refuse is not a stripper"; exit 1; }
run_gate python3 tools/check-archive-cut-calls-the-stripper.py || { echo "PREPUSH_REFUSED an archive-building tool does not call strip-archive-credentials.py; an archive that leaves this box carries whatever the tree carries"; exit 1; }
run_gate python3 tools/check-bridge-no-source.py --changed || { echo "PREPUSH_REFUSED check-bridge-no-source.py found product source in this push; it does not go on the public bridge"; exit 1; }
# Public text does not point at a place the reader cannot reach (2026-12-26): a 7-40 hex token in a public field is a
# locator, and it counts only if this repository can open it. 64-hex digests and the two DISPATCH pin columns are exempt
# by name, because a digest identifies content rather than resolving to a payload.
run_gate python3 tools/test-check-pins-carriage.py || { echo "PREPUSH_REFUSED the pins-carriage gate's own proof fails - either a write to the private store stopped working, or the rows can be written back into the public tree"; exit 1; }
# 2026-12-31 (main, 10:03): the debt gate measured 246 missing rows and exited 1, and NO PUSH PATH CALLED IT - prepush
# ran only its own proof, so the debt was red on a line nobody read and green on the path that pushes. Wiring it in bare
# would paint every push red and teach the next seat to reach for --no-verify, so it is wired in WITH a ceiling: RED only
# when pin_rows rises above the one-line baseline, OK at or below it, and the number and the baseline print every run.
# The baseline may only fall; tools/check-pins-carriage.py --write-baseline refuses to raise it.
run_gate python3 tools/test-check-pins-carriage-ceiling.py || { echo "PREPUSH_REFUSED the pins-debt ceiling's own proof fails - either 247 rows over a 246 baseline is not RED, or a fall is not OK, so the ceiling cannot judge a push"; exit 1; }
run_gate python3 tools/check-pins-carriage.py --ceiling tools/pins-carriage-baseline.tsv || { echo "PREPUSH_REFUSED the standing pins debt rose above its baseline in tools/pins-carriage-baseline.tsv - lower the debt, never the record; the baseline may only fall"; exit 1; }
# The ledger pin gate: a pin must be a place a reader can open. Its oracle is the branches that exist on the remote, so
# it is given the remote when this clone has one and told to use its remote-tracking refs when it does not - and it says
# which it used on its coverage line. A run that cannot build the reader view refuses rather than passing.
if git remote 2>/dev/null | grep -qx origin; then
    run_gate python3 tools/check-ledger-pins.py --remote origin || { echo "PREPUSH_REFUSED the ledger pin gate is red - a row carries a bare pin that resolves in no ref of the reader view; write it as unresolved-pin(<date>: <reason>) or fix the pin"; exit 1; }
else
    run_gate python3 tools/check-ledger-pins.py --offline || { echo "PREPUSH_REFUSED the ledger pin gate is red - a row carries a bare pin that resolves in no ref of the reader view; write it as unresolved-pin(<date>: <reason>) or fix the pin"; exit 1; }
fi
run_gate python3 tools/check-baseline-shrinks.py --base "$(git rev-parse HEAD)" tools/packet-product-source-baseline.txt || { echo "PREPUSH_REFUSED a baseline grew - the inherited debt may only shrink, and an added entry is how a deleted allowance comes back"; exit 1; }
run_gate python3 tools/test-check-baseline-shrinks.py || { echo "PREPUSH_REFUSED the baseline-shrink check's own proof fails"; exit 1; }
run_gate python3 tools/test-check-packet-product-source.py || { echo "PREPUSH_REFUSED the packet product-source gate's own proof fails - either a packet with one Swift file is not refused, or the refusal no longer names the packet and the path"; exit 1; }
run_gate python3 tools/test-check-ledger-pins.py || { echo "PREPUSH_REFUSED the ledger pin gate's own proof fails - the dated named reference, the ceiling, or the bare-pin refusal is broken"; exit 1; }
run_gate python3 tools/test-migrate-product-names.py || { echo "PREPUSH_REFUSED the migration rule's own proof fails - either a name inside a path is being substituted, or the seven broken locators from 2026-12-28 are no longer refused"; exit 1; }
run_gate python3 tools/test-check-public-locators.py || { echo "PREPUSH_REFUSED the locator gate's own proof fails - its ten arms are the difference between a ceiling and a baseline, and a gate whose proof is red cannot judge anything"; exit 1; }
# 2026-12-31 (main, 10:23): the locator gate resolves every hex token against the LOCAL history, so a depth-1
# checkout reported "this graft cannot reach that commit" as "this repository does not carry it". The split's own
# proof runs here: full clone OK, depth-1 clone NOT_MEASURABLE, and a token that resolves nowhere still RED.
run_gate python3 tools/test-check-public-locators-depth.py || { echo "PREPUSH_REFUSED the locator depth split's own proof fails - either a shallow clone is called a leak again, or a real leak is no longer red"; exit 1; }
run_gate python3 tools/test-check-bridge-restricted.py || { echo "PREPUSH_REFUSED the restricted-return class's own proof fails - the row that leaked, the count pair, or the pre-push refusal no longer behaves as measured"; exit 1; }
run_gate python3 tools/check-artefact-ceilings.py || { echo "PREPUSH_REFUSED an artefact class of the coordinate migration rose above its ceiling without a named cause - a class nobody counts grows quietly"; exit 1; }
run_gate python3 tools/test-check-correction-republishes.py || { echo "PREPUSH_REFUSED the correction-republication gate's own proof fails - either a note that lists the names it says are held privately is not refused, or removal stopped being green"; exit 1; }
# Report mode on purpose, 2026-12-28: the three documents this measures are red today
# (QUEUE-1NS 75 occurrences / 33 names, QUEUE-IN2TINCT 186 / 91, INBOX-1NS 124 / 44) because
# the body pass has not run on them yet. Its own proof refuses; its measurement does not,
# until main says the body pass is done. A gate switched to refusing while known-red stops
# every unrelated push, which is a stop I do not create by myself.
run_gate python3 tools/check-correction-republishes.py || { echo "PREPUSH_REFUSED a document declares a class of names held in the private record and still carries them - a correction that republishes what it corrects has not corrected anything"; exit 1; }
run_gate python3 tools/check-public-locators.py || { echo "PREPUSH_REFUSED check-public-locators.py found a hex token in public text that does not resolve in this repository; replace it with a label that names where the record lives"; exit 1; }
# Scoped to the paths this push changes: the full scan costs 39 s on every push and measures the same tree the
# post-push verification reads in full anyway. The skip is printed on every run - a silent skip is the defect.
# The privacy gate reads the whole tree on every push: it runs BEFORE the push, so a red tree never lands. The
# post-push verification is a separate tool run by hand; it cannot undo a push, so it is not the gate.
# NO CALL SITE HERE REACHES THE GATE'S SKIP BRANCH (measured 2026-12-28 16:31): that branch needs --changed, this
# line does not pass it, and neither does verify-origin (--root .) or mirror-return (--incoming, --message). So the
# gate's 77 for "no changed file in scope" cannot turn this call into a false block. A caller that does pass --changed
# must accept 77 explicitly and keep refusing 1.
BRIDGE_PRIVACY_VALUES="$values" run_gate python3 tools/check-bridge-privacy.py || { echo "PREPUSH_REFUSED check-bridge-privacy.py found a hit; a hit is a stop"; exit 1; }
# A rule may not illustrate itself with a real coordinate (2026-12-23, three times in one day). The gate runs its own
# proof first, so a gate that stopped being able to go red is caught here rather than trusted.
run_gate python3 tools/test-prepush-verdict-refusal.py || { echo "PREPUSH_REFUSED the refusal's own proof fails - a silent gate is not refused, a red gate's code is lost, or a not-measured run is being counted as a pass"; exit 1; }
run_gate python3 tools/test-verdict-class.py || { echo "PREPUSH_REFUSED the verdict threshold's own proof fails - a line that is not a verdict, or a not-measured word, is being read as a pass"; exit 1; }
run_gate python3 tools/test-check-rule-examples.py || { echo "PREPUSH_REFUSED the rule-example gate's own proof fails"; exit 1; }
run_gate python3 tools/check-rule-examples.py || { echo "PREPUSH_REFUSED check-rule-examples.py found a rule illustrated with a real coordinate; a hit is a stop"; exit 1; }
# 2026-12-26 (main): a verdict provenance cell is a citation that resolves or a named measurement, never prose
# about the disposition. The round-time gate can only resolve a cell that points at something, so a cell
# rewritten at 00:50 was not read until the next round; this runs on the rows this push changes.
run_gate python3 tools/check-verdict-source.py --changed || { echo "PREPUSH_REFUSED check-verdict-source.py found a returned row whose provenance is not a citation or a named measurement; a reader cannot resolve prose"; exit 1; }
# 2026-12-30 (main): the named-measurement stamp was refused in its ISO `T` form - `\b` fails between the day and
# the T - so a valid citation read as prose. The fix was the family (T, space, seconds, fraction, Z, offsets),
# and this test is what keeps it a family instead of a case.
run_gate python3 tools/test-verdict-source-stamps.py || { echo "PREPUSH_REFUSED test-verdict-source-stamps.py found a valid ISO stamp the resolver refuses, or a keyword pointing straight at a path"; exit 1; }
# 2026-12-31 (main): a row may not say `landed` without a verification word, and a nothing-to-land row may not
# skip the time its verdict was measured. The four rows that broke these rules before the gate was bound are
# named residue in tools/landed-claims-residue.tsv and printed with their count on every run; the list may only
# shrink, and a row written from now on is refused.
run_gate python3 tools/check-landed-claims.py || { echo "PREPUSH_REFUSED check-landed-claims.py found a row saying landed with no verification word, a nothing-to-land row with no measured time, or a landing_verified word outside the closed set"; exit 1; }
run_gate python3 tools/check-dispatch-verdict.py || { echo "PREPUSH_REFUSED check-dispatch-verdict.py found a status cell outside the vocabulary, or a pin cell that is not a commit id, or a row the debt file does not name; tools/dispatch-cell-debt.txt carries the rows this repository cannot fix"; exit 1; }
run_gate python3 tools/test-row-width.py || { echo "PREPUSH_REFUSED the row-width test's own proof fails - the short row, the control at the header's width, or the widened row no longer behaves as measured, and two gates read their table through it"; exit 1; }
run_gate python3 tools/test-check-dispatch-verdict.py || { echo "PREPUSH_REFUSED the dispatch-verdict gate's own proof fails - the superseded rule, the hex exemption, the row-width check, or the card_file queue (OWED 32) no longer behaves as measured (docs/bridge/GATE-MEASUREMENT-RULES.md rule 2: a gate that changed must show a line, and a rule must be seen red)"; exit 1; }
run_gate python3 tools/check-returned-has-a-return.py || { echo "PREPUSH_REFUSED check-returned-has-a-return.py found a returned row that names no return this tree can resolve, or a row with no dispatched_at; tools/returned-no-return-debt.txt and tools/dispatched-at-debt.txt carry the rows written before the rule"; exit 1; }
# 2026-12-30 (main): a returned row says a return exists, not that the card is answered. The count travels in the status
# cell (`partial(<n>)`) and its source is the RETURNS row (`open=<n>` or `open=unknown reason=<text>`); a count with no
# source, a source with no count, and two numbers for one card are each refused here. Measured at the tree it landed on:
# marked=1 no_source=0 no_source_named=1 rc=0, and the negative arms are measured in the same day's report.
run_gate python3 tools/check-partial-return-is-counted.py || { echo "PREPUSH_REFUSED check-partial-return-is-counted.py found a partial return wearing a closed word, two numbers for one card, or a count with no source; a hit is a stop"; exit 1; }
# The rig's decision functions (red_class, delivery_disposition) decide every verdict, and their tests run on Linux
# with no toolchain - but until 2026-12-25 nothing invoked them, so a broken rule and a passing rule had the same
# output: nothing. A runnable thing nobody runs is indistinguishable from a passing one (main, 2026-12-25). Wired
# here and in .github/workflows/rig-swift-check.yml; the commit records the negative control - make TYPECHECK_NO_OWNERS
# non-blocking in rig/lib/decisions.py and this line refuses the push, restore it and the line is green.
if ! _rig_decisions_out=$(python3 rig/tests/test_decisions.py 2>&1); then
    echo "PREPUSH_REFUSED rig/tests/test_decisions.py fails: a decision rule changed without its test, or the test was changed to agree with a broken rule"
    echo "$_rig_decisions_out" | tail -12
    exit 1
fi
# Rule 189 (2026-12-25): a cut is not complete until its card is a row in the target lab's queue file, and
# nothing on this path asked. Two cards were cut at 07:22 and 07:39, dispatched the same minutes, and pushed
# with this script green: the gates above read the tree for product source, restricted values and rule
# examples, and none of them reads packets/ for a card nobody queued. --ref is the flag that makes the gate
# read the cut directories THIS push adds (bridge-push.sh has already fetched and rebased onto origin/main,
# so origin/main...HEAD is exactly this push), and a push that carries a cut carries its queue row or stops.
# 2026-12-29 (main): this gate existed and was wired into nothing, so it fired on no push at all - the same class of
# error as the gate whose scope was empty. It is measured over the packets THIS push carries, and its own
# NOTHING_TO_MEASURE line is not a pass: a push that carries a packet and reads no file refuses here.
run_gate python3 tools/check-packet-public-language.py --changed || { echo "PREPUSH_REFUSED check-packet-public-language.py found a public packet file that fingerprints the private code, locates the change, or names a path outside this tree"; exit 1; }
run_gate python3 tools/check-packet-manifest.py --changed || { echo "PREPUSH_REFUSED check-packet-manifest.py found a packet whose MANIFEST disagrees with the files it holds"; exit 1; }
# 2026-12-30 (main): the packet-payload gate existed and no push reached it. A gate wired into nothing fires on
# nothing, so it runs here over the packets THIS push adds or changes (gatebase resolves GATE_BASE_SHA, the
# base prepush handed down), and its own NOTHING line is not a pass. The negative control is measured in the
# chain, not by hand: a product source outside files/ in a packet this push carries stops the push by name.
run_gate python3 tools/check-packet-carries-base.py || { echo "PREPUSH_REFUSED check-packet-carries-base.py found a packet carrying product source outside files/, or a packet whose payload it cannot read; a hit is a stop"; exit 1; }
run_gate python3 tools/check-cut-is-queued.py --ref || { echo "PREPUSH_REFUSED check-cut-is-queued.py --ref found a cut in this push whose card has no queue row; a card nobody queued is a card nobody is working on"; exit 1; }
run_gate python3 tools/test-returned-debt-writer.py || { echo "PREPUSH_REFUSED the debt writer's own proof fails - a writer that can silence a genuinely new return is a bypass"; exit 1; }
run_gate python3 tools/check-filter-claim.py || { echo "PREPUSH_REFUSED a document calls something filtered without naming both layers - a name filter cannot see inside a container"; exit 1; }
run_gate python3 tools/test-check-filter-claim.py || { echo "PREPUSH_REFUSED the filter-claim gate's own proof fails - its arms are the only thing that keeps the word from being judged instead of the claim"; exit 1; }
run_gate python3 tools/test-check-media-attachments.py || { echo "PREPUSH_REFUSED the container-attachment gate's own proof fails - an unreadable container must stay unmeasured, never clean"; exit 1; }
run_gate python3 tools/dispatch-columns.py || { echo "PREPUSH_REFUSED the column table in docs/DISPATCH-COLUMNS.md is not the header row - run tools/dispatch-columns.py --write and put the table in this push"; exit 1; }
run_gate python3 tools/test-dispatch-columns.py || { echo "PREPUSH_REFUSED the column table's own proof fails - a table nobody checks is a document, not a measurement"; exit 1; }
run_gate python3 tools/test-queue-gates-nothing.py || { echo "PREPUSH_REFUSED the queue gates' empty-scope proof fails - a gate that prints OK over an empty scope reads as a pass in the line above"; exit 1; }
run_gate python3 tools/test-check-queue-row-agrees.py || { echo "PREPUSH_REFUSED the queue-row gate's own proof fails - cut_private and the tree-mode word are the two ways a row stops being judged without anyone noticing"; exit 1; }
run_gate python3 tools/check-queue-row-agrees.py --changed --against origin/main || { echo "PREPUSH_REFUSED check-queue-row-agrees.py found a cut row this push adds whose card has no packet in the tree, or whose ledger status is not cut; the queue file is hand-written and nothing regenerates it, so it drifts from the ledger silently unless a gate reads both"; exit 1; }
run_gate python3 tools/check-a-packet-commit-names-its-card.py --debt || { echo "PREPUSH_REFUSED check-a-packet-commit-names-its-card.py could not run"; exit 1; }
run_gate python3 tools/check-a-cut-has-an-owner.py || { echo "PREPUSH_REFUSED check-a-cut-has-an-owner.py found a card that says cut or not-landed and sits on no queue row; a card nobody queued is a card nobody is working on"; exit 1; }
# The landing assertion (main, 2026-12-25): a packet cut from that date names the assertion its landing must make true,
# because a return carries what the lab measured and not a claim the landing step can be held to. The gate refuses a
# packet with no assertion and no reasoned `none`, and counts the packets that predate the rule by name in
# tools/landing-baseline.txt - a debt that may only fall, never a file that may be pruned for tidiness. It reads no ref,
# so it neither resolves a base nor needs one.
# Product source (rule 190, main 2026-12-25): a whole source file under a product path, a unified diff of a product
# path, or a fenced block over 20 lines of product code may not arrive on any ref. The exemption is content-addressed
# and the findings that exist today are carried in tools/no-product-source-debt.tsv, a list that may only shrink - so
# this refuses anything new from the first push and still lets the desk work.
run_gate python3 tools/check-no-product-source.py || { echo "PREPUSH_REFUSED check-no-product-source.py found product source that is not in the debt list"; exit 1; }
# 2026-12-29 (main): a MANIFEST that disagrees with the files its packet holds was a sweep, not a gate - it ran when
# somebody typed the command, and the two defects it found today were found only after the push that made them. It is
# measured here over the packets this push carries. Its NOTHING_TO_MEASURE line names the scope and is not the OK line.
run_gate python3 tools/check-packet-landing.py || { echo "PREPUSH_REFUSED check-packet-landing.py found a packet with no landing assertion and no reasoned none; a packet whose landing nobody can check is a packet nobody can close"; exit 1; }

run_gate python3 tools/check-card-measured-at.py --changed || { echo "PREPUSH_REFUSED check-card-measured-at.py found a card this push carries that cites a line number and either ships no files/measured-at.txt or ships one whose first five non-empty lines carry no moment: a coordinate without its moment reads as current"; exit 1; }
run_gate python3 tools/check-accepted-has-a-writer.py || { echo "PREPUSH_REFUSED check-accepted-has-a-writer.py found an accepted row with no writer or a patch state whose packet holds no patch"; exit 1; }
# Rule 35 (main, 2026-12-29): the shape rule had a bridge branch written into it and no proof behind it, and a
# branch nobody runs is the same class as a gate nobody wired in. Its four arms run here: a bridge card with a
# placement is admitted, a bridge card with none is still refused, and a product card is untouched.
run_gate python3 tools/test-check-card-shape.py || { echo "PREPUSH_REFUSED the card-shape rule's own proof fails - the bridge branch or the product form no longer refuses what it must"; exit 1; }
run_gate python3 tools/check-card-acceptance.py --changed || { echo "PREPUSH_REFUSED check-card-acceptance.py found a newly cut card with no acceptance and no acceptance due line - the record is born at the start of the work, not at its end"; exit 1; }
# 2026-12-30: a re-cut copies the previous TASK.md, and the copied sentence carries the copied directory. Three cuts of
# one card shipped a header, a DISPATCH line and a measured-at line that its own acceptance section refuted. The
# acceptance of a card names the packet directory it is the acceptance of, and the gate reads that from the bytes.
run_gate python3 tools/check-acceptance-names-its-directory.py --changed || { echo "PREPUSH_REFUSED check-acceptance-names-its-directory.py found a card whose acceptance section does not name its own packet directory - a copied acceptance carries the directory it was copied from"; exit 1; }
# The acceptance column (main, 2026-12-29): `docs/DISPATCH.tsv` carries one of the words in
# docs/bridge/ACCEPTANCE-VALUES.tsv, and until today the only thing that read that column was a status command
# somebody typed. A value outside the vocabulary landed green at 3b31606ae - the cell carried a sentence where a
# class belongs - and dispatch-status.py --acceptance was the one reader that saw it. A gate outside the set is
# not a gate, so it is here: it refuses a row whose acceptance cell carries a word the vocabulary does not know.
run_gate python3 tools/dispatch-status.py --acceptance || { echo "PREPUSH_REFUSED dispatch-status.py --acceptance found a row whose acceptance cell is not one of the values in docs/bridge/ACCEPTANCE-VALUES.tsv - the cell carries a class, the sentence that explains it goes in verdict_source"; exit 1; }
run_gate python3 tools/check-cut-packet-runnable.py || { echo "PREPUSH_REFUSED check-cut-packet-runnable.py found a newly cut packet with no run.sh - a packet that cannot be run measures nothing"; exit 1; }
# Queue admission (main, 2026-12-27). A packet may not enter the queue unless its landing has an input: an assert line,
# a patch or a declared `kind: report`, an integrator and a target tree, and a pin. Measured before it was enforced:
# of the 123 packets cut under today's rules, none carried a patch - the queue was recording a step whose input does
# not exist. The gate judges only what this push ADDS (--ref), so it never re-tries the 1017 legacy packets, and its
# refusal names the missing piece and how to complete it.
run_gate python3 tools/check-queue-admission.py --ref || { echo "PREPUSH_REFUSED check-queue-admission.py --ref found a packet this push adds whose landing has no input; each refusal above names the missing piece and what completes it"; exit 1; }

# Ledger debt (the r10 card, 2026-12-27). The test is the card's own acceptance and it blocks: DEBT_TESTS_OK cases=9
# is the line the card closes on. The gate itself reports here rather than blocking, because with no debt file every
# finding is unexplained and a blocking form would refuse every push until the first landing writes that file. The ref
# is named once, as the card names it, with the local ref it must resolve to.
run_gate python3 tools/test-check-dispatch-pins-debt.py || { echo "PREPUSH_REFUSED the debt gate's own proof fails - DEBT_TESTS_OK cases=9 is the card's acceptance, and a gate whose proof is red cannot judge anything"; exit 1; }
# The SHAPE half blocks; the resolution half still only reports (see the note above). A pin cell that is not forty hex
# is a write that never consulted the column's convention, and the push path is where it is cheap to stop: the next
# reader of the ledger reads a pin that resolves to nothing and cannot tell a typo from a deleted object.
run_gate python3 tools/check-dispatch-pins.py --shape-only || { echo "PREPUSH_REFUSED check-dispatch-pins.py --shape-only found a pin cell that is not forty hex, or a value that is not a commit - the ledger's pin columns carry commits, and a prefix is not a commit"; exit 1; }
python3 tools/check-dispatch-pins.py --trusted-ref refs/remotes/origin/main --trusted-ref-name refs/remotes/origin/main --trusted-ref-label goreda/bridge@main 2>&1 | grep -E '^(DEBT_|DISPATCH_PINS_DEBT|BAD_ARG)' || true

# Landing is part of the push (main, 2026-12-27). Before this block, landing was a hand step: a queued packet waited
# for someone to remember `tools/land-patch.sh PATCH MSGFILE`, and the queue row's status was typed by hand - line 949
# says `landed` with an empty `landing_commit`. A step with no actor is not a step, so the push offers the queue to the
# runner, one packet per push. The runner refuses by name (L1-L7) and its refusals do not block other work: they are
# printed and aged - a refusal older than the age main set (12 hours) is a finding in the status line, not a red here.
# The offer step is its own file so it can be measured without pushing; a push that cannot run it says so rather than
# skipping silently.
bash tools/land-next-offer.sh --repo "$root" || echo "LAND_QUEUE_OFFER_UNMEASURED the offer step could not run, so no packet was offered and no refusal was aged"

# A GATE THAT MEASURED NOTHING IS NOT A GATE THAT PASSED (main, 2026-12-30 10:50). The machine reads this script's exit
# code and a reader reads its lines; while a not-applicable run exited zero, those two said different things. The pass
# line now carries the count beside the verdict, so a green with three silent gates cannot be mistaken for a green
# with three verdicts, and the count is kept so the question "how many gates declared themselves closed this week"
# has an answer that does not depend on anyone remembering.
# A GATE NOT-MEASURED TWICE IN A ROW IS A DEFECT IN ITS OWN INPUT WIRING (main, 2026-12-31). One could-not-measure
# is a fact about a push; the same gate twice is a fact about the gate, and it must not become a fourth quiet pass.
# The previous run's names are read from the one-line-per-run log this writes, so the rule has no memory of its own.
nm_file="${BRIDGE_NOT_MEASURED_LOG:-/workspace/bridge-rounds/GATES-NOT-MEASURED.tsv}"
nm_prev="$(tail -1 "$nm_file" 2>/dev/null | cut -f3)"
# The scope this push carried: a run over an empty scope is not a defect in anyone's wiring.
nm_scope="$(git diff --name-only "${GATE_BASE_SHA:-HEAD~1}" HEAD 2>/dev/null | wc -l | tr -d ' ')"
notapp_file="${BRIDGE_NOT_APPLICABLE_LOG:-/workspace/bridge-rounds/GATES-NOT-APPLICABLE.tsv}"
mkdir -p "$(dirname "$notapp_file")" 2>/dev/null || true
[ -s "$notapp_file" ] || printf 'at\tbase\tgates_ran\tgates_legacy_nothing_undercounts\tnames\thead\n' >> "$notapp_file" 2>/dev/null || true
printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$(date -Iseconds)" "$(git rev-parse --short HEAD)" "$gates" "$nothing" \
    "${notapp_names:-none}" "$(git log -1 --format=%s | cut -c1-80)" >> "$notapp_file" 2>/dev/null || true
# The twice-in-a-row check, run over the two lists as comma-separated sets: a name in both is a finding, printed
# with the gate's name, and counted on the pass line so a rising number cannot hide in the gate list.
nm_compare() {
    # The comparison itself, extracted so tools/test-prepush-not-measured-twice.py measures the rule that ships.
    # A pair is `gate:reason:ownscope`; it is a defect only when the SAME gate gave the SAME reason last time AND both
    # runs had a non-empty scope of its own. An empty own scope is a fact about what the gate was handed.
    _prev="$1"
    _now="$2"
    _out=""
    for _p in $(printf '%s\n' "$_now" | tr ',' ' '); do
        case "$_p" in *:empty) continue ;; esac
        case ",$_prev," in *",$_p,"*) _out="$_out${_out:+,}$_p" ;; esac
    done
    printf '%s' "$_out"
}
nm_twice="$(nm_compare "$nm_prev" "${notmeasured_pairs:-}")"
nm_twice_names="$(printf '%s\n' "$nm_twice" | tr ',' '\n' | sed 's/:reason=.*//' | tr '\n' ',' )"
nm_twice_names="${nm_twice_names%,}"
if [ -n "$nm_twice" ]; then
    printf '%s\n' "$nm_twice" | tr ',' '\n' | while read -r _n; do
        [ -n "$_n" ] || continue
        echo "PREPUSH_NOT_MEASURED_TWICE $_n scope_files=$nm_scope - the same gate gave the same reason on the previous push too with a non-empty scope of its OWN (the pair above carries that scope, not this one: scope_files=$nm_scope is push-wide context and is never the fire condition); that is a defect in its input wiring, not a pass"
    done
fi
printf '%s\t%s\t%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$(git rev-parse --short=9 HEAD)" "${notmeasured_pairs:-none}" "scope_files=$nm_scope" >> "$nm_file" 2>/dev/null || true
echo "PREPUSH_OK gates_ran=$gates gates_not_measured=$not_measured gates_not_measured_twice=${nm_twice_names:-none} gates_not_measured_reasons=${notmeasured_pairs:-none} gates_not_measured_log=$nm_file gates_not_measured_names=${notmeasured_names:-none} gates_zero_scope=$zero_scope gates_zero_scope_names=${zeroscope_names:-none} gates_zero_scope_fields=${zeroscope_fields:-none} gates_legacy_nothing_undercounts=$nothing gates_legacy_nothing_undercounts_names=${notapp_names:-none} gates_legacy_nothing_undercounts_note=the-old-underscore-grep-undercounts-read-gates_not_measured history=$notapp_file - the exit reads the gates, and a "
echo "  gates_not_measured counts runs that said NOTHING_TO_MEASURE, NOTHING, NOT_APPLICABLE, NOT_MEASURABLE or any *_NOT_RUN: they are not passes, and they are not inside gates_ran's green. The list is the classifier's own vocabulary in tools/verdict-class.sh, which puts all five in the not-measured class"
echo "  gates_legacy_nothing_undercounts is the OLD grep and it undercounts: it matches only names ending exactly _NOTHING, because \\b does not hold after an underscore. It is kept, and named for its fault, so the question it answered can still be asked; gates_not_measured is the count to read"
echo "  a gate that said it could not measure is named in gates_not_measured_names by its script basename, comma-joined"
echo "  gates_zero_scope counts gates that PASSED while their own line carried a zero population (judged|packets|rows|cards|checked|measured|files_read=0); gates_zero_scope_names names them and gates_zero_scope_fields names the field each was read from. A zero population under an OK is not a pass over the thing the gate exists for, and it is not counted inside gates_ran's green"

