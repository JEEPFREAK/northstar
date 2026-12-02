#!/usr/bin/env bash
# Isolated restore test: restore the latest PBS backup of a VM set as NEW VMs
# (VMID + offset) wired ONLY to the restore-test bridges (vmbrNN -> vmbr9NN),
# so duplicate hostnames/SIDs/IPs never meet the live lab. Measures recovery time.
#
#   sudo ./restore-set.sh ad                      # dry run: what would be restored
#   sudo ./restore-set.sh ad --apply              # restore
#   sudo ./restore-set.sh ad --apply --start      # restore + boot in order
#   sudo ./restore-set.sh ad --apply --destroy    # remove the restored copies afterwards
#
# Prerequisite: generated/proxmox/restore-bridges.northstar appended to
# /etc/network/interfaces and `ifreload -a` run.
# For a real disaster (live VM gone) restore IN PLACE instead — runbooks/08.
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"

set_arg=${1:?usage: restore-set.sh SET [--apply] [--start|--destroy]}
shift
start=0; destroy=0
for a in "$@"; do
  case "$a" in --apply) APPLY=1 ;; --start) start=1 ;; --destroy) destroy=1 ;; *) die "unknown option $a" ;; esac
done
ns_require_pve
[[ "$NS_BACKUP_STORAGE" != SET-ME ]] || die "backup_storage is SET-ME in the registry"
read -r -a ids <<<"$(ns_ids "$set_arg")"
(( ${#ids[@]} > 0 )) || die "set '$set_arg' resolved to no VMs"
if (( APPLY )); then ns_require_local "${ids[@]}"; fi
off=$NS_RESTORE_VMID_OFFSET
boff=$NS_RESTORE_BRIDGE_OFFSET

if (( destroy )); then
  for id in "${ids[@]}"; do
    nid=$((id + off))
    ns_vm_exists "$nid" || continue
    qm config "$nid" | grep -q 'restore-test' || die "VM $nid is not tagged restore-test — refusing to destroy"
    run qm stop "$nid" --skiplock 1 || true
    run qm destroy "$nid" --purge 1
  done
  exit 0
fi

t0=$(date +%s)
ns_log "RESTORE-TEST set=$set_arg apply=$APPLY"
for id in "${ids[@]}"; do
  nid=$((id + off))
  vol=$(pvesm list "$NS_BACKUP_STORAGE" --content backup --vmid "$id" 2>/dev/null | awk 'NR>1{print $1}' | sort | tail -1)
  [[ -n "$vol" ]] || die "no backup of $id $(ns_name "$id") on $NS_BACKUP_STORAGE"
  ns_vm_exists "$nid" && die "VMID $nid already exists — run with --destroy first"
  echo "restore $id $(ns_name "$id") from $vol -> $nid"
  run qmrestore "$vol" "$nid" --storage "$NS_VM_STORAGE" --unique 0
  if (( APPLY )); then
    # rewire every NIC to its restore-test twin BEFORE anything can boot
    while IFS= read -r line; do
      key=${line%%:*}; val=${line#*: }
      br=$(tr ',' '\n' <<<"$val" | awk -F= '$1=="bridge"{print $2}')
      num=${br#vmbr}
      [[ "$num" =~ ^[0-9]+$ ]] || die "VM $nid $key on unexpected bridge $br"
      nbr="vmbr$((boff + num))"
      ip link show "$nbr" >/dev/null 2>&1 || die "restore bridge $nbr missing (append restore-bridges.northstar)"
      qm set "$nid" "--$key" "${val/bridge=$br/bridge=$nbr}" >/dev/null
    done < <(qm config "$nid" | grep -E '^net[0-9]+:')
    qm set "$nid" --name "RT-$(ns_name "$id")" --onboot 0 --protection 0 --tags "northstar;restore-test" >/dev/null
    # hard safety assertion: no NIC may remain on a live lab bridge
    if qm config "$nid" | grep -E '^net[0-9]+:' | grep -qE "bridge=($(tr ' ' '|' <<<"$NS_LAB_BRIDGES"))(,|$)"; then
      qm set "$nid" --protection 0 >/dev/null; die "VM $nid still on a live bridge — aborting"
    fi
  fi
done
ns_log "RESTORE-TEST restored ${#ids[@]} VM(s) in $(( $(date +%s) - t0 ))s"

if (( start )); then
  mapfile -t up < <(ns_sort_boot asc "${ids[@]}")
  prev=""
  for id in "${up[@]}"; do
    b=$(ns_boot "$id")
    if [[ -n "$prev" && "$b" != "$prev" ]]; then run sleep 60; fi
    run qm start "$((id + off))"
    prev=$b
  done
  ns_log "RESTORE-TEST started; total elapsed $(( $(date +%s) - t0 ))s — now run the verification checklist (runbooks/08)"
fi
