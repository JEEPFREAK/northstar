# 10 — Between cohorts, and when people leave

## 1. End of a cohort

- [ ] Collect intern reports (they were written outside the lab — §11).
- [ ] Disable intern Proxmox and Wazuh accounts (`pveum user modify <u> --enable 0`); keep for audit.
- [ ] Disable all gated flows (G01–G04); export firewall configs.
- [ ] Note lessons in the tracker and the private manifest.

## 1b. Mid-cohort flip (week 7)

The second Red pair must get **fresh** targets, while Blue's first-half history stays intact for the reports.

1. Week 7, after both teams have exported what they need for their reports.
2. Roll back the **exercise range only** to CP03, the `reset` set (everything except SOC-SIEM01, SOC-BLUE01/02 and MGMT-JUMP01):
   ```bash
   for id in $(. generated/proxmox/sets.env; echo $NS_RESET_IDS); do qm rollback "$id" "<CP03 snapshot name>"; done
   ```
   (or PBS-restore that set). Firewalls roll back too, so every gated flow is closed again.
3. Change what a returning player could have learned: rotate the phished identity on CORP-PC02, move or re-word the flags,
   and pick different synthetic files for ATK-04 (instructor manifest, "second half" column).
4. Re-run the flow tests and confirm 14/14 agents. The SIEM keeps the first half's alerts, which is fine: the new Blue pair were the
   attackers, so the history holds no surprises for them.
5. Reset the practice lane to PRAC-READY for the new Red pair's practice block (weeks 8–9).
6. Swap groups (runbooks/11).

## 2. Reset for the next cohort

1. Practice: roll back to PRAC-READY (`qm rollback <id> <PRAC-READY_snap>` per VM, or PBS restore).
2. Enterprise: roll back the whole set to CP03 (snapshots) — or, if snapshots are gone, PBS restore of CP03 (runbooks/08).
3. Check evaluation licence dates (runbooks/12). An expired evaluation **cannot** be fixed by a rollback.
4. Run `host-isolation-check.sh`, all flow tests, 14/14 agents, one scenario smoke test.
5. Create the new cohort's accounts (runbooks/11). Brief and sign the rules of engagement.

## 3. Once a semester / before a long break

- Restore drill (CONTINUITY §6) and "overseer is gone" tabletop.
- Proxmox and PBS updates **between** cohorts only, followed by the host check.
- Re-verify every vault item and break-glass kit item still works. Rotate the kit.
- Re-download anything whose source may vanish; refresh the off-host backup copy.

## 4. When an engineer leaves (graduation, semester end)

- [ ] Successor named, and their **deputy** confirmed (the deputy has already done the work once — CONTINUITY §5).
- [ ] 1-hour handover: walk through every `systems/<HOST>.md` they own; open items; anything "only in their head" gets written down there and then.
- [ ] Their 10-minute walkthrough recording is current.
- [ ] Remove from groups, disable accounts (Proxmox, vault, repos); rotate any shared secret they knew.
- [ ] Update `CONTINUITY.md` §1–2 and the roles in the registry if the pairing changes.

## 5. When the overseer changes

Same as §4, plus: transfer ownership of every asset in CONTINUITY §2 (repo org, vault org, Notion, licences), rotate
Proxmox root and the break-glass kit, and have SPONSOR countersign the change in CONTINUITY §7.
