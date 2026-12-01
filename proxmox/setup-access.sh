#!/usr/bin/env bash
# Create Proxmox pools, groups, roles and ACLs for the lab. Idempotent.
# Dry run by default; --apply to execute. Individual user accounts are created
# separately (runbooks/11-intern-access.md) and only ever added to groups.
#
# Design:
#   ns-overseer  : full VM admin on both pools + backups (root@pam stays break-glass only)
#   ns-engineers : VM admin on both pools; may attach NICs ONLY to lab bridges
#                  (SDN.Use per bridge) — they cannot plug a lab VM into vmbr0
#   ns-red       : console + power on Red VMs only
#   ns-blue      : console + power on Blue VMs only
# Nobody but root gets Sys.*, Permissions.Modify or anything on "/".
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
[[ "${1:-}" == "--apply" ]] && APPLY=1
(( APPLY )) && ns_require_pve

RED_IDS=$NS_RED_IDS     # from registry `access: red`
BLUE_IDS=$NS_BLUE_IDS   # from registry `access: blue`

exists() { # kind name
  (( APPLY )) || return 1
  case $1 in
    pool)  pveum pool list  2>/dev/null | grep -qw "$2" ;;
    group) pveum group list 2>/dev/null | grep -qw "$2" ;;
    role)  pveum role list  2>/dev/null | grep -qw "$2" ;;
  esac
}

for p in northstar-enterprise northstar-practice; do
  exists pool "$p" || run pveum pool add "$p" --comment "Northstar range ($p)"
done
for g in ns-overseer ns-engineers ns-red ns-blue; do
  exists group "$g" || run pveum group add "$g" --comment "Northstar $g"
done
exists role NSConsole || run pveum role add NSConsole --privs "VM.Audit VM.Console VM.PowerMgmt"

for p in northstar-enterprise northstar-practice; do
  run pveum acl modify "/pool/$p" --groups ns-overseer  --roles PVEVMAdmin
  run pveum acl modify "/pool/$p" --groups ns-engineers --roles PVEVMAdmin
done
for s in "$NS_VM_STORAGE" local; do
  run pveum acl modify "/storage/$s" --groups ns-engineers,ns-overseer --roles PVEDatastoreUser
done
if [[ "$NS_BACKUP_STORAGE" != SET-ME ]]; then
  run pveum acl modify "/storage/$NS_BACKUP_STORAGE" --groups ns-overseer,ns-engineers --roles PVEDatastoreUser
fi
# Bridges: grant per lab bridge (and restore-test twin), never the whole zone.
for b in $NS_LAB_BRIDGES; do
  rb="vmbr$((NS_RESTORE_BRIDGE_OFFSET + ${b#vmbr}))"
  run pveum acl modify "/sdn/zones/localnetwork/$b"  --groups ns-engineers,ns-overseer --roles PVESDNUser
  run pveum acl modify "/sdn/zones/localnetwork/$rb" --groups ns-engineers,ns-overseer --roles PVESDNUser
done
for id in $RED_IDS;  do run pveum acl modify "/vms/$id" --groups ns-red  --roles NSConsole; done
for id in $BLUE_IDS; do run pveum acl modify "/vms/$id" --groups ns-blue --roles NSConsole; done

cat <<'EOF'

Next (by hand, per person — see runbooks/11-intern-access.md):
  pveum user add <first.last>@pve --comment "<role> <cohort>" --expire <unix-ts-end-of-internship>
  pveum passwd <first.last>@pve
  pveum user modify <first.last>@pve --groups ns-red      # or ns-blue / ns-engineers
  Each person enrols TOTP at first login (Datacenter → Permissions → Two Factor). Verify in the GUI.
Role swap = change the group. Offboarding = pveum user modify <user> --enable 0 (keep for audit).
EOF
