# ATK-03 — Exposed CI server (Jenkins) (DRAFT)

1. **ID / title / tier:** ATK-03 / Weak access control on an exposed Jenkins / core
2. **Objective.** Red: get from "Jenkins is on the Internet" to running code on the CI server. Blue: spot the
   logins/config access, the unusual process tree under `jenkins`, and any callback.
3. **Target:** DMZ-DEV01 10.10.20.30:8080. Ubuntu 22.04, Jenkins LTS ____ + JDK ____ (pinned, offline).
4. **Weakness: pick one per half, applied after CP02** (the "designated access-control test"):
   - (a) A guessable admin credential (value in the Lab accounts Doc, row `Jenkins weak admin H1/H2`).
   - (b) Anonymous **Overall/Read** enabled, so job configurations are visible, one containing a planted **fake**
     credential for a low-privilege Jenkins user.
   - (c) A low-privilege synthetic developer account that was wrongly given script-console rights.

   Record which option and the exact setting change in `systems/DMZ-DEV01.md` → *Change log*.
5. **Flows:** F03 (EXT → DEV01 8080). Callback only if the run needs it: gated **G05** (DEV01 → EXT), opened for the window by E1.
6. **Telemetry (agent group `atk03`):** Jenkins log via journald (verify the 4.14 agent collects it); add an audit rule on
   DEV01 for processes started by the `jenkins` user (same pattern as MC01's `ns_mc_exec`: key `ns_jenkins_exec`, plus a
   local rule beside 100201); firewall log for G05 attempts.
7. **Test / pass / reset.** Owner E3. Pass: flag retrieved, and the process-execution alert seen even if the callback is
   blocked. Reset: roll back DMZ-DEV01 to CP03. **Second half:** switch to a different option (a/b/c) and a new flag.
8. **Approval:** overseer ____ date ____ · independent verifier ____ · deputy ____
9. **Change log:** 2026-12-02 drafted.
