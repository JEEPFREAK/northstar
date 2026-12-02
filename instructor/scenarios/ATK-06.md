# ATK-06 — Identity / AD permission weakness (DRAFT)

1. **ID / title / tier:** ATK-06 / From domain user to privileged identity / advanced
2. **Objective.** Red: from the phished user's domain account, find and abuse one identity misconfiguration to gain a
   privileged group or account. Blue: catch the tell-tale ticket requests or directory changes and explain the path.
3. **Target:** CORP-DC01 10.10.30.10 (`northstar.lan`). Starting point: `handouts/assumed-breach.md`.
4. **Weakness: pick one per half, applied after CP02** (the "designated identity permission test"):
   - (a) **Service account with an SPN and a weak password**: `svc-webapp` gets an SPN; password reset to the weak
     value in the Lab accounts Doc (row `svc-webapp weak H1`). Classic Kerberos service-ticket cracking path.
   - (b) **Delegated permission mistake**: the phished user's department group gets a write permission over a
     privileged group or account (exact ACE recorded in the DC's change log).

   Never weaken Domain Admins or krbtgt directly; the point is the misconfiguration path.
5. **Flows:** baseline F06 (LAN → DC AD ports). No gated flows.
6. **Telemetry:** (a) 4769 service-ticket requests for `svc-webapp` with **RC4** encryption type (0x17) from LAN-RED01;
   (b) 5136 directory-service changes and 4728/4732/4756 group membership changes (needs the DS Changes auditing from
   runbooks/05 **and** a SACL on the target object; add it as part of the weakness). Either way: logons from
   10.10.40.150 with the phished user.
7. **Test / pass / reset.** Owner E2 with E4. Pass: the privileged group/account is reached and E4 can show the path from
   Wazuh. **Reset:** a DC change can't be cleaned by hand reliably. Roll back the **AD set** (DC, FS, LEGACY, PCs) together to
   CP03 (runbooks/10 §1b). Safe because machine-password rotation is off (DEC-021). **Second half:** use the other option.
8. **Approval:** overseer ____ date ____ · independent verifier ____ · deputy ____
9. **Change log:** 2026-12-02 drafted.
