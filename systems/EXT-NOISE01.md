# EXT-NOISE01 (VMID 320)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 320 / SET-ME |
| OS (planned) | Ubuntu Server 24.04 |
| Template | ubuntu2404srv |
| vCPU / RAM / disk | 2 / 2 GB / 30 GB |
| Owner / deputy | E3 (Linux and applications) / E2 |
| Set / boot order | enterprise / 5 |
| Wazuh | none |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:01:40:00` | vmbr10 | EXT | 10.10.10.30/24 | 10.10.10.1 |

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
