# MGMT-JUMP01 (VMID 110)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 110 / SET-ME |
| OS (planned) | Ubuntu Desktop 24.04 |
| Template | ubuntu2404desk |
| vCPU / RAM / disk | 2 / 4 GB / 40 GB |
| Owner / deputy | E1 (Network and virtualization) / E4 |
| Set / boot order | enterprise / 2 |
| Wazuh | none |
| Review note | new: browser for firewall GUIs, reached only through the Proxmox console (DEC-004) |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:00:6E:00` | vmbr60 | MGMT | 10.10.60.10/24 | none |

**Allowed inbound flows**: none (same-segment only)

**Allowed outbound flows**: F24 (FW-EDGE01:self, fw_admin), F25 (FW-INT01:self, fw_admin)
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
