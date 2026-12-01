# DMZ-DEV01 (VMID 302)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 302 / SET-ME |
| OS (planned) | Ubuntu Server 22.04 |
| Template | ubuntu2204srv |
| vCPU / RAM / disk | 2 / 4 GB / 40 GB |
| Owner / deputy | E3 (Linux and applications) / E2 |
| Set / boot order | enterprise / 3 |
| Wazuh | corp |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:01:2E:00` | vmbr20 | DMZ | 10.10.20.30/24 | 10.10.20.1 |

**Allowed inbound flows**: F03 (EXT, jenkins), F04 (LAN, web), F05 (LAN, jenkins), F16 (SOC, investigate)

**Allowed outbound flows**: F09 (SOC-SIEM01, wazuh_agent), F20 (FW-EDGE01:self, ntp), F22 (FW-EDGE01:self, dns), G05 (EXT, callback, gated), G02 (SRV, ad, gated)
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
