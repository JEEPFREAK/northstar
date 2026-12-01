# SOC-BLUE02 (VMID 402)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 402 / SET-ME |
| OS (planned) | Ubuntu Desktop 24.04 |
| Template | ubuntu2404desk |
| vCPU / RAM / disk | 2 / 4 GB / 60 GB |
| Owner / deputy | E4 (Security operations) / E1 |
| Set / boot order | enterprise / 5 |
| Wazuh | none |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:01:92:00` | vmbr50 | SOC | 10.10.50.22/24 | 10.10.50.1 |

**Allowed inbound flows**: none (same-segment only)

**Allowed outbound flows**: F08 (CORP-DC01, dns), F14 (SRV, investigate), F15 (LAN, investigate), F16 (DMZ, investigate), F18 (FW-INT01:self, ntp)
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
