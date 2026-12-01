# 04 — Firewalls

The authoritative build sheet is **`generated/network/opnsense-plan.md`** (interfaces, MACs, routes, every rule on every
interface, global checklist). This page holds what the generator can't.

## Install

1. `create-vms.sh --apply 100 101 110` (after the OPNsense ISO name is set in the registry).
2. At the console assignment step, match interfaces **by MAC** from the plan — VirtIO NIC order is not guaranteed to
   match your expectations. Assign OPNsense `LAN` = the MGMT NIC on both firewalls.
3. Set the MGMT addresses (10.10.60.1 / .2). Install MGMT-JUMP01 with 10.10.60.10, no gateway, and browse to the GUI
   from its desktop (through the Proxmox console).

## Gotchas that silently break this design

- **WAN "Block private networks" / "Block bogon networks"** are on by default. Every address here is RFC 1918, so
  leaving them on drops all transit traffic with no obvious error. Uncheck both on each firewall's WAN.
- **Automatic outbound NAT** would masquerade inter-zone traffic and hide real source IPs from the SIEM. Set outbound NAT to *Disabled*.
- **Anti-lockout rule** follows the OPNsense `LAN` interface. That is why `LAN` = MGMT here; if someone reassigns it, the
  GUI appears on an exercise network.
- **DHCP**: OPNsense 25.7+ uses Dnsmasq for DHCP by default; ISC DHCP is end-of-life. Use one DHCP service only.
- **Default block action**: set to *Drop*. Flow tests interpret a timeout as "blocked" and a reset as "reached".
- **Updates**: pin one release on both firewalls; no Internet means no update checks.

## Change control

Every rule change: tracker item → change log in `network/<ZONE>.md` → config export to encrypted store → rerun the
flow tests of the affected runners. Gated rules (G01–G04) are toggled only against an approved scenario manifest.
