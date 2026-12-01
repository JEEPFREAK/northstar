# CORP-DC01 (VMID 200)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 200 / SET-ME |
| OS (planned) | Windows Server 2022 |
| Template | server2022 |
| vCPU / RAM / disk | 2 / 4 GB / 80 GB |
| Owner / deputy | E2 (Windows and identity) / E3 |
| Set / boot order | enterprise / 2 |
| Wazuh | corp |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:00:C8:00` | vmbr30 | SRV | 10.10.30.10/24 | 10.10.30.1 |

**Allowed inbound flows**: F06 (LAN, ad), F08 (SOC, dns), F14 (SOC, investigate), G02 (DMZ, ad, gated)

**Allowed outbound flows**: F10 (SOC-SIEM01, wazuh_agent), F17 (FW-INT01:self, ntp)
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
