#!/usr/bin/env bash
# EMERGENCY STOP. Instantly severs lab networking by taking the lab bridges
# administratively down (VMs keep running, evidence in RAM is preserved).
#
#   sudo ./estop.sh cut [all|enterprise|practice]     # no questions asked
#   sudo ./estop.sh cut all --hard                    # also force-stop every VM in the set
#   sudo ./estop.sh status
#   sudo ./estop.sh restore [all|enterprise|practice] # asks for confirmation
#
# Anyone on the escalation list may run `cut`. Only the overseer or deputy may
# `restore`, after the incident note is written (runbooks/09-emergency-stop.md).
# NOTE: `ifreload -a` or a host reboot brings bridges back up — if the cause is
# not fixed, also run with --hard or isolate the specific VM (isolate-vm.sh).
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
ns_require_pve

action=${1:-status}
scope=${2:-all}
hard=0; [[ "${3:-}" == "--hard" || "${2:-}" == "--hard" ]] && hard=1
[[ "$scope" == "--hard" ]] && scope=all

case "$scope" in
  all)        bridges=$NS_LAB_BRIDGES;        ids=$NS_ALL_IDS ;;
  enterprise) bridges=$NS_ENTERPRISE_BRIDGES; ids=$NS_ENTERPRISE_IDS ;;
  practice)   bridges=$NS_PRACTICE_BRIDGES;   ids=$NS_PRACTICE_IDS ;;
  *) die "scope must be all|enterprise|practice" ;;
esac

case "$action" in
  cut)
    for b in $bridges; do
      ip link set dev "$b" down && ns_log "ESTOP bridge $b DOWN"
    done
    if (( hard )); then
      for id in $ids; do
        if ns_vm_exists "$id" && qm status "$id" | grep -q running; then
          qm stop "$id" --skiplock 1 && ns_log "ESTOP hard-stopped $id $(ns_name "$id")"
        fi
      done
    fi
    echo "Lab network for '$scope' is CUT. Now: notify overseer/deputy, preserve evidence, write incident note."
    ;;
  restore)
    echo "Restoring bridges: $bridges"
    ns_confirm RESTORE
    for b in $bridges; do
      ip link set dev "$b" up && ns_log "ESTOP bridge $b UP (restored)"
    done
    echo "Rerun proxmox/host-isolation-check.sh and the flow tests before resuming exercises."
    ;;
  status)
    for b in $NS_LAB_BRIDGES; do
      printf '%-8s %s\n' "$b" "$(ip -br link show dev "$b" 2>/dev/null | awk '{print $2}' || echo MISSING)"
    done
    ;;
  *) die "usage: estop.sh cut|restore|status [all|enterprise|practice] [--hard]" ;;
esac
