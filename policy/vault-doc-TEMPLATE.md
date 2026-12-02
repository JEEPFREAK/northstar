# Vault Doc templates

Two Google Docs in an **institution Shared Drive** (DEC-011). This file holds structure only, never values.

## Doc 1: "Northstar — Infrastructure secrets" (E0, E0D, Josh only)

> **RULES (keep at the top of the Doc):** Institution Shared Drive · named people only · no link sharing · editors can't
> re-share · viewers can't download/print/copy · owner account has 2FA, and its recovery codes are in the break-glass kit ·
> rotate anything a departing person knew · never paste these values anywhere else.

| Row name (what the repo refers to) | System | Account | Secret | Purpose | Recovery owner | Last changed | Changed by |
|---|---|---|---|---|---|---|---|
| PVE root — blue | Proxmox node blue (172.16.0.210) | root@pam | | Break-glass only | E0 / Josh | | |
| PVE root — red | Proxmox node red (172.16.0.220) | root@pam | | Break-glass only (separate Linux root password per node) | E0 / Josh | | |
| PVE 2FA recovery codes | Proxmox (cluster-wide) | E0's admin login | | If TOTP device is lost | E0 / Josh | | |
| PBS admin | Proxmox Backup Server | | | Backups | E0 / E1 | | |
| PBS encryption key | PBS | — | | Without it, every backup is unreadable | E0 / Josh | | |
| FW-EDGE01 admin | OPNsense | root | | | E1 / E4 | | |
| FW-INT01 admin | OPNsense | root | | | E1 / E4 | | |
| AD Domain Admin | northstar.lan | | | | E2 / E3 | | |
| AD DSRM | CORP-DC01 | — | | Directory restore mode | E2 / E3 | | |
| Wazuh admin (enterprise) | SOC-SIEM01 | admin | | | E4 / E1 | | |
| Wazuh admin (practice) | PRAC-SIEM01 | admin | | | E4 / E1 | | |
| Wazuh enrolment password | both SIEMs | — | | Agent enrolment | E4 | | |


## Doc 2: "Northstar — Lab accounts" (E0, E0D, Josh + engineers; never interns)

Same columns. One row per VM's local admin (filled in as each VM is built), plus the shared rows at the bottom.

| Row name (what the repo refers to) | System | Account | Secret | Purpose | Recovery owner | Last changed | Changed by |
|---|---|---|---|---|---|---|---|
| MGMT-JUMP01 local admin | MGMT-JUMP01 (Ubuntu Desktop 24.04, node blue) | | | In-guest admin | E1 | | |
| CORP-DC01 local admin | CORP-DC01 (Windows Server 2022, node blue) | | | In-guest admin | E2 | | |
| CORP-FS01 local admin | CORP-FS01 (Windows Server 2022, node blue) | | | In-guest admin | E2 | | |
| CORP-LEGACY01 local admin | CORP-LEGACY01 (Windows Server 2016, node blue) | | | In-guest admin | E2 | | |
| CORP-PC01 local admin | CORP-PC01 (Windows 11 Pro, node blue) | | | In-guest admin | E2 | | |
| CORP-PC02 local admin | CORP-PC02 (Windows 11 Pro, node blue) | | | In-guest admin | E2 | | |
| CORP-PC03 local admin | CORP-PC03 (Windows 11 Pro, node blue) | | | In-guest admin | E2 | | |
| CORP-PC04 local admin | CORP-PC04 (Windows 10 Pro, node blue) | | | In-guest admin | E2 | | |
| CORP-PC05 local admin | CORP-PC05 (Windows 11 Pro, node blue) | | | In-guest admin | E2 | | |
| CORP-PC06 local admin | CORP-PC06 (Windows 10 Pro, node blue) | | | In-guest admin | E2 | | |
| DMZ-WEB01 local admin | DMZ-WEB01 (Ubuntu Server 22.04, node blue) | | | In-guest admin | E3 | | |
| DMZ-MC01 local admin | DMZ-MC01 (Ubuntu Server 20.04.1, GA kernel held + JRE 8u181 + Minecraft 1.8.8, node blue) | | | In-guest admin | E3 | | |
| DMZ-DEV01 local admin | DMZ-DEV01 (Ubuntu Server 22.04, node blue) | | | In-guest admin | E3 | | |
| CORP-PC07 local admin | CORP-PC07 (Ubuntu Desktop 22.04, node blue) | | | In-guest admin | E3 | | |
| CORP-PC08 local admin | CORP-PC08 (Ubuntu Desktop 22.04, node blue) | | | In-guest admin | E3 | | |
| EXT-NOISE01 local admin | EXT-NOISE01 (Ubuntu Server 24.04, node blue) | | | In-guest admin | E3 | | |
| PRAC-WEB01 local admin | PRAC-WEB01 (Ubuntu Server 24.04, node red) | | | In-guest admin | E3 | | |
| PRAC-LEGACY01 local admin | PRAC-LEGACY01 (Metasploitable2, node red) | | | In-guest admin | E3 | | |
| SOC-SIEM01 local admin | SOC-SIEM01 (Ubuntu Server 24.04, node blue) | | | In-guest admin | E4 | | |
| SOC-BLUE01 local admin | SOC-BLUE01 (Ubuntu Desktop 24.04, node blue) | | | In-guest admin | E4 | | |
| SOC-BLUE02 local admin | SOC-BLUE02 (Ubuntu Desktop 24.04, node blue) | | | In-guest admin | E4 | | |
| EXT-RED01 local admin | EXT-RED01 (Kali Linux, node blue) | | | In-guest admin | E4 | | |
| EXT-RED02 local admin | EXT-RED02 (Kali Linux, node blue) | | | In-guest admin | E4 | | |
| LAN-RED01 local admin | LAN-RED01 (Kali Linux, node blue) | | | In-guest admin | E4 | | |
| PRAC-RED01 local admin | PRAC-RED01 (Kali Linux, node red) | | | In-guest admin | E4 | | |
| PRAC-RED02 local admin | PRAC-RED02 (Kali Linux, node red) | | | In-guest admin | E4 | | |
| PRAC-SIEM01 local admin | PRAC-SIEM01 (Ubuntu Server 24.04, node red) | | | In-guest admin | E4 | | |
| PRAC-BLUE01 local admin | PRAC-BLUE01 (Ubuntu Desktop 24.04, node red) | | | In-guest admin | E4 | | |
| PRAC-BLUE02 local admin | PRAC-BLUE02 (Ubuntu Desktop 24.04, node red) | | | In-guest admin | E4 | | |
| Fictional AD users (16) | northstar.lan | see import | | Pasted from `New-NorthstarDirectory.ps1` output, then the CSV is deleted | E2 | | |
| AD service accounts | northstar.lan | svc-backup, svc-webapp | | | E2 | | |
| Intern Proxmox logins | Proxmox | <first.last>@pve | | Set at first login by the intern; record only that it exists | E4 | | |
| Intern in-guest / Wazuh accounts | Kali, Blue desktops, Wazuh | per intern | | Issued per half-cohort; disable at week 7 swap / end | E4 | | |
