# Continuity plan — "if the overseer disappears tomorrow"

**Goal:** the internship keeps running if any one person, including the overseer, is gone without warning.
**Test:** the deputy overseer, using only this repo, the vault and the break-glass kit, can (1) stop the lab,
(2) restore it from backup, (3) run a cohort, and (4) grant and remove access. That is rehearsed, not assumed (§6).

> Fill in every `____` at the 1 December meeting. Until this table has two names per row, the project has a single point of failure.

## 1. People

| Role code | Role | Primary | Deputy | Authority |
|---|---|---|---|---|
| E0 | Overseer / project lead | ____ | E0D | Approves scenarios, gates, launch; can stop the lab |
| E0D | Deputy overseer | ____ | SPONSOR | **Same authority as E0 when E0 is unreachable for 48 h**, or immediately in an incident |
| SPONSOR | Institutional sponsor (staff/faculty, *not a student*) | **Josh (supervisor)** | E0 | Owns accounts and hardware on behalf of the institution; appoints a new E0 if both E0 and E0D are gone |
| E1 | Network and virtualization | ____ | E4 | |
| E2 | Windows and identity | ____ | E3 | |
| E3 | Linux and applications | ____ | E2 | |
| E4 | Security operations | ____ | E1 | |

Deputies are paired so each engineer's deputy works next to that system anyway (E1↔E4 share firewall
logs; E2↔E3 are both system builders). Change the pairing in `registry/northstar.yaml → roles` if you prefer.

**Escalation (post this where interns can see it):** whoever notices → E0 → E0D → SPONSOR. Anyone may run the emergency stop first and call second.

## 2. Asset register — everything that can lock you out

Rule: **every row has at least two named humans, and at least one of them is not a student.** Nothing lives in a personal account.
"Vault" = the secure Google Doc (DEC-011), owned by Josh's/the institution's account, shared to named people only — see the DEC-011 guardrails.

| # | Asset | Where | Primary | Secondary | Break-glass copy |
|---|---|---|---|---|---|
| 1 | Physical host: location, power, BIOS/IPMI password | Vault Doc | E1 | SPONSOR (Josh) | Kit |
| 2 | Proxmox `root@pam` + 2FA recovery codes | Vault Doc | E0 | E0D | **Kit (paper)** |
| 3 | Proxmox Backup Server admin + **encryption key** (if used) | Vault Doc | E0 | E1 | **Kit (key as paper/QR)** |
| 4 | GitHub repo `JEEPFREAK/northstar` (move to an organisation so Josh can co-own, DEC-010) | — | E0 | SPONSOR (Josh) | — (≥2 owners) |
| 5 | Instructor material: `instructor/` in the same repo; flag/credential values in the Lab accounts Doc | — | E0 | E0D + SPONSOR | — |
| 6 | **Vault Google Doc itself** — owning account password + 2FA + account-recovery | — | E0 | SPONSOR (Josh) | **Kit (recovery codes)** |
| 7 | Notion workspace (if kept as the read-only view) | — | E0 | E0D | — |
| 8 | Windows licences / media source account | Vault Doc | E2 | SPONSOR (Josh) | — |
| 9 | OPNsense admin (both firewalls) | Vault Doc | E1 | E4 | — |
| 10 | AD Domain Admin + DSRM password | Vault Doc | E2 | E3 | — |
| 11 | Wazuh admin (both SIEMs) | Vault Doc | E4 | E1 | — |
| 12 | Artifact store (hashed ISOs, installers) | — | E1 | E3 | Off-host copy |
| 13 | Calendar with expiry dates (runbooks/12) | Shared calendar | E0 | E0D | — |

Row 6 is the catch with a Doc-as-vault: the vault can lock *itself* away. The Google account that owns the Doc, its 2FA, and its
recovery codes must be in the break-glass kit, or a lost phone takes every other secret with it.

## 3. Break-glass kit

A sealed envelope (or the institution's secure store) held by **SPONSOR**, with a copy owned by **E0D**. Contents:

1. Proxmox host address, physical location, how to reach the console (keyboard/IPMI).
2. `root@pam` password and 2FA recovery codes.
3. The vault Google Doc URL, the owning account's recovery codes, and who to ask for access (Josh / E0).
4. PBS admin credentials and the PBS encryption key (if any).
5. The repository URLs and the name of the organisation that owns them.
6. One page: "First 24 hours" (§4, printed).

Rotate after any person leaves, after use, and every six months. Record the date opened/rotated in the change log (§7).

## 4. If the overseer is suddenly unavailable

**First 24 hours (E0D, or SPONSOR if E0D is also unreachable)**
1. If interns are mid-exercise and there is any doubt: `sudo proxmox/estop.sh cut all` (runbooks/09). Stopping costs nothing.
2. Open the vault (or the kit). Confirm you can log in to Proxmox and PBS. If not, stop and get SPONSOR + institutional IT.
3. Read `README.md`, this file, `DECISIONS.md` and the tracker's open items. Do not change anything yet.
4. Tell the engineers and interns who is in charge now.

**First week**
5. Run `sudo proxmox/host-isolation-check.sh`. Check the latest PBS backup and verify job dates.
6. Rotate the credentials only E0 knew (Proxmox root, vault owner) and add a second owner everywhere in §2.
7. Decide: continue the cohort as scheduled, pause, or reset to CP03 (runbooks/10).
8. Name a new E0D.

## 5. Knowledge cannot live in one head

- **Two-person rule for knowledge:** every Phase task has a doer *and* a reviewer; the reviewer is the deputy wherever possible.
- **Deputies do it once themselves.** Before Phase 3 sign-off each deputy has personally: built one VM of their partner's type from the runbook, run their partner's flow tests, and restored one of their partner's VMs.
- **"Exact steps actually used"** go in `systems/<host>.md` as pasted commands, not prose. If you clicked through a GUI, write the click path.
- **Ten-minute walkthrough recording** per role (screen + voice), stored next to the repo, at the end of Phase 3.
- Student engineers will graduate. Offboarding (runbooks/10 §4) includes a handover meeting with their successor *and* their deputy.

## 6. Rehearse it

| Drill | Who | When | Pass criterion |
|---|---|---|---|
| Emergency stop + restore | E0D (not E0) | Before launch, then each cohort | Lab cut in < 1 min; restored after checks |
| Isolated restore of the AD set | Deputy of E2 | Phase 3, then monthly | Domain logon works on restored copies; time recorded |
| "Overseer is gone" tabletop | E0D + SPONSOR, E0 absent | Before launch, then each semester | §4 steps 1–5 done from the kit alone |
| Rebuild one VM from the registry + runbook | A deputy, not the owner | Phase 3 | Matches `systems/<host>.md`; flow tests pass |

## 7. Change log of this plan

| Date | Who | Change |
|---|---|---|
| 2026-11-30 | review | Created |
