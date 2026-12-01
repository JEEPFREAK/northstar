# Vault Doc template (paste into the two Google Docs: "Northstar — Infrastructure secrets" and "Northstar — Lab accounts")

> **RULES (keep at the top of the Doc):** Institution Shared Drive · named people only · no link sharing · editors can't
> re-share · viewers can't download/print/copy · owner account has 2FA, and its recovery codes are in the break-glass kit ·
> rotate anything a departing person knew · never paste these values anywhere else.

| Row name (what the repo refers to) | System | Account | Secret | Purpose | Recovery owner | Last changed | Changed by |
|---|---|---|---|---|---|---|---|
| PVE root | Proxmox host | root@pam | | Break-glass only | E0 / Josh | | |
| PBS admin | Proxmox Backup Server | | | Backups | E0 / E1 | | |
| PBS encryption key | PBS | — | | Without it, every backup is unreadable | E0 / Josh | | |
| FW-EDGE01 admin | OPNsense | root | | | E1 / E4 | | |
| FW-INT01 admin | OPNsense | root | | | E1 / E4 | | |
| AD Domain Admin | northstar.lan | | | | E2 / E3 | | |
| AD DSRM | CORP-DC01 | — | | Directory restore mode | E2 / E3 | | |
| Wazuh admin (enterprise) | SOC-SIEM01 | admin | | | E4 / E1 | | |
| Wazuh admin (practice) | PRAC-SIEM01 | admin | | | E4 / E1 | | |
| Wazuh enrolment password | both SIEMs | — | | Agent enrolment | E4 | | |
