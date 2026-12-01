# 12 — Dates that silently kill the lab

Copy every row into a shared calendar owned by the institution, with E0 and E0D invited, reminder 14 days before.

| Date | What | Action | Owner |
|---|---|---|---|
| **this week** | Media availability | Download + hash Server 2016, Win 10, Win 11, Server 2022 ISOs **and the ATK media: Ubuntu 20.04.1 ISO, JRE + JDK 8u181, Minecraft 1.8.8 server jar, Server 2008 R2 SP1 if DEC-024 picks it**. Old media disappears | E2, E3 |
| 2027-01-12 | Windows Server 2016 extended support ends | No more patches; also a likely end of the evaluation download. Lab use is fine, Internet exposure never | E2 |
| install + 180 d − 14 d | Each Server evaluation install (if DEC-002 = eval) | Expired evaluations shut down every hour; plan a rebuild window | E2 |
| install + 90 d − 14 d | Each Win 11 Enterprise evaluation install (if used) | Same | E2 |
| start + 14 weeks | Cohort end (DEC-019) | Account `--expire` = last day of week 14; Wazuh retention = 14 w + 30 d | E0 |
| start + week 7 | Mid-cohort role flip | Swap every intern's group Red↔Blue (runbooks/11); issue the other team's in-guest/Wazuh accounts | E4 |
| ____ | Student engineers' graduation / semester end | Handover (runbooks/10 §4) one month before | E0 |
| every 6 months | Break-glass kit rotation | CONTINUITY §3 | E0D |
| monthly | Restore drill, host check, off-host backup copy | runbooks/08, 03 | E1 |
| between cohorts | Proxmox/PBS/OPNsense/Wazuh updates (never mid-cohort) | runbooks/10 §3 | E1, E4 |
| TLS certificates | OPNsense and Wazuh self-signed certs (check their expiry dates in the GUI) | Note dates here | E1, E4 |
