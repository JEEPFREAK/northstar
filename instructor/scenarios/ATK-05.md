# ATK-05 — EternalBlue (MS17-010) on CORP-LEGACY01 (DRAFT: needs DEC-024 + your EternalBlue notes in `instructor/reference/`)

1. **ID / tier:** ATK-05 / advanced
2. **Objective.** Red: lateral movement from an assumed breach to an unpatched legacy server. Blue: spot SMBv1 and the
   exploit pattern, the callback, and the new process or service on the target.
3. **Target:** CORP-LEGACY01 10.10.30.30. **OS per DEC-024. Decide from your notes:** Server 2008 R2 SP1 or Win 7 for classic
   EternalBlue; Server 2016 only with the credentialed MS17-010 variant. Build ____, SMBv1 on (this host only), no MS17-010 patch.
4. **Weakness:** missing patch + SMBv1. Applied after CP02 (or built in, if the OS image is pre-patch by nature).
5. **Flows:** G04 (LAN → LEGACY01 tcp/445) + G06 (LEGACY01 → LAN callback, e.g. tcp/4444 to LAN-RED01 10.10.40.150). Both gated, logged.
6. **Starting point:** assumed breach (`handouts/assumed-breach.md`): CORP-PC02 phished user (Doc row `Phished identity H1/H2`) + LAN-RED01 (10.10.40.150) powered on for the window.
7. **Telemetry (agent group `atk05`):** firewall logs for G04/G06; Suricata MS17-010 alerts if enabled on FW-INT01; target Security/System logs via
   Wazuh (runbook 07 §ATK-05). Must fire even if the target crashes.
8. **Reset:** roll back CORP-LEGACY01 to its CP03 snapshot (safe alone, DEC-021); power off LAN-RED01; close G04/G06.
9. **Approval:** overseer ____ date ____ · independent verifier ____ · deputy ____
10. **Change log:** 2026-12-01 drafted · 2026-12-02 moved into repo
