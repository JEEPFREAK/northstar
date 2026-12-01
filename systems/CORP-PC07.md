# CORP-PC07 (VMID 310)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 310 / SET-ME |
| OS (planned) | Ubuntu Desktop 22.04 |
| Template | ubuntu2204desk |
| vCPU / RAM / disk | 2 / 4 GB / 60 GB |
| Owner / deputy | E3 (Linux and applications) / E2 |
| Set / boot order | enterprise / 4 |
| Wazuh | corp |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:01:36:00` | vmbr40 | LAN | DHCP reservation 10.10.40.107 | 10.10.40.1 |

**Allowed inbound flows**: F15 (SOC, investigate), G06 (CORP-LEGACY01, callback, gated)

**Allowed outbound flows**: F04 (DMZ, web), F05 (DMZ-DEV01, jenkins), F06 (CORP-DC01, ad), F07 (CORP-FS01, smb), F11 (SOC-SIEM01, wazuh_agent), F19 (FW-INT01:self, ntp), G03 (EXT, web, gated), G04 (CORP-LEGACY01, smb, gated)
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
