#!/usr/bin/env bash
# Take a named checkpoint (snapshot + optional PBS backup) of a VM set.
#
#   sudo ./checkpoint.sh CP02 enterprise --cold --backup            # dry run
#   sudo ./checkpoint.sh CP02 enterprise --cold --backup --apply    # do it
#   sudo ./checkpoint.sh PRAC-READY practice --vmstate --backup --apply
#
#   --cold     shut the set down (reverse boot order), snapshot, back up, start in boot order.
#              Use for CP01/CP02/CP03: gives one consistent point in time for AD + members.
#   --vmstate  include RAM in the snapshot (instant resume; good for practice resets).
#   --backup   also vzdump to the PBS storage from the registry (a snapshot is NOT a backup).
#
# Snapshot name: <CP>_<YYYYMMDD>. Paste the printed summary into each systems/<host>.md.
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"

cp=${1:?usage: checkpoint.sh NAME SET [--cold] [--vmstate] [--backup] [--apply]}
set_arg=${2:?set: enterprise|practice|ad|all|"ids"}
shift 2
cold=0; vmstate=0; backup=0
for a in "$@"; do
  case "$a" in
    --cold) cold=1 ;; --vmstate) vmstate=1 ;; --backup) backup=1 ;; --apply) APPLY=1 ;;
    *) die "unknown option $a" ;;
  esac
done
[[ "$cp" =~ ^[A-Za-z][A-Za-z0-9-]*$ ]] || die "checkpoint name must start with a letter: letters, digits, dashes"
(( APPLY )) && ns_require_pve
(( backup )) && [[ "$NS_BACKUP_STORAGE" == SET-ME ]] && die "backup_storage is SET-ME in the registry"
(( cold && vmstate )) && die "--vmstate makes no sense with --cold"

snap="${cp}_$(date -u +%Y%m%d)"
# shellcheck disable=SC2046
read -r -a ids <<<"$(ns_ids "$set_arg")"
(( ${#ids[@]} > 0 )) || die "set '$set_arg' resolved to no VMs"
if (( APPLY )); then ns_require_local "${ids[@]}"; fi
mapfile -t down < <(ns_sort_boot desc "${ids[@]}")
mapfile -t up   < <(ns_sort_boot asc  "${ids[@]}")
t0=$(date +%s)
ns_log "CHECKPOINT $snap set=$set_arg cold=$cold vmstate=$vmstate backup=$backup apply=$APPLY"

if (( cold )); then
  for id in "${down[@]}"; do
    if (( APPLY )) && ! qm status "$id" | grep -q running; then continue; fi
    run qm shutdown "$id" --timeout 300
  done
fi

for id in "${ids[@]}"; do
  desc="$cp by ${SUDO_USER:-$(id -un)} $(date -u +%FT%TZ)"
  if (( vmstate )); then run qm snapshot "$id" "$snap" --vmstate 1 --description "$desc"
  else run qm snapshot "$id" "$snap" --description "$desc"; fi
done

if (( backup )); then
  run vzdump "${ids[@]}" --storage "$NS_BACKUP_STORAGE" --mode snapshot --notes-template "{{guestname}} $snap"
fi

if (( cold )); then
  prev=""
  for id in "${up[@]}"; do
    b=$(ns_boot "$id")
    if [[ -n "$prev" && "$b" != "$prev" ]]; then run sleep 45; fi
    run qm start "$id"
    prev=$b
  done
fi

echo
echo "== Record in systems/<host>.md → Recovery =="
for id in "${ids[@]}"; do
  vol="(dry run)"
  if (( APPLY && backup )); then
    vol=$(pvesm list "$NS_BACKUP_STORAGE" --content backup --vmid "$id" 2>/dev/null | awk 'NR>1{print $1}' | sort | tail -1)
  fi
  printf '%-5s %-15s snapshot=%s backup=%s\n' "$id" "$(ns_name "$id")" "$snap" "$vol"
done
echo "elapsed: $(( $(date +%s) - t0 ))s"
