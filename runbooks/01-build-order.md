# 01 — Build order and gates

The original plan listed tasks per engineer but not the **dependencies between them**. This is the critical path.
A step may start only when everything it depends on is ✅ in the tracker with evidence.

```
DEC-001/002/006/010/011/012/015 decided ─┐
                                         ▼
 H1 host prep + bridges + host check PASS ──► H2 access/pools ──► H3 artifact ISO #1
          │                                                          │
          ├──────────────► P1 practice lane (E3+E4) ──► P2 practice tests PASS ──► PRAC-READY ──► interns Week 1
          │                                                          │
          └──► N1 firewalls (E1) ──► N2 default-deny + DENY tests ───┤
                                                                     ▼
                         W1 Windows templates/VMs (E2)   L1 Linux VMs (E3)   S1 SOC/Kali VMs (E4)
                                                                     │
                                                    CP01 (cold, backed up)  ── Phase 1 gate
                                                                     │
 Phase 2 work block: N3 flow matrix → A1 DC/DNS/time → A2 joins → A3 users/GPO/shares → L2 apps → S2 Wazuh + 14 agents
                    → full flow tests (ALLOW + DENY) → normal-workflow checks → CP02 (cold, backed up) ── Phase 2 gate
                    → instructor-approved weaknesses (from private manifest) → scenario tests
                                                                     │
 Phase 3: independent verification → reboot retest → restore-set ad (timed) → access + role swap + e-stop drill
          → CP03 (cold, backed up, restore tested) ── launch gate
```

## Phase 1

| Step | Owner | Do | Done when (evidence) |
|---|---|---|---|
| H1 | E1 | Storage that snapshots EFI/TPM disks (LVM-thin/ZFS). Append `generated/proxmox/interfaces.northstar`, `ifreload -a`. Set `LISTEN_IP` and sshd `ListenAddress` to the management IP (runbooks/03). | `host-isolation-check.sh` 0 FAIL → `tests/evidence/` |
| H2 | E0 + E1 | `proxmox/setup-access.sh --apply`; individual accounts for engineers; TOTP. | Each engineer logs in; cannot see non-lab VMs; cannot pick vmbr0 for a NIC |
| H3 | E1 + all | Artifact ISO #1: OS media, virtio-win, guest agents, this repo's `tests/` + `generated/tests/` (runbooks/02). | `artifacts/MANIFEST.csv` with SHA-256 for every file |
| P1 | E3, E4 | `create-vms.sh --apply 330 331 420 421 430 431 432`; install; DVWA + Juice Shop; Metasploitable2 import; PRAC-SIEM01 Wazuh. **Practice depends only on H1–H3 — it does not wait for firewalls.** | VMs up, static IPs, no gateway |
| P2 | E4 (verifier E3) | On PRAC-RED01: `flowtest.sh run` and `flowtest.sh ipv6scan`. | All PASS; host check re-run PASS |
| P3 | E3 | `checkpoint.sh PRAC-READY practice --vmstate --backup --apply`; test one reset. | Reset time recorded |
| N1 | E1 | Firewalls 100/101 + MGMT-JUMP01 110 per `generated/network/opnsense-plan.md` (interfaces, routes, global checklist). | Config exported to encrypted store |
| N2 | E1 (verifier E4) | Default deny + logging only. As VMs appear, every runner runs `flowtest --only DENY`. | DENY rows PASS from every zone |
| W1 | E2 | Templates 8001–8004 (runbooks/05) → `clone-vms.sh --apply …` → static IPs / DHCP reservations. **No promotion, no joins.** | Boot, login, time, network; build record filled |
| L1 | E3 | Ubuntu VMs 300–320 (runbooks/06); stage app packages on the next artifact ISO. | Build records filled; package manifest |
| S1 | E4 | SIEM VM, Blue desktops, enterprise Kali; Wazuh staged (runbooks/07). | Build records filled |
| CP01 | E0 | `checkpoint.sh CP01 enterprise --cold --backup --apply` | Phase 1 gate signed in tracker |

## Phase 2 — a work block, not a single meeting (DEC-014)

Order is strict; each line needs the previous one.

1. **N3** E1 implements every *baseline* flow from `generated/network/opnsense-plan.md`; gated flows created **disabled**.
2. **A1** E2 promotes DC01 (`DEC-001` name!), DNS, time from FW-INT01. DHCP DNS option switches to 10.10.30.10.
3. **A2** E2 joins FS01, LEGACY01, PC01–PC06.
4. **A3** E2 runs `identity/New-NorthstarDirectory.ps1` then `New-NorthstarShares.ps1` (both with `-WhatIf` first); configures Advanced Audit Policy.
5. **L2** E3 deploys enterprise web, Minecraft, Jenkins with synthetic users; Noisemaker benign traffic.
6. **S2** E4 completes Wazuh; enrols 14 agents; firewall syslog; Blue RBAC.
7. All runners: full `flowtest.sh run` (ALLOW + DENY). Ordinary-user workflows: logon, shares, web, Jenkins, Minecraft.
8. **CP02** cold + backup **before any training weakness**.
9. Instructor applies weaknesses from the private manifest; owners test ATK-01…06 with E4 verifying telemetry.

## Phase 3 — independent acceptance

Verifier ≠ builder for every test. Reboot both firewalls and rerun all flow tests. `restore-set.sh ad --apply --start`
and record time. Intern access, role swap and e-stop drill (CONTINUITY §6). CP03 cold + backup + restore test → launch.
