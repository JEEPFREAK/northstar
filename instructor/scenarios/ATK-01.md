# ATK-01 — Public web application (DRAFT, needs DEC-013)

1. **ID / title / tier:** ATK-01 / Exposed vulnerable web application / core
2. **Objective.** Red: find and exploit a web vulnerability on the public site from the Internet (EXT). Blue: spot the
   scanning and the attack patterns in the web logs, scope what was touched, report.
3. **Target:** DMZ-WEB01 10.10.20.10. Ubuntu 22.04, Apache (version ____). The public pages (`apps/website/`) stay as they are.
4. **Weakness (DEC-013, pick one, applied after CP02):**
   - (a) **Recommended:** a deliberately vulnerable training app **different from the practice lane's** (DVWA and Juice
     Shop are already used there). OWASP Mutillidae II is a common choice. Install it on its own path (e.g. `/portal/`)
     and name it as the "customer portal" so it fits the story.
   - (b) DVWA, at a higher security level than practice, with a different flag path.

   Version + SHA-256 in `systems/DMZ-WEB01.md`. App admin/DB credentials → Lab accounts Doc.
5. **Flows:** F01 (EXT → WEB01 80/443). No gated flows unless the manifest adds a callback (then a new gated flow is
   added to the registry first).
6. **Telemetry (agent group `atk01`):** Apache access + error logs; Wazuh's built-in web-attack rules (SQL injection,
   XSS, scanner user-agents, 400/500 bursts). Noisemaker traffic (UA `NorthstarNoise/1.0`) is the normal baseline Blue
   compares against. Must fire even when an injection attempt fails.
7. **Test / pass / reset.** Owner E3 runs the intended path once. Pass: flag retrieved; E4 sees the alerts within 5 min.
   Reset: roll back DMZ-WEB01 to its CP03 snapshot. **Second half:** new flag location (flags-plan.md).
8. **Approval:** overseer ____ date ____ · independent verifier ____ · deputy ____
9. **Change log:** 2026-12-02 drafted.
