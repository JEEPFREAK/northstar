# SOC-SIEM01 (VMID 400)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 400 / SET-ME |
| OS (planned) | Ubuntu Server 24.04 (Wazuh 4.14.x all-in-one) |
| Template | ubuntu2404srv |
| vCPU / RAM / disk | 4 / 16 GB / 250 GB |
| Owner / deputy | E4 (Security operations) / E1 |
| Set / boot order | enterprise / 2 |
| Wazuh | none |
| Review note | RAM 12->16, disk 150->250: indexer heap + Sysmon volume + a full cohort of retention (DEC-008) |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:01:90:00` | vmbr50 | SOC | 10.10.50.10/24 | 10.10.50.1 |

**Allowed inbound flows**: F09 (DMZ, wazuh_agent), F10 (SRV, wazuh_agent), F11 (LAN, wazuh_agent), F12 (FW-EDGE01:self, syslog), F13 (FW-INT01:self, syslog)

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
