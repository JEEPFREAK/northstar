# Scenarios — calendar and run procedure

## 14-week cohort (same pattern in each half)

| Weeks (half 1 / half 2) | Red pair | Blue pair | Range |
|---|---|---|---|
| 1–2 / 8–9 | Practice lane (DVWA, Juice Shop, Metasploitable2) | Practice SIEM: baseline, dashboards, triage of Red's practice | practice (`red` node suggested) |
| 3–4 / 10–11 | **External**: ATK-01 web → ATK-03 Jenkins → ATK-02 Minecraft | Detect, scope, report each | enterprise |
| 5–6 / 12–13 | **Assumed breach** (`handouts/assumed-breach.md`): ATK-04 files → ATK-06 identity → ATK-05 legacy | Same | enterprise + LAN-RED01 on |
| 7 / 14 | Reports | Reports | week 7: range reset (runbooks/10 §1b) + team swap |

Core scenarios (ATK-01–04) must run in both halves. Advanced (ATK-05, ATK-06) run if the half has time.

## Running one scenario (any week)

1. Manifest signed (§8); weakness applied and dry-run passed in Phase 2.
2. E1 opens only the gated flows the manifest names (G01 for ATK-02, G05 for ATK-03 if needed, G04+G06 for ATK-05) and logs the time.
3. E4 attaches the instructor-only Red tooling ISO to the Red Kali (DEC-027) if the manifest needs it.
4. Red works; Blue watches from SOC-BLUE01/02. Instructor watches both and may stop at any time.
5. Afterwards: gated flows closed, tooling ISO detached, target rolled back to CP03 if the scenario changed it.
   Record start/end and anything odd in the manifest's change log.
