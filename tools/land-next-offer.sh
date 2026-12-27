#!/usr/bin/env bash
# land-next-offer.sh - offer ONE queued packet to the landing runner, and give its refusal an age.
#
#   tools/land-next-offer.sh [--repo DIR]
#
# Called by bridge-prepush.sh, which must not stop when a landing is refused: the refusal is printed, aged, and the push
# continues. This step lives in its own file for the reason the runner does - a step that only exists inside a push
# cannot be measured except by pushing, and a step nobody has watched fire is still an intention.
#
# Every run prints one line, whatever happens:
#   LAND_QUEUE_NO_AUTHORITY   desk-records/land-authority.tsv is absent or has no row: nothing is offered at all, and
#                             the step is dormant rather than quiet
#   LAND_QUEUE_LANDED         the runner landed the packet
#   LAND_QUEUE_LANDED_RED     the commit resolves and the witness is red: a defect card, not a landing
#   LAND_QUEUE_REFUSED        the runner refused it by name; the refusal is fed to check-refused-age.py under
#                             surface=landing, so it ages like every other refusal (main set the limit: 12 hours)
#   LAND_QUEUE_ALREADY        the tree already carries every post-image
#   LAND_QUEUE_UNVERIFIED     the runner's verdict could not be read
#   LAND_QUEUE_NOT_OFFERED    how many authority rows this push did NOT offer (one packet per push)
#
# A refused landing is not a red here: the packet does not block other work, and the clock is what makes it visible.
set -uo pipefail

REPO=""
while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO="${2:-}"; shift 2;;
    *) echo "land-next-offer: unknown argument $1"; exit 2;;
  esac
done
REPO="${REPO:-$(git rev-parse --show-toplevel 2>/dev/null)}"
if [ -z "$REPO" ] || [ ! -d "$REPO/.git" ]; then
  echo "LAND_QUEUE_UNVERIFIED no repository at ${REPO:-<none>}, so no packet was offered"
  exit 0
fi

RUNNER="$REPO/tools/land-next.sh"
if [ ! -f "$RUNNER" ]; then
  echo "LAND_QUEUE_NO_RUNNER file=tools/land-next.sh is not in this tree, so no packet was offered and no refusal was aged. The runner arrived after the base these patches were cut on (absent at d7af5884, present at a189d0db): a landing step without its actor is the same empty step this whole change is about"
  exit 0
fi

AUTH="$REPO/desk-records/land-authority.tsv"
if [ ! -f "$AUTH" ]; then
  echo "LAND_QUEUE_NO_AUTHORITY file=desk-records/land-authority.tsv no packet is offered to the landing runner: the table that says which packet may be written does not exist, so this step is dormant, not quiet"
  exit 0
fi
# The table carries @policy rows and a column header besides packet rows; a count that took them for packets would
# authorize nothing while reporting a queue. Only packet rows count.
rows=$(awk -F'\t' '$1 != "" && $1 != "packet" && substr($1, 1, 1) != "@" && substr($1, 1, 1) != "#" {n++} END {print n+0}' "$AUTH")

# The table's own rules are checked before a packet is offered: a row naming a tree nobody allows, or an integrator
# nobody declares, is refused by name here rather than trusted by the runner one step later.
if [ -f "$REPO/tools/check-land-authority.py" ]; then
  auth_out=$(python3 "$REPO/tools/check-land-authority.py" --file "$AUTH" 2>&1)
  case "$auth_out" in
    *"verdict=OK"*) ;;
    *) printf '%s\n' "$auth_out"
       echo "LAND_QUEUE_AUTHORITY_INVALID file=desk-records/land-authority.tsv the table does not satisfy its own rules, so no packet was offered"
       exit 0 ;;
  esac
fi
if [ "${rows:-0}" = "0" ]; then
  echo "LAND_QUEUE_NO_AUTHORITY file=desk-records/land-authority.tsv rows=0 the table carries no packet row, so nothing is offered"
  exit 0
fi

packet=$(awk -F'\t' '$1 != "" && $1 != "packet" && substr($1, 1, 1) != "@" && substr($1, 1, 1) != "#" {print $1; exit}' "$AUTH")
patch=$(awk -F'\t' -v p="$packet" '$1==p {print $3; exit}' "$AUTH")
message=$(awk -F'\t' -v p="$packet" '$1==p {print $4; exit}' "$AUTH")
[ "${rows:-0}" -gt 1 ] && echo "LAND_QUEUE_NOT_OFFERED rows=$rows offered=1 note=one packet per push, so $((rows - 1)) authority row(s) wait behind this one"

case "$patch" in "") ;; /*) ;; *) patch="$REPO/$patch";; esac
case "$message" in "") ;; /*) ;; *) message="$REPO/$message";; esac

out="$(bash "$RUNNER" --repo "$REPO" --packet "$REPO/$packet" --patch "$patch" --message "$message" --authority "$AUTH" 2>&1)"
printf '%s\n' "$out" | grep -E '^REFUSED |LAND-NEXT verdict=' || true

code=$(printf '%s' "$out" | sed -n 's/.*LAND-NEXT verdict=refused:\([A-Za-z0-9_-]*\).*/\1/p' | head -1)
reason=$(printf '%s' "$out" | grep -m1 '^REFUSED ' | sed 's/^REFUSED [A-Z_0-9]* - //')

case "$out" in
  *"verdict=landed "*)
    echo "LAND_QUEUE_LANDED packet=$packet" ;;
  *"verdict=landed-red"*)
    echo "LAND_QUEUE_LANDED_RED packet=$packet the commit resolves and the witness is red; it goes back as a defect card" ;;
  *"verdict=refused:"*)
    echo "LAND_QUEUE_REFUSED packet=$packet code=$code reason=$reason"
    printf 'landing\t%s\t%s\t%s\n' "$packet" "$code" "$reason" | python3 "$REPO/tools/check-refused-age.py" ;;
  *"verdict=already-landed"*)
    echo "LAND_QUEUE_ALREADY packet=$packet" ;;
  *)
    echo "LAND_QUEUE_UNVERIFIED packet=$packet the runner's verdict could not be read" ;;
esac
exit 0
