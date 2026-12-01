# FW-INT01 (VMID 101)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 101 / SET-ME |
| OS (planned) | OPNsense (same release as EDGE) |
| Template | opnsense |
| vCPU / RAM / disk | 2 / 2 GB / 20 GB |
| Owner / deputy | E1 (Network and virtualization) / E4 |
| Set / boot order | enterprise / 1 |
| Wazuh | none |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:00:65:00` | vmbr99 | TRANSIT | 10.10.99.2/29 | — |
| net1 | `02:4E:53:00:65:01` | vmbr30 | SRV | 10.10.30.1/24 | — |
| net2 | `02:4E:53:00:65:02` | vmbr40 | LAN | 10.10.40.1/24 | — |
| net3 | `02:4E:53:00:65:03` | vmbr50 | SOC | 10.10.50.1/24 | — |
| net4 | `02:4E:53:00:65:04` | vmbr60 | MGMT | 10.10.60.2/24 | — |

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
