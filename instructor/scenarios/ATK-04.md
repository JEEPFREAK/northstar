# ATK-04 — Over-shared file data after a phish (DRAFT)

1. **ID / title / tier:** ATK-04 / Sensitive file access from an assumed breach / core
2. **Objective.** Red: starting as a phished Finance user, find data they shouldn't be able to read, and take a copy to
   the drop box. Blue: notice the unusual source (LAN-RED01) using a real user's credentials, and which files were read.
3. **Target:** CORP-FS01 10.10.30.20. Starting point: `handouts/assumed-breach.md` (CORP-PC02 + LAN-RED01).
4. **Weakness: applied after CP02:** an ACL mistake, e.g. a `Payroll-Exports` subfolder inside `HumanResources` that also
   grants **GG_AllStaff** read, containing synthetic payroll-looking files + the flag. Everything is fictional and marked
   SYNTHETIC. Exact folder, ACE and files → `systems/CORP-FS01.md` *Change log*. The phished identity's password →
   Lab accounts Doc row `Phished identity H1/H2`.
5. **Flows:** baseline only: F07 (LAN → FS01 445), F06 (LAN → DC). No gated flows.
6. **Telemetry (agent group `atk04` + Windows audit policy):** 4624 logon type 3 from **10.10.40.150** (a host that never
   logs on normally); 5140/5145 share access; 4663 object reads on the subfolder (SACL from `New-NorthstarShares.ps1`);
   Sysmon network events on the source if it's a Windows host.
7. **Test / pass / reset.** Owner E2. Pass: flag read from LAN-RED01 using the phished credentials; E4 can name the user,
   source IP and files from Wazuh alone. Reset: remove the ACE and files (or roll back FS01 to CP03). **Second half:** a
   different department folder + a different phished identity.
8. **Approval:** overseer ____ date ____ · independent verifier ____ · deputy ____
9. **Change log:** 2026-12-02 drafted.
