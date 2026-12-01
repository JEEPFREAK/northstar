# Scenario manifest — TEMPLATE

> Copy into the **instructor repo** (`northstar-instructor/scenarios/ATK-xx.md`). Never commit a filled-in manifest to the
> engineers' repo. Nothing is applied to the range until the overseer signs §8.

1. **ID / title / tier:** ATK-__ / ______ / core | advanced
2. **Learning objective (Red) / (Blue):**
3. **Target VM(s) and exact versions** (OS build, app version, runtime version, config file hashes):
4. **Weakness to introduce** — exact change, file, command; applied only *after* CP02:
5. **Flows required** (IDs from `generated/network/flow-matrix.md`; gated flows to enable and for how long):
6. **Expected telemetry** (E4): event source, rule ID / event ID, what Blue should see — and proof it arrives even if the attack fails:
7. **Test procedure (non-destructive) and pass criteria;** flag location; **reset procedure** and time:
8. **Approval:** overseer ____ date ____ · independent verifier ____ · deputy ____
9. **Change log:**
