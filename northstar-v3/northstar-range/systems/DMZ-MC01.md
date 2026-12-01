# DMZ-MC01 (VMID 301)

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| VMID / node | 301 / SET-ME |
| OS (planned) | Ubuntu Server 20.04.1, GA kernel held + JRE 8u181 + Minecraft 1.8.8 |
| Template | ubuntu2004 |
| vCPU / RAM / disk | 4 / 4 GB / 40 GB |
| Owner / deputy | E3 (Linux and applications) / E2 |
| Set / boot order | enterprise / 3 |
| Wazuh | corp |
| Review note | was 22.04; the instructor's proven ATK-02 chain needs 20.04.1's kernel (DEC-022) |

| NIC | MAC | Bridge | Zone | Address | Gateway |
|---|---|---|---|---|---|
| net0 | `02:4E:53:01:2D:00` | vmbr20 | DMZ | 10.10.20.20/24 | 10.10.20.1 |

**Allowed inbound flows**: F02 (EXT, minecraft), F04 (LAN, web), F16 (SOC, investigate)

**Allowed outbound flows**: F09 (SOC-SIEM01, wazuh_agent), F20 (FW-EDGE01:self, ntp), F22 (FW-EDGE01:self, dns), G01 (EXT, callback, gated), G02 (SRV, ad, gated)
<!-- END GENERATED -->

## Build record (human-maintained — keep this current)

| Field | Value |
|---|---|
| Status | not started |
| Media file + SHA-256 | `ubuntu-20.04.1-live-server-amd64.iso` — sha256: ____ |
| OS build / version actually installed | Ubuntu 20.04.1 · kernel (`uname -r`): ____ **(must never change; CP03 check)** |
| Java | JRE 8u181 at `/usr/lib/jvm/jre1.8.0_181` · tarball sha256: ____ · `java -version` = 1.8.0_181 |
| Minecraft | 1.8.8 `server.jar` at `/opt/minecraft` · sha256: ____ · `online-mode=false` |
| Service | `minecraft.service`, user `minecraft` (uid ____), no sandboxing (runbooks/06) |
| Updates | unattended-upgrades disabled, kernel packages held — verified on ____ |
| Install date (eval-licence clock starts here) | |
| Licence / activation | |

## Configuration — exact steps actually used

<!-- Commands, files changed, package versions, service ports. Paste commands, not prose. -->

Follow runbooks/06 §DMZ-MC01 steps 1–7 and paste the commands actually run here. Origin: the instructor's "561 ENV SETUP"
notes (flat 192.168.0.0/24 lab), adapted for the range. The attack chain is **not** recorded here (instructor repo, ATK-02).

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
