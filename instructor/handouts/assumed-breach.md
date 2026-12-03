# Northstar Industries — internal engagement briefing (Red team)

*Hand this out as a copy at the start of the assumed-breach weeks. Fill in the blanks from the Lab accounts Doc
and give the credentials in person, never in a chat.*

## The story

This morning a Northstar Industries employee in **Finance** clicked a link in a convincing email. The attacker who sent it
(you) now has:

- **Their workstation:** console access to **CORP-PC02**, logged in as that employee (`NORTHSTAR\________`).
  A normal user: no local admin.
- **A foothold box on the office network:** **LAN-RED01** (Kali, 10.10.40.150), as if a device were plugged into a spare
  network port.

## Rules for this phase (in addition to the rules of engagement you signed)

- In scope: the corporate networks `10.10.30.0/24` (servers) and `10.10.40.0/24` (workstations), only the systems your
  instructor names for the session.
- Out of scope, always: the SOC (`10.10.50.0/24`), the firewalls, MGMT, the practice lane, the Proxmox servers, and
  anything outside the lab.
- PC03, PC05 and PC08 are **untouchable baselines**. Leave them alone.
- Don't change the phished user's password or lock their account out. The company would notice, and so would we.

## Objectives (your instructor will say which ones this session)

1. Find business data this employee shouldn't be able to read. Prove it with the flag and a copy on LAN-RED01.
2. Find a way from an ordinary domain account to a privileged one. Prove it with the flag.
3. Find a legacy system and show the risk it creates. Prove it with the flag.

## What to hand in

For each objective: what you did and when (UTC times), the evidence (console screenshots taken on your own machine),
the flag, and **what Northstar should fix**. The Blue team writes up the same events from their side; we'll compare.
