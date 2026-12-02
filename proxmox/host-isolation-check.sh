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

me=$(hostname)
sdn=0; [[ "${NS_LAB_NETWORK:-local-bridges}" == sdn-vxlan ]] && sdn=1
reg_bridge() { # VMID NICIDX -> registered bridge, or empty
  local spec
  for spec in $NS_NICS; do
    IFS=/ read -r sid sidx sbr _ <<<"$spec"
    if [[ "$sid" == "$1" && "$sidx" == "$2" ]]; then echo "$sbr"; return; fi
  done
}

# 0. Placement: every registered VM is on its registered node (cluster-wide view)
while read -r vid vnode; do
  in_list "$vid" $NS_ALL_IDS || continue
  want=$(ns_node "$vid")
  if [[ "$vnode" == "$want" ]]; then pass "VM $vid $(ns_name "$vid") is on $vnode"
  elif (( sdn )); then note "VM $vid $(ns_name "$vid") runs on $vnode (suggested: $want) — fine under VXLAN; update the registry if permanent"
  else fail "VM $vid $(ns_name "$vid") is on $vnode, registry says $want — its bridges have no peers there (migrated?)"; fi
done < <(pvesh get /cluster/resources --type vm --output-format json 2>/dev/null |
  python3 -c "import json,sys; [print(r['vmid'], r['node']) for r in json.load(sys.stdin) if r.get('type')=='qemu']")

