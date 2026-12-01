# FW-EDGE01 (VMID 100)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 100 / SET-ME |
| OS (planned) | OPNsense (pin one 26.x release) |
| Template | opnsense |
| vCPU / RAM / disk | 2 / 2 GB / 20 GB |
| Owner / deputy | E1 (Network and virtualization) / E4 |
| Set / boot order | enterprise / 1 |
| Wazuh | none |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:00:64:00` | vmbr10 | EXT | 10.10.10.1/24 | — |
| net1 | `02:4E:53:00:64:01` | vmbr20 | DMZ | 10.10.20.1/24 | — |
| net2 | `02:4E:53:00:64:02` | vmbr99 | TRANSIT | 10.10.99.1/29 | — |
| net3 | `02:4E:53:00:64:03` | vmbr60 | MGMT | 10.10.60.1/24 | — |

Firewall: see `generated/network/opnsense-plan.md`.
<!-- END GENERATED -->

## Build record (human-maintained — keep this current)

| Field | Value |
|---|---|
| Status | not started / building / CP01 / CP02 / CP03 / retired |
| Media file + SHA-256 | |
| OS build / version actually installed | |
| Install date (eval-licence clock starts here) | |
| Licence / activation | |

## Configuration — exact steps actually used

<!-- Commands, files changed, package versions, service ports. Paste commands, not prose. -->

## Access (vault references only — never secrets)

| Account | Purpose | Vault item | Recovery owner |
|---|---|---|---|

## Validation

| Test ID | Expected | Actual | When | Verifier | Evidence path |
|---|---|---|---|---|---|

## Recovery

| Checkpoint | Snapshot name | Backup (PBS volid) | Restore tested on | Time to restore |
|---|---|---|---|---|

## Change log

| Date | Author | Change | Approved by | Rollback |
|---|---|---|---|---|
