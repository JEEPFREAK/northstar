# 11 — Intern access

Interns use the **Proxmox web console** of their assigned VMs. There is no network path into the lab (DEC-016).
Roles come from `proxmox/setup-access.sh` (the `access:` field in the registry): Red → EXT-RED01/02, LAN-RED01, PRAC-RED01/02; Blue → SOC-BLUE01/02, PRAC-BLUE01/02;
console + power only, no snapshot, no config, nothing on the host.

## Cohort shape (DEC-019) — 14 weeks, everyone does both roles

6 weeks on one team + a report week, flip at **week 7**, 6 weeks on the other team + a report week.
Split the four interns so there are always **2 Red + 2 Blue**: two start Red, two start Blue, then they swap at week 7.

| Weeks | Interns A, B | Interns C, D |
|---|---|---|
| 1–6 | Red (EXT-RED + PRAC-RED) | Blue (SOC-BLUE + PRAC-BLUE) |
| 7 | **report + role swap** | **report + role swap** |
| 8–13 | Blue | Red |
| 14 | report | report |

Within each 6-week half: **weeks 1–2 / 8–9 practice lane**, **weeks 3–6 / 10–13 enterprise** (ATK-01–03 from EXT
first, then the assumed-breach scenarios ATK-04–06). Mid-cohort range reset: runbooks/10 §1b.

The swap is just a group change (below). Set each account's `--expire` to the **last day of week 14**, not the swap date —
the same account carries through both halves. Retention in Wazuh must cover the whole 14 weeks + 30 days (runbooks/07).

## Create (per intern, individual accounts only)

```bash
pveum user add jdoe@pve --comment "Red intern, cohort 2027-01" --expire <unix time of last day>
pveum passwd jdoe@pve
pveum user modify jdoe@pve --groups ns-red
```
First login: intern enrols TOTP. Check in the GUI that it is enrolled before the first session.
In-guest accounts (Kali, Blue desktop, Wazuh dashboard) are also individual; record vault references in the intern roster
kept in the **instructor** repo.

## Evidence and reports

Interns write notes and reports **outside** the lab (their own machine), using screenshots of the console in their own
browser. Nothing is copied out of the lab VMs. Flags and answers live only in the instructor repo.

## Role swap

`pveum user modify jdoe@pve --groups ns-blue` (replaces the group list). Give them their Blue in-guest/Wazuh accounts. Test
one login. Record in the roster.

## Test before launch (Phase 3)

- [ ] Each intern sees only their VMs, can open the console, cannot open any other VM, cannot see storage or the node shell.
- [ ] Role swap works both ways.
- [ ] The escalation contact and the rules of engagement are posted in the intern worksheet.

## Offboard

`pveum user modify jdoe@pve --enable 0` on the last day (the `--expire` date is the safety net). Disable in-guest and Wazuh accounts.
