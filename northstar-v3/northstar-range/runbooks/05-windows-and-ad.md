# 05 — Windows and Active Directory

## Templates (VMIDs 8001–8004)

1. Create the template VM with the same settings as the registry template (OVMF + EFI disk; TPM for Win 11; VirtIO SCSI + NIC; virtio-win ISO on the second CD).
2. Install with an **`autounattend.xml` answer file** that creates a local admin account. Recent Windows 11 builds insist on
   a Microsoft account and network during setup and have removed several manual bypasses; an answer file is the reliable
   offline route. Test it on the template first.
3. Load VirtIO storage driver during setup; afterwards install the virtio-win guest tools (drivers + QEMU guest agent).
4. **Turn off automatic device encryption before the first restart after setup** (set
   `HKLM\SYSTEM\CurrentControlSet\Control\BitLocker\PreventDeviceEncryption = 1` in the answer file). A vTPM-sealed
   BitLocker volume can demand a recovery key after a restore or TPM change.
5. Apply the approved offline updates (runbooks/02). Do **not** install the Wazuh agent in a template.
6. `sysprep /generalize /oobe /shutdown` (with an answer file for OOBE). If sysprep fails on provisioned app packages, check
   `C:\Windows\System32\Sysprep\Panther\setupact.log` for the package name.
7. Convert to template. Record ISO hash, build number and update level in a `systems/TEMPLATE-<name>.md`.
8. Clone with `generated/proxmox/clone-vms.sh --apply <ids>` — it re-applies the registry MAC, bridge, resources, tags and protection.

**Storage note:** EFI and TPM state disks are raw; snapshots of them work on LVM-thin/ZFS but not on plain directory storage.

## Phase 1 per VM

Hostname = registry name (≤ 15 chars). Servers: static IP, gateway .1, DNS = FW-INT01 (.1) until AD exists.
Clients: DHCP (reservation by MAC). Time from FW-INT01. Record the **install date** (evaluation clock — DEC-002).
No promotion, no joins in Phase 1.

## Phase 2

```powershell
# DC01 — name per DEC-001; DSRM password from the vault
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-ADDSForest -DomainName '<DEC-001 name>' -DomainNetbiosName '<NETBIOS>' -InstallDns -SafeModeAdministratorPassword (Read-Host -AsSecureString)
# after reboot: DNS on DC01 = its own IP first, 127.0.0.1 second. No forwarders (no Internet).
w32tm /config /manualpeerlist:"10.10.30.1,0x8" /syncfromflags:manual /reliable:yes /update
w32tm /resync; w32tm /query /status
```
Then: switch the DHCP DNS option to 10.10.30.10 (FW-INT01), join servers and PCs, redirect new computers to the
Northstar OU (`redircmp "OU=Workstations,OU=Northstar,<domain DN>"`), run `identity/New-NorthstarDirectory.ps1 -WhatIf`,
then for real, then `identity/New-NorthstarShares.ps1` on FS01. Import the credential file into the vault and delete it.

### Advanced Audit Policy (GPMC → NS-Baseline-Observability)

Computer Configuration → Policies → Windows Settings → Security Settings → Advanced Audit Policy Configuration:

| Category | Subcategory | Setting |
|---|---|---|
| Account Logon | Credential Validation; Kerberos Authentication Service; Kerberos Service Ticket Operations | Success, Failure |
| Account Management | User Account Management; Security Group Management | Success, Failure |
| Detailed Tracking | Process Creation | Success |
| DS Access | Directory Service Access; Directory Service Changes | Success, Failure |
| Logon/Logoff | Logon; Special Logon | Success, Failure |
| Object Access | File System; File Share; Detailed File Share | Success, Failure |
| Policy Change | Audit Policy Change | Success |
| Privilege Use | Sensitive Privilege Use | Success, Failure |

Plus Security Options → *Audit: Force audit policy subcategory settings to override audit policy category settings* = Enabled.
Verify on a member: `auditpol /get /category:*`. Sysmon (from the tools ISO) on all nine Windows hosts — runbooks/07.

### Baselines and CP02

PC03, PC05 (and Linux PC08) are **comparison baselines**: domain-joined, monitored, never given training weaknesses.
Check ordinary workflows (logon as a fictional user, open their department share, denied on another department's share,
browse the intranet site) **before** CP02. Training weaknesses are applied only from the private manifest, after CP02.

### Restores

Restore the AD set together (`restore-set.sh ad`). VM Generation ID (set on every Windows VM) protects the DC on
snapshot rollback; the NS-Baseline GPO disables machine-password rotation so members restored from a different
checkpoint still trust the domain.

## ATK-05 — EternalBlue / MS17-010 legacy target (DEC-024)

Target configuration and detection are here; the exploitation procedure lives in the instructor repo.

- **Pick the OS from the instructor's own EternalBlue notes** (DEC-024). The widely used EternalBlue exploit targets
  Windows 7 / Server 2008 R2. Server 2016 (build 14393) is vulnerable to MS17-010, but the 2016 path is a different,
  credentialed variant, not EternalBlue itself. If the notes used 2008 R2 / Win 7, switch CORP-LEGACY01 to the
  `server2008r2` template in the registry (SATA disk + e1000 NIC, already supported by the generator).
- Unpatched build, **SMBv1 enabled on this one host only**. SMBv1 stays off everywhere else.
- Reachable only from the LAN during the scenario window (gated G04); its payload connection back to LAN-RED01 needs gated
  G06 (SRV → LAN is otherwise denied). Both are off by default and logged.
- The exploit can blue-screen the target. That's expected: roll CORP-LEGACY01 back alone to its CP03 snapshot. This is safe
  for a member server because machine-password rotation is disabled (DEC-021).
- Keep a domain join, the Wazuh agent and auditing on it, so Blue has something to see. Detection: runbooks/07 §ATK-05.

## Assumed breach — CORP-PC02 + LAN-RED01 (DEC-003)

ATK-04/05/06 start from an assumed breach: an employee was phished.

- **CORP-PC02** is the phished workstation (`foothold: true`): an ordinary Finance PC, domain-joined, monitored, and not a
  baseline box. Red gets its Proxmox console logged in as a **standard** domain user from `identity/users.csv`. No local admin.
- **LAN-RED01** (VMID 412) is a Kali "drop box" on the same LAN. A Windows Finance PC has no attack tooling, and
  bringing tools onto it would mostly turn the exercise into fighting Defender. **Powered off** outside the ATK-04/05/06 windows. To Blue
  it's a rogue device on the corporate network, which is a finding in its own right.
- Firewall needs:
  - ATK-04 (file server) and ATK-06 (DC) use the baseline LAN → AD/file flows (F06, F07). No extra openings.
  - ATK-05 needs **G04 + G06**.
- Rotate the phished identity each half-cohort (week 7) and record it in the instructor manifest. CORP-PC02 and LAN-RED01
  are reset with the rest of the range (runbooks/10 §1b).
