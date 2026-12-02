# Phase 1 build week — assignments

**Goal:** by the Phase 1 gate (suggested **Mon 7 Dec**), every VM in the registry exists, is installed, matches its build sheet, is documented,
and the lab is proven isolated. Then CP01 is taken and **Phase 2 starts Tue 8 Dec**.

Phase 1 = OS builds, networks and isolation only. **No** AD promotion, domain joins, vulnerable apps on enterprise
VMs, or Wazuh agent enrolment. Those are Phase 2. The practice lane is the one exception: it can be finished this week.

| Who | Sheet | Assignment | VMs |
|---|---|---|---|
| E1 Network & virtualization | `generated/buildsheets/E1.md` | `E1.md` | host + 3 |
| E2 Windows & identity | `generated/buildsheets/E2.md` | `E2.md` | 9 Windows (+ 3–4 templates) |
| E3 Linux & applications | `generated/buildsheets/E3.md` | `E3.md` | 8 |
| E4 Security operations | `generated/buildsheets/E4.md` | `E4.md` | 11 |
| E0 Overseer | — | `E0.md` | tonight's unblockers + reviews |

How to build any VM: **runbooks/00-manual-vm-build.md**. Read it before your first VM.

**Two nodes:** enterprise VMs go on **`blue`**, practice-lane VMs on **`red`**. Your build sheet's *Node* row says which. Never migrate a lab VM.
Flow tests run from the `ns-tools` disk image E1 builds on Wed (attach it as a CD; the lab has no network path out).

## The schedule (suggested dates — change them here, not in chat)

| Day | E1 | E2 | E3 | E4 |
|---|---|---|---|---|
| **Tue 1 (tonight)** | Bridges + pools + engineer logins (**unblocks everyone**) | Download + hash Windows ISOs | Download + hash Ubuntu/Metasploitable/app files | Download + hash Kali, Wazuh 4.14 offline bundle |
| **Wed 2** | Host hardening, host check PASS · upload ISOs | Answer file; Win 11 template | **Practice lane** PRAC-WEB01, PRAC-LEGACY01 | **Practice lane** Kali ×2, PRAC-SIEM01, PRAC-BLUE ×2 |
| **Thu 3** | FW-EDGE01, FW-INT01, MGMT-JUMP01 installed | Server 2022 + Win 10 templates | Practice tests with E4 → PRAC-READY · DMZ-WEB01, DMZ-DEV01 | Practice tests with E3 → PRAC-READY · SOC-SIEM01 + Wazuh install |
| **Fri 4** | Firewall baseline: default deny, routes, DHCP, NTP, GUI on MGMT · DENY tests | Clone DC01, FS01, PC01–06 | DMZ-MC01 (20.04.1), PC07, PC08 | SOC-BLUE ×2, EXT-RED ×2, LAN-RED01 |
| **Sat–Sun** | buffer | buffer: CORP-LEGACY01 once DEC-024 is decided | buffer: EXT-NOISE01 | buffer |
| **Mon 7** | DENY tests from every runner · host check · config export | Build records complete · deputy checks | Build records complete · deputy checks | Build records complete · deputy checks |
| **Mon 7 evening** | **Phase 1 gate review (E0)** → CP01 cold + PBS backup | | | |

## Dependencies (what you wait for)

- **Everyone waits for E1's bridges** before creating VMs. Downloads don't wait, so start them tonight.
- **The practice lane waits for E1's host check PASS** (vmbr70 has no address, IPv6 off). It doesn't wait for firewalls.
- **Workstations' DHCP waits for FW-INT01's DHCP** (E1, Fri). E2/E3 can build PCs before then; they'll get leases later.
- **DENY flow tests wait for the firewalls** (E1, Fri). Each runner's owner runs `flowtest --only DENY` on Mon.
- **CORP-LEGACY01 waits for DEC-024** (E0: which OS your EternalBlue notes used).

## Daily stand-up (15 min, same time each day)

Each person: done yesterday (with doc links) · doing today · blocked by. E1 posts the host-check summary line.
E0 merges the day's PRs after stand-up. Anything that disagrees with the registry gets raised here.

## Definition of done (per VM)

- [ ] Created exactly per build sheet (VMID, name, bridge, **MAC**, firmware, disk, CPU, RAM, protection on, start at boot off)
- [ ] OS installed; hostname; network per sheet; time correct; QEMU guest agent running (if the sheet says so)
- [ ] `systems/<HOST>.md`: build record + exact steps + vault Doc row name for the admin account
- [ ] Deputy verified (line in *Validation*)
- [ ] Shows as PASS in E1's host check
- [ ] (runner VMs, after Fri) `flowtest --only DENY` evidence in `tests/evidence/`

## Rules for this week

1. No VM ever gets a NIC on `vmbr0` or any bridge not in the registry.
2. No passwords in the repo, chat or tickets. Use the vault Docs only (DEC-011).
3. Don't start practice targets (Metasploitable, DVWA, Juice Shop) until the host check passes.
4. If you're unsure, ask. If something looks wrong with isolation, anyone may run `sudo proxmox/estop.sh cut all`.
