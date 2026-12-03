# Northstar Industries — project tracker (v2)

**Approved:** OPNsense · Wazuh 4.14.x · domain per DEC-001 | Kick-off: 1 December 2026
Source of truth is the git repo; this file imports into Notion as a view. Tick a box only when its evidence path is filled in.
**[NEW]** = added by the 30 Nov review. Role codes: E0 overseer, E0D deputy, E1–E4 engineers (names in CONTINUITY.md).

## Gates

- [ ] **Gate 0 — Ready to build:** decisions DEC-001/002/003/006/010/011/012/015/019 recorded; CONTINUITY §1–2 has two names per row; break-glass kit sealed [NEW]
- [ ] **Practice gate:** host check 0 FAIL, practice flow tests + ipv6scan PASS, PRAC-READY backed up and reset once, RoE signed
- [ ] **Phase 1 gate:** all builds recorded; DENY tests PASS from every runner; CP01 cold + backed up
- [ ] **Phase 2 gate:** full flow tests PASS; 14/14 agents; normal workflows; CP02 cold + backed up; scenario manifests approved
- [ ] **Launch gate:** core ATK-01–04 PASS, advanced PASS or deferred in writing; restore test timed; access/role-swap/e-stop drills; CP03 backed up + restore tested; deputy has done every drill once

## Gate 0 — 1 December meeting (E0)

- [x] DEC-001 northstar.lan · DEC-003 assumed breach (foothold CORP-PC02) · DEC-006 PBS · DEC-011 secure Google Doc · DEC-015 dedicated host · DEC-019 14-week cohort · SPONSOR = Josh — **decided 2026-11-30**
- [ ] Name primary + deputy for E0, E1–E4; fill the remaining `____` in CONTINUITY.md §1–2 [NEW]
- [ ] DEC-002 follow-ups: confirm a licence for **each** Windows edition (Win10/11 Pro, Server 2016/2022); **download + hash Server 2016 media this week** (DEC-024 build) [NEW]
- [ ] DEC-024: pick the EternalBlue OS **from your EternalBlue notes** (2008 R2 SP1 / Win 7 = classic EternalBlue; 2016 = credentialed variant); confirm its licence; one registry line [NEW 1 Dec]
- [x] DEC-022 ATK-02 = Ubuntu 20.04.1 + JRE 8u181 + Minecraft 1.8.8 (from the 561 ENV SETUP notes) — **decided 2026-12-01**
- [ ] Download + hash this week: Ubuntu 20.04.1 ISO, JRE + JDK 8u181, Minecraft 1.8.8 server jar (instructor artifact store for the JDK/Red tooling) [NEW 1 Dec]
- [ ] DEC-025 offline Minecraft client: prove a scripted client can join `online-mode=false` and chat [NEW 1 Dec]
- [ ] DEC-027 build Red-side tooling outside the lab (LDAP-referrer jar, privesc build on Ubuntu 20.04, compiled class) → instructor ISO [NEW 1 Dec]
- [ ] Move the "561 ENV SETUP" notes + EternalBlue notes into `instructor/reference/`; fill ATK-02/ATK-05 manifests [NEW 1 Dec]
- [ ] Still open: DEC-010 repo/org ownership · DEC-012 offline method · DEC-013 DVWA vs custom ATK-01 target
- [ ] Stand up the two vault Google Docs from `policy/vault-doc-TEMPLATE.md` in an institution Shared Drive (DEC-011 guardrails) [NEW]
- [ ] Fill `host.node` / `host.mgmt_ip` / `host.backup_storage` and the ISO filenames in the registry; rerun `ns.py check` [NEW]
- [x] Repo `JEEPFREAK/northstar` (private) with `instructor/` inside (DEC-010, 2 Dec). Later: move to an organisation so Josh can co-own

## Phase 1

### E1 — Network and virtualization
- [ ] H1 storage; bridges from `generated/proxmox/interfaces.northstar`; pveproxy/sshd bound to mgmt IP; **host-isolation-check 0 FAIL** [NEW method]
- [ ] H2 `setup-access.sh --apply`; engineers' individual accounts + TOTP [NEW]
- [ ] H3 artifact ISO pipeline + MANIFEST.csv (with all engineers) [NEW]
- [ ] Install FW-EDGE01, FW-INT01, **MGMT-JUMP01** per `generated/network/opnsense-plan.md`; GUI on MGMT only [NEW]
- [ ] WAN block-private/bogon OFF; outbound NAT disabled; IPv6 none; drop as default; static routes; no default route
- [ ] Dnsmasq DHCP on CORP_LAN with `generated/network/dhcp-reservations.csv`; NTP on INT as time authority
- [ ] Default deny + logging; DENY flow tests from every runner as VMs appear; configs exported to encrypted store

### E2 — Windows and identity
- [ ] Download + hash all Windows media (Server 2016 urgently) [NEW]
- [ ] Templates 8001–8004 with answer file, BitLocker auto-encryption off, VirtIO, no agent; sysprep (runbooks/05) [NEW details]
- [ ] `clone-vms.sh --apply 200 201 202 210-215` (registry MACs); static/DHCP per registry; record install dates
- [ ] Verify boot, login, clocks, network; build records filled. No promotion, no joins yet

### E3 — Linux and applications
- [ ] Practice lane: PRAC-WEB01 (DVWA + Juice Shop, containers preferred), PRAC-LEGACY01 (IDE + e1000, static IP, syslog to PRAC-SIEM01) [NEW details]
- [ ] With E4: practice flow tests + ipv6scan; PRAC-READY checkpoint + backup; one timed reset
- [ ] Ubuntu VMs 300–320; machine-id/SSH keys regenerated on clones [NEW]; chrony; guest agent
- [ ] DMZ-MC01 on **20.04.1 template 8008**: kernel held, unattended-upgrades off, JRE 8u181, Minecraft 1.8.8 service, `online-mode=false` (runbook 06) [NEW 1 Dec]
- [ ] Stage app packages + versions on `ns-apps` ISO; record package manifest

