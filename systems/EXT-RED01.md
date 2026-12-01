# EXT-RED01 (VMID 410)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 410 / SET-ME |
| OS (planned) | Kali Linux (pin release) |
| Template | kali |
| vCPU / RAM / disk | 4 / 4 GB / 60 GB |
| Owner / deputy | E4 (Security operations) / E1 |
| Set / boot order | enterprise / 5 |
| Wazuh | none |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:01:9A:00` | vmbr10 | EXT | 10.10.10.21/24 | 10.10.10.1 |

**Allowed inbound flows**: G01 (DMZ-MC01, callback, gated), G05 (DMZ-DEV01, callback, gated), G03 (LAN, web, gated)

**Allowed outbound flows**: F01 (DMZ-WEB01, web), F02 (DMZ-MC01, minecraft), F03 (DMZ-DEV01, jenkins), F21 (FW-EDGE01:self, ntp), F23 (FW-EDGE01:self, dns)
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