# 1. Lab bridges on THIS node: exist, no addresses, IPv6 off, ports only from VMs registered
#    on this node AND on this exact bridge (catches a VM plugged into the wrong network)
for b in $NS_LAB_BRIDGES; do
  if ! ip link show "$b" >/dev/null 2>&1; then fail "$b does not exist on $me"; continue; fi
  v4=$(ip -4 -o addr show dev "$b" 2>/dev/null)
  v6=$(ip -6 -o addr show dev "$b" 2>/dev/null)
  [[ -z "$v4" ]] && pass "$b has no IPv4 address" || fail "$b has IPv4 address: $v4"
  if [[ -z "$v6" ]]; then pass "$b has no IPv6 address (incl. link-local)"
  elif (( sdn )); then note "$b (SDN VNet) has IPv6 link-local — acceptable only with pveproxy LISTEN_IP set (checked below)"
  else fail "$b has IPv6 address — host reachable from lab: $v6"; fi
  if (( ! sdn )); then
    d6=$(cat "/proc/sys/net/ipv6/conf/$b/disable_ipv6" 2>/dev/null || echo missing)
    [[ "$d6" == 1 ]] && pass "$b disable_ipv6=1" || fail "$b disable_ipv6=$d6 (post-up line missing from /etc/network/interfaces?)"
  fi
  mtu=$(cat "/sys/class/net/$b/mtu" 2>/dev/null || echo 0)
  (( mtu == 0 || mtu >= 1500 )) || note "$b MTU $mtu: every guest NIC on it needs MTU <= $mtu (generated/proxmox/sdn-plan.md §MTU)"
  for port in /sys/class/net/"$b"/brif/*; do
    [[ -e "$port" ]] || continue
    p=$(basename "$port")
    if [[ "$p" =~ ^(tap|fwpr|fwln|veth)([0-9]+)[ip]([0-9]+)$ ]]; then
      id=${BASH_REMATCH[2]}; idx=${BASH_REMATCH[3]}
      if (( id >= NS_RESTORE_VMID_OFFSET )); then fail "$b port $p: restore-test copy $id on a LIVE bridge"; continue; fi
      rb=$(reg_bridge "$id" "$idx")
      if [[ -z "$rb" ]]; then fail "$b port $p: VM $id net$idx is not in the registry"
      elif [[ "$rb" != "$b" ]]; then fail "$b port $p: VM $id $(ns_name "$id") net$idx belongs on $rb — WRONG NETWORK"
      else pass "$b port $p = $(ns_name "$id") net$idx"; fi
    elif (( sdn )) && [[ "$p" == vxlan_* ]]; then
      pass "$b port $p is the SDN VXLAN tunnel"
    else
      fail "$b has non-VM port $p (physical NIC, bond, VLAN or other bridge?) — lab networks must not touch a real network"
    fi
  done
done

# 2. Every VM registered on THIS node: NICs match the registry (bridge + MAC), nothing extra
for spec in $NS_NICS; do
  IFS=/ read -r id idx bridge mac <<<"$spec"
  [[ "$(ns_node "$id")" == "$me" ]] || continue
  ns_vm_exists "$id" || { note "VM $id $(ns_name "$id") not created yet"; continue; }
  line=$(qm config "$id" | awk -v k="net$idx:" '$1==k{print $2}')
  if [[ -z "$line" ]]; then fail "VM $id net$idx missing (registry expects $bridge)"; continue; fi
  actual_bridge=$(tr ',' '\n' <<<"$line" | awk -F= '$1=="bridge"{print $2}')
  actual_mac=$(tr ',' '\n' <<<"$line" | head -1 | cut -d= -f2)
  [[ "$actual_bridge" == "$bridge" ]] && pass "VM $id net$idx on $bridge" || fail "VM $id $(ns_name "$id") net$idx is on '$actual_bridge', registry says $bridge"
  [[ "${actual_mac^^}" == "${mac^^}" ]] || fail "VM $id net$idx MAC $actual_mac != registry $mac (DHCP reservations will break)"
done
for id in $NS_ALL_IDS; do
  ns_vm_exists "$id" || continue
  while read -r key _; do
    idx=${key#net}; idx=${idx%:}
    [[ -n "$(reg_bridge "$id" "$idx")" ]] || fail "VM $id $(ns_name "$id") has unregistered NIC $key"
  done < <(qm config "$id" | grep -E '^net[0-9]+:')
done

# 3. Nothing unregistered on this node sits on a lab bridge
for id in $(qm list | awk 'NR>1{print $1}'); do
  in_list "$id" $NS_ALL_IDS && continue
  (( id >= NS_RESTORE_VMID_OFFSET )) && continue
  if qm config "$id" | grep -E '^net[0-9]+:' | grep -qE "bridge=($(tr ' ' '|' <<<"$NS_LAB_BRIDGES"))(,|$)"; then
    fail "unregistered VM $id is attached to a lab bridge"
  fi
done

# 4. Autostart, HA, quorum
for id in $NS_ALL_IDS; do
  ns_vm_exists "$id" || continue
  qm config "$id" | grep -q '^onboot: 1' && note "VM $id $(ns_name "$id") has onboot=1 (lab should not self-start after host reboot)"
done
if command -v ha-manager >/dev/null && ha-manager status 2>/dev/null | grep -qE "vm:($(tr ' ' '|' <<<"$NS_ALL_IDS"))\b"; then
  fail "a Northstar VM is HA-managed — HA could move it to a node where its networks have no peers"
fi
if [[ -e /etc/pve/corosync.conf ]]; then
  nn=$(grep -c 'nodeid:' /etc/pve/corosync.conf)
  if (( nn == 2 )) && ! pvecm status 2>/dev/null | grep -qi qdevice; then
    note "two-node cluster without a QDevice: if either node is down the other loses quorum and can't start/change VMs (runbooks/03)"
  fi
  note "run this check on EVERY node: $NS_NODES"
fi

# 5. Management plane exposure (defence in depth — bridges above already have no address)
if grep -qs '^LISTEN_IP=' /etc/default/pveproxy; then pass "pveproxy LISTEN_IP set: $(grep '^LISTEN_IP=' /etc/default/pveproxy)"
else note "pveproxy listens on all addresses (set LISTEN_IP in /etc/default/pveproxy to this node's mgmt IP)"; fi
if sshd -T 2>/dev/null | grep -q '^listenaddress 0.0.0.0\|^listenaddress \[::\]'; then
  note "sshd listens on all addresses (set ListenAddress to the mgmt IP)"
else pass "sshd ListenAddress restricted"; fi
[[ "$(sysctl -n net.ipv4.ip_forward)" == 0 ]] && pass "host IPv4 forwarding off" || note "host ip_forward=1 (harmless only while lab bridges have no address)"

echo
echo "SUMMARY: $fails FAIL, $warns WARN"
(( fails == 0 ))
