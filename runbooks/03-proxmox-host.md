# 03 — Proxmox host

The host is the root of everything. If this page is empty, nobody else can rebuild the lab.

## Host record (fill in)

| Field | Value |
|---|---|
| Hardware / serial / location | |
| Proxmox VE version (`pveversion`) | |
| Management IP / bridge | (also set `host.mgmt_ip` in the registry) |
| Storage layout (`pvesm status`, `lsblk`) | |
| Backup target (PBS) | |
| Cluster? (DEC-015) | |
| Who has physical access | |

Back up host config after every change (no secrets in git — the encrypted store):
`tar czf host-config-$(date +%F).tgz /etc/pve /etc/network/interfaces /etc/default/pveproxy /etc/ssh/sshd_config`

## Two nodes (cluster CLL-RVB)

| Node | Mgmt IP | Runs | VM storage |
|---|---|---|---|
| blue | 172.16.0.210 | enterprise set (firewalls, all corporate zones, SOC, Red Kali) | local-lvm (LVM-thin) |
| red | 172.16.0.220 | practice lane (vmbr70) | local-lvm (LVM-thin) |

- **Do everything on this page on both nodes**: LISTEN_IP, sshd, and the isolation check.
- **Clone this repo onto both nodes** (`/root/northstar`) so any script can be run from either console in an emergency. `git pull` after merges.
- **Lab networks are SDN VXLAN VNets** spanning both nodes (DEC-028): build them from `generated/proxmox/sdn-plan.md`,
  not from `interfaces.northstar` (that file is only for the old per-node-bridge design). Mind the MTU section.
- **Templates are per node.** Local LVM isn't shared, so a template on `blue` can't be full-cloned onto `red`. Build templates
  where their clones will run, or install from ISO.
- **Migrating a lab VM is allowed** under VXLAN (offline migration with local disks). Update its `node:` in the registry if it stays.
- **Quorum (DEC-029):** with two votes, losing one node freezes the other (no VM start/stop/config). If one node is truly dead and
  you must act on the survivor: `pvecm expected 1` on the survivor (temporary, until the other node returns). The real fix is a QDevice.

## Lab bridges

On **each node**, append `generated/proxmox/interfaces.northstar` to `/etc/network/interfaces`, then `ifreload -a`.
Each bridge has **no ports, no address, IPv6 disabled** (`post-up sysctl … disable_ipv6=1`).

Why IPv6 matters: a Linux bridge with IPv6 enabled gets a link-local `fe80::` address automatically. By default
the Proxmox web UI listens on all addresses, IPv4 and IPv6. So without this line, every lab VM — Metasploitable
and Kali included — can reach the hypervisor's login page over link-local, even though "the bridge has no IP".

## Defence in depth for the management plane

```bash
echo 'LISTEN_IP="<this node's mgmt-ip>"' > /etc/default/pveproxy && systemctl restart pveproxy spiceproxy
# /etc/ssh/sshd_config:  ListenAddress <mgmt-ip>   then: systemctl restart ssh
```
Keep the hypervisor's own IP forwarding off. Enable the Proxmox datacenter firewall for the management interface
if your institution's network policy requires it (allow 8006/22 from the admin network only).

## Verify

On **each node**: `sudo proxmox/host-isolation-check.sh | tee tests/evidence/host-check-$(hostname)-$(date +%Y%m%d).txt`. Both must end with `0 FAIL`.
It also catches a mis-cabled VM (e.g. a practice Kali attached to the DMZ), unregistered NICs, HA, and `onboot=1`.
Run it: before any vulnerable VM starts, after any host change or upgrade, at every gate, and monthly.
