# Phase 2 — services, identity, telemetry, then scenarios

**Goal:** turn the empty Phase 1 machines into a working (fictional) company, prove it (runbooks/13), take **CP02**, then
build the training scenarios on top. Suggested dates: work block **Tue 8 – Fri 11 Dec**, scenario build **Mon 14 – Tue 15**,
Phase 2 gate **Tue 15 evening**, Phase 3 acceptance from **Wed 16**. Change dates here, not in chat.

**Starts only after the Phase 1 gate:** every VM built and documented, DENY tests passing, CP01 taken.

| Who | Assignment | Key references |
|---|---|---|
| E1 Network | `E1.md` | `generated/network/opnsense-plan.md`, `generated/proxmox/sdn-plan.md` (MTU) |
| E2 Windows & identity | `E2.md` | runbooks/05, `identity/` |
| E3 Linux & apps | `E3.md` | runbooks/06, `apps/` |
| E4 Security ops | `E4.md` | runbooks/07, `telemetry/`, `generated/telemetry/agent-plan.md` |
| E0 Overseer | `E0.md` | `instructor/` (scenario manifests) |

## The order matters

```
Day 1  E1 baseline flows ─┬─► E2 DC promotion ─► Day 2 E1+E2 DHCP DNS → DC ─► E2 joins ─► users/shares/GPO/Sysmon
                          ├─► E4 groups + rules ─► Linux agents (DMZ, PCs) ─► Windows agents as each host is joined
                          └─► E3 MC01 service, Jenkins, website ─► Noisemaker, auditd
Day 3  everyone: full flow tests + runbooks/13 workflow checks (verifier ≠ builder) → fixes
Day 4  fix day → E0 runs the runbooks/13 sign-off → CP02 (cold, backed up)
Day 5-6 E0 + owners apply weaknesses from instructor/scenarios/ → E4 proves telemetry → scenario dry runs → gate
```

- **E1's baseline flows block everyone else** (AD logons, agent enrolment, web access). Do them first thing on Day 1.
- **No training weakness before CP02.** That includes ATK-02 and ATK-05: the old OS/Java versions are part of the build,
  but the gated flows stay off and nothing else is loosened until the scenario step.
- **Instructor manifests drive the scenario step.** Engineers implement what a signed manifest says, nothing more.

## Daily

Same 15-minute stand-up. E1 posts the host-check line for both nodes; E4 posts the agent count (`n/14`).

## Phase 2 gate (E0, Tue 15)

- [ ] runbooks/13 complete with evidence; CP02 exists (and its backup, or the DEC-006 exception is recorded)
- [ ] Each scenario manifest is signed; its weakness is applied; its dry run passed; its telemetry was seen **even when the attack failed**
- [ ] Gated flows are back OFF after the dry runs; scenario targets reset to CP02 + weakness state
- [ ] Open issues listed in the tracker with owners
