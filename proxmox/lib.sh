#!/usr/bin/env bash
# Shared helpers for Northstar Proxmox scripts. Sourced, never run directly.
# Everything about the lab (IDs, bridges, MACs, boot order) comes from
# generated/proxmox/sets.env, which tools/ns.py builds from the registry.

NS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NS_SETS="$NS_DIR/generated/proxmox/sets.env"
if [[ ! -r "$NS_SETS" ]]; then
  echo "ERROR: $NS_SETS missing — run: python3 tools/ns.py generate" >&2
  exit 1
fi
# shellcheck source=../generated/proxmox/sets.env
source "$NS_SETS"

NS_LOG=/var/log/northstar-ops.log
APPLY=${APPLY:-0}

die()  { echo "ERROR: $*" >&2; exit 1; }
warn() { echo "WARN:  $*" >&2; }

ns_log() {
  local line
  line="$(date -u +%FT%TZ) user=${SUDO_USER:-$(id -un)} $(basename "$0"): $*"
  echo "$line"
  if [[ -w "$(dirname "$NS_LOG")" ]]; then echo "$line" >> "$NS_LOG"; fi
}

# run CMD...  — executes only when APPLY=1, otherwise prints
run() {
  if (( APPLY )); then
    ns_log "RUN $*"
    "$@"
  else
    printf 'DRY-RUN:'; printf ' %q' "$@"; echo
  fi
}

ns_require_pve() {
  command -v qm >/dev/null 2>&1 || die "run this on the Proxmox node"
  [[ $EUID -eq 0 ]] || die "run as root (sudo)"
  local n ok=0
  for n in $NS_NODES; do [[ "$(hostname)" == "$n" ]] && ok=1; done
  (( ok )) || die "this host is $(hostname); the lab nodes are: $NS_NODES"
}

# registered node of a VMID
ns_node() {
  local kv
  for kv in $NS_NODE_OF; do
    if [[ "${kv%%=*}" == "$1" ]]; then echo "${kv#*=}"; return 0; fi
  done
  echo "?"
}

# die unless every given VMID is registered on THIS node (qm only acts locally)
ns_require_local() {
  local id bad=""
  for id in "$@"; do [[ "$(ns_node "$id")" == "$(hostname)" ]] || bad+=" $id($(ns_node "$id"))"; done
  [[ -z "$bad" ]] || die "these VMs live on another node — run this there:$bad"
}

# run a command on a node: locally, or over the cluster's root SSH
ns_on_node() {
  local node=$1; shift
  if [[ "$node" == "$(hostname)" ]]; then bash -c "$*"
  else ssh -o BatchMode=yes -o ConnectTimeout=5 "root@$node" "$*"; fi
}

ns_name() {
  local kv
  for kv in $NS_NAMES; do
    if [[ "${kv%%=*}" == "$1" ]]; then echo "${kv#*=}"; return 0; fi
  done
  echo "UNREGISTERED"
}

ns_boot() {
  local kv
  for kv in $NS_BOOT_ORDER; do
    if [[ "${kv%%:*}" == "$1" ]]; then echo "${kv#*:}"; return 0; fi
  done
  echo 9
}

# ns_ids SET  -> prints VMIDs. SET: enterprise|practice|ad|reset|all|"id id id"
ns_ids() {
  case "$1" in
    enterprise) echo "$NS_ENTERPRISE_IDS" ;;
    practice)   echo "$NS_PRACTICE_IDS" ;;
    ad)         echo "$NS_AD_SET_IDS" ;;
    reset)      echo "$NS_RESET_IDS" ;;
    all)        echo "$NS_ALL_IDS" ;;
    *)
      [[ "$1" =~ ^[0-9\ ]+$ ]] || die "unknown set '$1' (enterprise|practice|ad|reset|all|<vmid list>)"
      local id
      for id in $1; do
        [[ "$(ns_name "$id")" != UNREGISTERED ]] || die "VMID $id is not in the registry"
      done
      echo "$1" ;;
  esac
}

# sort IDs by boot order (asc) or reverse (desc)
ns_sort_boot() {
  local dir=$1; shift
  local id
  for id in "$@"; do echo "$(ns_boot "$id") $id"; done |
    if [[ "$dir" == desc ]]; then sort -k1,1nr -k2,2nr; else sort -k1,1n -k2,2n; fi |
    awk '{print $2}'
}

ns_vm_exists() { qm status "$1" >/dev/null 2>&1; }

ns_confirm() {
  local word=$1 reply
  read -r -p "Type $word to continue: " reply
  [[ "$reply" == "$word" ]] || die "not confirmed"
}