### E4 — Security operations
- [ ] Practice: PRAC-RED01/02, **PRAC-SIEM01, PRAC-BLUE01/02** (Wazuh 4.14.x) [NEW]
- [ ] LAN-RED01 assumed-breach Kali (VM 412, LAN, DHCP .150), powered off by default [NEW 1 Dec]
- [ ] ATK-02 detection: agent.conf, auditd rules, local rules 100200–100202 proven with `wazuh-logtest` (runbook 07) [NEW 1 Dec]
- [ ] SOC-SIEM01 (16 GB / 250 GB), Blue desktops, enterprise Kali; stage Wazuh offline bundle, Sysmon + config [NEW]
- [ ] Draft intern accounts per runbooks/11 (not yet created); practice worksheet with real ports
- [ ] Build records + tool manifest

### E0 — Overseer
- [ ] Approve RoE (policy/rules-of-engagement.md) [NEW]; collect signatures before any intern account exists
- [ ] Review host check + practice tests; sign Practice gate
- [ ] Review build records, evidence, CP01; sign Phase 1 gate
- [ ] Schedule Phase 2 as a **3–5 day work block** (DEC-014) [NEW]; require scenario manifests (template in policy/) before it starts

## Phase 2 (strict order — runbooks/01; day-by-day plan: `assignments/phase2/`, checks: runbooks/13)

- [ ] E1 baseline flows from the plan; gated G01–G04 created **disabled**
- [ ] E2 DC promotion (DEC-001 name), DNS, w32tm from FW-INT01; DHCP DNS option → 10.10.30.10
- [ ] E2 joins; `New-NorthstarDirectory.ps1` (-WhatIf first); `New-NorthstarShares.ps1`; Advanced Audit Policy; credentials → vault, file deleted
- [ ] E3 enterprise web, Minecraft, Jenkins (pinned); synthetic users; Noisemaker timer; restart behaviour checked
- [ ] E4 Wazuh complete; 14 agents in 4 groups; firewall syslog decoded (wazuh-logtest); Blue read-only accounts; retention policy
- [ ] All: full flow tests (ALLOW + DENY) → evidence; normal user workflows (runbooks/05)
- [ ] E0 CP02 `--cold --backup`; then approve manifests; owners apply weaknesses from the instructor repo only

## Mid-cohort (week 7) [NEW 1 Dec]

- [ ] Reports exported → roll back the `reset` set to CP03 → vary flags + phished identity → flow tests + 14/14 agents → practice lane to PRAC-READY → swap groups (runbooks/10 §1b)

## Phase 3 — independent acceptance (verifier ≠ builder)

- [ ] E1 all flow tests again after rebooting both firewalls; IPv6 scan on every Linux runner
- [ ] E1/E2 `restore-set.sh ad --apply --start` + checklist (runbooks/08); minutes recorded [NEW tool]
- [ ] E2 AD logon/DNS/groups/shares/GPO/audit events; ATK-04/05/06 with E4
- [ ] E3 practice tasks, ATK-01/02/03 (non-destructive); restart + reset tests
- [ ] E4 every ATK has usable telemetry; 14/14 agents; both firewalls; timestamps within 2 s; SIEM restore test
- [ ] E4 intern access, role swap, incident-report workflow
- [ ] E0D (not E0) runs e-stop drill and the "overseer is gone" tabletop [NEW]
- [ ] Each deputy has built/tested/restored one of their partner's systems [NEW]
- [ ] CP03 `--cold --backup`, restore tested; 10-minute walkthrough recordings per role [NEW]
- [ ] E0 launch sign-off; publish intern rules, rotation schedule, escalation contacts

## Scenario acceptance

| ID | Target | Owner | Tier | Needs | Evidence | Status |
|---|---|---|---|---|---|---|
| ATK-01 | DMZ-WEB01 | E3 | core | F01 (DEC-013) | Flag + HTTP evidence | Pending |
| ATK-02 | DMZ-MC01 | E3 | core | F02 + **G01**, DEC-022 | Lab validation + host/app evidence | Pending |
| ATK-03 | DMZ-DEV01 | E3 | core | F03 | Access-control test + app evidence | Pending |
| ATK-04 | CORP-FS01 | E2 | core | **DEC-003** | File access test + account/file audit | Pending |
| ATK-05 | CORP-LEGACY01 | E2 | advanced | DEC-003 + G04 | Legacy test + compensating control | Pending |
| ATK-06 | CORP-DC01 | E2 | advanced | DEC-003 | Identity permission test + audit | Pending |

## Recovery and roster

- [ ] CP01 / CP02 / CP03 / PRAC-READY: snapshot **and** PBS backup **and** restore tested
- [ ] PBS verify job + off-host copy + encryption key in vault and kit [NEW]
- [ ] Four individual intern accounts (expiry set), role swap, e-stop tested
- [ ] Instructor repo access limited to E0, E0D, SPONSOR; vault access verified for both E0 and E0D
- [ ] Expiry calendar created (runbooks/12) [NEW]

## Practice lane

- [ ] Week 1: service discovery, guided DVWA, evidence capture (Red) · inventory, baseline, dashboards on PRAC-SIEM01 (Blue) [NEW Blue]
- [ ] Week 2: Juice Shop beginner tasks, Metasploitable2 assessment + remediation notes (Red) · triage of Red's week-1 activity (Blue) [NEW Blue]
