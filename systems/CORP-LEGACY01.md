# CORP-LEGACY01 (VMID 202)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 202 / SET-ME |
| OS (planned) | Windows Server 2016 (pending DEC-024 — 2008 R2 SP1 is the classic EternalBlue target) |
| Template | server2016 |
| vCPU / RAM / disk | 2 / 4 GB / 80 GB |
| Owner / deputy | E2 (Windows and identity) / E3 |
| Set / boot order | enterprise / 3 |
| Wazuh | corp |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:00:CA:00` | vmbr30 | SRV | 10.10.30.30/24 | 10.10.30.1 |

**Allowed inbound flows**: F14 (SOC, investigate), G02 (DMZ, ad, gated), G04 (LAN, smb, gated)

**Allowed outbound flows**: F10 (SOC-SIEM01, wazuh_agent), F17 (FW-INT01:self, ntp), G06 (LAN, callback, gated)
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
