#!/usr/bin/env bash
# EMERGENCY STOP. Instantly severs lab networking on EVERY lab node by taking
# the lab bridges administratively down (VMs keep running, evidence in RAM is
# preserved). Run it from any node: remote nodes are reached over the cluster's
# root SSH.
#
#   sudo ./estop.sh cut [all|enterprise|practice]     # no questions asked
#   sudo ./estop.sh cut all --hard                    # also force-stop every VM in the set
#   sudo ./estop.sh status
#   sudo ./estop.sh restore [all|enterprise|practice] # asks for confirmation
#
# Anyone on the escalation list may run `cut`. Only the overseer or deputy may
# `restore`, after the incident note is written (runbooks/09-emergency-stop-and-incidents.md).
# NOTE: `ifreload -a` or a node reboot brings bridges back up. If the cause is
# not fixed, also use --hard or isolate the specific VM (isolate-vm.sh).
# If a node can't be reached over SSH, the script says so: cut that node from
# its own console/GUI shell (or power it off).
set -uo pipefail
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

failed=0; done_nodes=""; missed_nodes=""
case "$action" in
  cut)
    # Bridges exist on every node; cut them everywhere so a migrated VM is cut too.
    for node in $NS_NODES; do
      if ns_on_node "$node" "for b in $bridges; do ip link set dev \$b down 2>/dev/null; done"; then
        ns_log "ESTOP node=$node bridges DOWN: $bridges"; done_nodes+=" $node"
      else
        echo "!! could not reach $node — cut it from its own console NOW" >&2; failed=1; missed_nodes+=" $node"
      fi
    done
    if (( hard )); then
      for id in $ids; do
        node=$(ns_node "$id")
        if ns_on_node "$node" "qm status $id 2>/dev/null | grep -q running && qm stop $id --skiplock 1"; then
          ns_log "ESTOP hard-stopped $id $(ns_name "$id") on $node"
        fi
      done
    fi
    echo "Lab network for '$scope' is CUT on:${done_nodes:- NOTHING}."
    [[ -n "$missed_nodes" ]] && echo "!! NOT CUT on:$missed_nodes — go to that node's console/GUI shell and run: sudo proxmox/estop.sh cut $scope (or power it off)"
    echo "Now: notify overseer/deputy, preserve evidence, write incident note."
    ;;
  restore)
    echo "Restoring bridges on $NS_NODES: $bridges"
    ns_confirm RESTORE
    for node in $NS_NODES; do
      if ns_on_node "$node" "for b in $bridges; do ip link set dev \$b up; done"; then
        ns_log "ESTOP node=$node bridges UP (restored)"
      else
        echo "!! could not reach $node" >&2; failed=1
      fi
    done
    echo "Rerun proxmox/host-isolation-check.sh on every node and the flow tests before resuming exercises."
    ;;
  status)
    for node in $NS_NODES; do
      echo "== $node"
      ns_on_node "$node" "for b in $NS_LAB_BRIDGES; do printf '%-8s %s\n' \$b \$(ip -br link show dev \$b 2>/dev/null | awk '{print \$2}' || echo MISSING); done" \
        || { echo "   unreachable"; failed=1; }
    done
    ;;
  *) die "usage: estop.sh cut|restore|status [all|enterprise|practice] [--hard]" ;;
esac
exit "$failed"
