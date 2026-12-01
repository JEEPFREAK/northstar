# 07 — Wazuh and telemetry

## Version and ports

Wazuh **4.14.x** (latest patch at download time), same version for manager, indexer, dashboard and every agent.
Wazuh 5.0 is a release candidate with breaking changes — do not adopt it mid-cohort (DEC-007).
Ports: agents → manager tcp/1514 (events) and tcp/1515 (enrolment); dashboard tcp/443 (SOC only); API tcp/55000 (local only).

## SOC-SIEM01 and PRAC-SIEM01

Offline all-in-one install from the 4.14.x offline bundle (runbooks/02). Store the generated admin credentials in the vault
immediately. Set an enrolment password. Index retention: an ISM policy that deletes alert indices after **14 weeks + 30 days**
(the full cohort incl. both role halves, DEC-019). Time from the zone's firewall.

## Agents

| Group | Members |
|---|---|
| `windows-servers` | DC01, FS01, LEGACY01 |
| `windows-workstations` | PC01–PC06 |
| `linux-servers` | WEB01, MC01, DEV01 |
| `linux-desktops` | PC07, PC08 |

The 14/14 gate = these 14, active, with events < 5 minutes old (`/var/ossec/bin/agent_control -l` on the manager).

## Make the data worth looking at

- **Windows:** Sysmon with a maintained community configuration, collected via `eventchannel`
  (`Microsoft-Windows-Sysmon/Operational`), plus `Security`, `System`, `Microsoft-Windows-PowerShell/Operational`.
  Advanced Audit Policy and command-line logging come from the GPO (runbooks/05).
- **Linux:** `auditd` with a baseline ruleset, auth logs, and the app logs from runbooks/06.
- **Firewalls:** OPNsense remote syslog → udp/514 on SOC-SIEM01 (`<remote>` block with `allowed-ips` for 10.10.99.1 and 10.10.50.1).
  Test the decoder with `wazuh-logtest` on real lines from both firewalls; budget time for a custom decoder if the
  built-in pf/pfSense decoders don't parse OPNsense filterlog cleanly.
- **Scenario signals:** for each ATK-xx, E4 writes in the private manifest the exact event(s) Blue should see, then proves
  they arrive — *independently of whether the attack succeeded*.

## ATK-02 signals (DMZ-MC01) — starting configuration

Starting points, **not yet tested against a live 4.14 manager**: E4 proves each one with `wazuh-logtest` and a real
event before CP02, and records final rule IDs in the instructor manifest.

Agent group `linux-servers` (or a `dmz-mc` subgroup) — `agent.conf`:
```xml
<agent_config>
  <localfile>
    <log_format>syslog</log_format>
    <location>/opt/minecraft/logs/latest.log</location>
  </localfile>
  <localfile>
    <log_format>audit</log_format>
    <location>/var/log/audit/audit.log</location>
  </localfile>
  <syscheck>
    <directories realtime="yes" check_all="yes">/var/spool/cron/crontabs,/etc/cron.d,/var/tmp</directories>
  </syscheck>
</agent_config>
```

On DMZ-MC01, `/etc/audit/rules.d/northstar.rules` (replace `<UID>` with `id -u minecraft`), then `augenrules --load`:
```
-a always,exit -F arch=b64 -S execve -F uid=<UID> -k ns_mc_exec
-a always,exit -F arch=b64 -S mount -S unshare -F uid!=0 -k ns_userns
```
`ns_mc_exec` also fires once each time the service starts (that's `java` itself). Blue learns that as baseline.

Manager `local_rules.xml`:
```xml
<group name="northstar,atk02,">
  <rule id="100200" level="12">
    <match>jndi:ldap|jndi:rmi|jndi:dns</match>
    <description>Northstar: JNDI lookup string in a log (possible Log4Shell attempt)</description>
    <mitre><id>T1190</id></mitre>
  </rule>
  <rule id="100201" level="10">
    <if_group>audit</if_group>
    <field name="audit.key">ns_mc_exec</field>
    <description>Northstar: process started by the Minecraft service account</description>
    <mitre><id>T1059</id></mitre>
  </rule>
  <rule id="100202" level="12">
    <if_group>audit</if_group>
    <field name="audit.key">ns_userns</field>
    <description>Northstar: unprivileged mount/unshare (OverlayFS privilege-escalation pattern)</description>
    <mitre><id>T1068</id></mitre>
  </rule>
</group>
```
Firewall side: the gated G01 rule and the final `block` rule both **log**, so the callback shows up in the firewall
syslog whether it's allowed or blocked. File-integrity alerts on the cron directories and `/var/tmp` cover persistence.

## ATK-05 signals (CORP-LEGACY01)

Inbound SMB from LAN-RED01 crossing FW-INT01 (G04, logged), the callback on G06 (logged), Security log logons and
service/process creation on the target. Consider Suricata (built into OPNsense) on FW-INT01's CORP_LAN interface with an
**offline-imported** ET Open ruleset. It has MS17-010 signatures and gives Blue a network-side alert that fires even if the exploit
crashes the box. If DEC-024 picks Server 2008 R2: check that the Wazuh 4.14 agent and your Sysmon version still install
on it in Phase 1. If not, use the newest agent/Sysmon that does (older agents can report to a newer manager).

## Blue access

Individual dashboard accounts per Blue intern with a read-only analyst role; no admin. Incident report template stored
on the Blue desktops and in the instructor repo.

## Acceptance (Phase 3)

14/14 agents; both firewalls' logs present; timestamps across sources agree within 2 s; every ATK scenario has usable
telemetry; SIEM restore tested (`restore-set.sh "400" --apply --start`, dashboard loads, historical alerts present).
