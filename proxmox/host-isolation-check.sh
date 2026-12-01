#!/usr/bin/env bash
# Read-only isolation audit of the Proxmox node. Run before ANY vulnerable VM
# starts, after every host change/upgrade, and in every Phase gate.
#
#   sudo ./host-isolation-check.sh | tee ../tests/evidence/host-check-$(date +%Y%m%d-%H%M).txt
#
# Exit 0 = no FAIL lines. WARN lines are judgement calls the overseer signs off.
# shellcheck disable=SC2015,SC2086  # pass/fail always return 0; ID lists split on purpose
set -uo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
ns_require_pve

fails=0; warns=0
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; fails=$((fails + 1)); }
note() { echo "WARN  $*"; warns=$((warns + 1)); }

in_list() { local x=$1; shift; local y; for y in "$@"; do [[ "$x" == "$y" ]] && return 0; done; return 1; }

echo "Northstar host isolation check — $(hostname) — $(date -u +%FT%TZ)"
echo "registry sets: $(sha256sum "$NS_SETS" | cut -c1-16)"
echo

# shellcheck disable=SC2206
practice_ids=($NS_PRACTICE_IDS)
# shellcheck disable=SC2206
enterprise_ids=($NS_ENTERPRISE_IDS)

# 1. Lab bridges: exist, no addresses, IPv6 off, only registered VM taps as ports
for b in $NS_LAB_BRIDGES; do
  if ! ip link show "$b" >/dev/null 2>&1; then fail "$b does not exist"; continue; fi
  v4=$(ip -4 -o addr show dev "$b" 2>/dev/null)
  v6=$(ip -6 -o addr show dev "$b" 2>/dev/null)
  [[ -z "$v4" ]] && pass "$b has no IPv4 address" || fail "$b has IPv4 address: $v4"
  [[ -z "$v6" ]] && pass "$b has no IPv6 address (incl. link-local)" || fail "$b has IPv6 address — host reachable from lab: $v6"
  d6=$(cat "/proc/sys/net/ipv6/conf/$b/disable_ipv6" 2>/dev/null || echo missing)
  [[ "$d6" == 1 ]] && pass "$b disable_ipv6=1" || fail "$b disable_ipv6=$d6 (post-up line missing from /etc/network/interfaces?)"
  is_practice=0; in_list "$b" $NS_PRACTICE_BRIDGES && is_practice=1
  for port in /sys/class/net/"$b"/brif/*; do
    [[ -e "$port" ]] || continue
    p=$(basename "$port")
    if [[ "$p" =~ ^(tap|fwpr|fwln|veth)([0-9]+)i([0-9]+)$ || "$p" =~ ^(tap|fwpr|fwln|veth)([0-9]+)p([0-9]+)$ ]]; then
      id=${BASH_REMATCH[2]}
      if (( is_practice )); then
        in_list "$id" "${practice_ids[@]}" && pass "$b port $p belongs to practice VM $id $(ns_name "$id")" \
          || fail "$b port $p: VM $id $(ns_name "$id") is NOT a practice VM — practice lane breached"
      else
        in_list "$id" "${enterprise_ids[@]}" && pass "$b port $p belongs to enterprise VM $id $(ns_name "$id")" \
          || fail "$b port $p: VM $id $(ns_name "$id") is not a registered enterprise VM"
      fi
    else
      fail "$b has non-VM port $p (physical NIC, bond, VLAN or other bridge?) — bridge must have no uplink"
    fi
  done
done

# 2. Every registered VM's NICs match the registry (bridge + MAC)
for spec in $NS_NICS; do
  IFS=/ read -r id idx bridge mac <<<"$spec"
  ns_vm_exists "$id" || { note "VM $id $(ns_name "$id") not created yet"; continue; }
  line=$(qm config "$id" | awk -v k="net$idx:" '$1==k{print $2}')
  if [[ -z "$line" ]]; then fail "VM $id net$idx missing (registry expects $bridge)"; continue; fi
  actual_bridge=$(tr ',' '\n' <<<"$line" | awk -F= '$1=="bridge"{print $2}')
  actual_mac=$(tr ',' '\n' <<<"$line" | head -1 | cut -d= -f2)
  [[ "$actual_bridge" == "$bridge" ]] && pass "VM $id net$idx on $bridge" || fail "VM $id $(ns_name "$id") net$idx is on '$actual_bridge', registry says $bridge"
  [[ "${actual_mac^^}" == "${mac^^}" ]] || fail "VM $id net$idx MAC $actual_mac != registry $mac (DHCP reservations will break)"
done
# extra NICs not in registry
for id in $NS_ALL_IDS; do
  ns_vm_exists "$id" || continue
  while read -r key _; do
    idx=${key#net}; idx=${idx%:}
    grep -q " $id/$idx/\|^$id/$idx/" <<<" $NS_NICS" || fail "VM $id $(ns_name "$id") has unregistered NIC $key"
  done < <(qm config "$id" | grep -E '^net[0-9]+:')
done

# 3. Nothing unregistered sits on a lab bridge, and no VM sits on both worlds
for id in $(qm list | awk 'NR>1{print $1}'); do
  in_list "$id" $NS_ALL_IDS && continue
  (( id >= NS_RESTORE_VMID_OFFSET )) && continue
  if qm config "$id" | grep -E '^net[0-9]+:' | grep -qE "bridge=($(tr ' ' '|' <<<"$NS_LAB_BRIDGES"))(,|$)"; then
    fail "unregistered VM $id is attached to a lab bridge"
  fi
done

# 4. Autostart, HA and cluster hazards
for id in $NS_ALL_IDS; do
  ns_vm_exists "$id" || continue
  qm config "$id" | grep -q '^onboot: 1' && note "VM $id $(ns_name "$id") has onboot=1 (lab should not self-start after host reboot)"
done
if command -v ha-manager >/dev/null && ha-manager status 2>/dev/null | grep -qE "vm:($(tr ' ' '|' <<<"$NS_ALL_IDS"))\b"; then
  fail "a Northstar VM is HA-managed — HA could migrate it to a node where these bridges differ"
fi
if [[ -e /etc/pve/corosync.conf ]]; then
  note "node is in a cluster: confirm NO other node defines $NS_LAB_BRIDGES with a physical uplink, and pin lab VMs here"
fi

# 5. Management plane exposure (defence in depth — bridges above already have no address)
if grep -qs '^LISTEN_IP=' /etc/default/pveproxy; then pass "pveproxy LISTEN_IP set: $(grep '^LISTEN_IP=' /etc/default/pveproxy)"
else note "pveproxy listens on all addresses (set LISTEN_IP in /etc/default/pveproxy to the mgmt IP)"; fi
if sshd -T 2>/dev/null | grep -q '^listenaddress 0.0.0.0\|^listenaddress \[::\]'; then
  note "sshd listens on all addresses (set ListenAddress to the mgmt IP)"
else pass "sshd ListenAddress restricted"; fi
[[ "$(sysctl -n net.ipv4.ip_forward)" == 0 ]] && pass "host IPv4 forwarding off" || note "host ip_forward=1 (harmless only while lab bridges have no address)"

echo
echo "SUMMARY: $fails FAIL, $warns WARN"
(( fails == 0 ))
