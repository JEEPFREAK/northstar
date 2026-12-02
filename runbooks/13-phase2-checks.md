# 13 — Phase 2 checks (before CP02)

CP02 is the **clean, working company with no training weaknesses**. Every scenario reset in the internship goes back to
something built on it, so nothing gets weakened until every box below is ticked with evidence.
Verifier ≠ builder for every line. Evidence goes in `tests/evidence/phase2/` or the named systems doc.

## Network

- [ ] VXLAN MTU decided and applied (`generated/proxmox/sdn-plan.md`). From one Linux VM per zone: `ping -M do -s 1422 <gw>` OK (zone MTU 1450) or `-s 1472` (1500).
- [ ] All baseline flows implemented on both firewalls per `generated/network/opnsense-plan.md`; gated G01–G06 present, **disabled, logging on**.
- [ ] **Full** flow test from every runner: `./flowtest.sh run` / `.\flowtest.ps1 -Mode Run` → 0 FAIL → `tests/evidence/phase2/`.
- [ ] Both firewalls' logs arrive in SOC-SIEM01 (search for a blocked flow you just caused).

## Identity and Windows

- [ ] `dcdiag /q` on CORP-DC01 returns nothing; `w32tm /query /status` on DC01 shows source 10.10.30.1; members show DC01.
- [ ] DHCP hands out DNS 10.10.30.10 and domain `northstar.lan`: `ipconfig /all` on CORP-PC01.
- [ ] Every Windows host is joined (`nltest /sc_verify:northstar.lan` OK).
- [ ] 16 users, 6 department groups + GG_AllStaff, 2 service accounts exist; credential CSV imported to the Lab accounts Doc **and deleted**.
- [ ] `auditpol /get /category:*` on a member matches runbooks/05; Sysmon running on all 9 (`Get-Service Sysmon64`).

## Ordinary-user workflows (use a fictional user from `identity/users.csv`)

| # | Check | Where | Expected |
|---|---|---|---|
| W1 | Domain logon as a Finance user | CORP-PC02 | Desktop loads; `whoami` = `northstar\<user>` |
| W2 | Open `\\CORP-FS01\Finance` | same | Opens; README-SYNTHETIC.txt readable |
| W3 | Open `\\CORP-FS01\HumanResources` | same | **Access denied** (and a 4656/4663 failure event in Wazuh) |
| W4 | Open `\\CORP-FS01\Public`, create + delete a file | same | Works |
| W5 | Browse `http://10.10.20.10/` | CORP-PC01 | Northstar site (`apps/website`) |
| W6 | Open Jenkins `http://10.10.20.30:8080/` | CORP-PC07 | Login page loads |
| W7 | Join Minecraft `10.10.20.20:25565` with the offline client, chat "hello" | EXT-RED01 | Joins; "hello" in `latest.log`; **no** callback because G01 is off |
| W8 | Linux desktop resolves `corp-dc01.northstar.lan` | CORP-PC07 | Resolves to 10.10.30.10 |
| W9 | Noisemaker traffic visible | SOC-BLUE01 dashboard | Requests with UA `NorthstarNoise/1.0` in DMZ-WEB01's access log |

## Telemetry

- [ ] **14/14** agents active: `sudo /var/ossec/bin/agent_control -l` on SOC-SIEM01 (list → `tests/evidence/phase2/agents.txt`).
- [ ] Each group's config arrived (Sysmon events from a Windows host; audit events from a Linux host; Apache log from WEB01; `latest.log` from MC01).
- [ ] Custom rules 100200–100202 and 100210 fire on a harmless test line in `wazuh-logtest` (paste the output into evidence).
- [ ] Timestamps: the same action seen in Windows, Linux and firewall logs agrees within 2 s.
- [ ] Blue analyst accounts are read-only.

## Resilience

- [ ] Reboot every enterprise VM once (or the whole set in boot order). Everything above still passes without manual fixes.
- [ ] Every systems doc has its Phase 2 steps pasted under *Configuration — exact steps actually used*.

## Then CP02

`checkpoint.sh CP02 enterprise --cold --backup --apply` on the node that runs each VM. If PBS still isn't attached (DEC-006),
use runbooks/08 §Interim and record the exception in the gate. Training weaknesses come only after CP02 exists.
