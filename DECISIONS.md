# Decisions log

Every decision that changes what gets built lives here. **Open** decisions block the work in the "Blocks" column.
When one is decided: fill in *Decided / by / date*, change the registry if needed, regenerate, commit.
Never delete a row. Reverse a decision by adding a new one that supersedes it.

Owner of this file: **E0 (overseer)**; deputy **E0D**.

## Decide at the 1 December meeting (these block Phase 1)

| ID | Question | Options | Recommendation | Blocks | Decided / by / date |
|---|---|---|---|---|---|
| DEC-001 | AD domain name. | — | — | — | **DECIDED `northstar.lan` / E0 / 2026-11-30.** Registry updated. |
| DEC-002 | Windows licensing and media. Win 10 is past end of support; Server 2016 reaches end of support **12 Jan 2027**. | — | — | All Windows builds | **DECIDED: licensed (institutional keys) for most editions / E0 / 2026-11-30.** Two to-dos: (1) confirm a licence exists for **each** edition in the registry — Win 10 Pro, Win 11 Pro, Server 2016, Server 2022 — "most" leaves a gap to close; (2) still **download + hash the Server 2016 media now** (DEC-024 needs a specific early build, and media is withdrawn after 12 Jan 2027). |
| DEC-003 | **How does Red reach ATK-04/05/06?** | — | — | Scenario manifests; firewall Phase 2 | **DECIDED: assumed breach / E0 / 2026-11-30.** Phished workstation **CORP-PC02** (standard Finance user) + Kali drop box **LAN-RED01** (VM 412, added 1 Dec: a Finance PC has no tooling). ATK-04/06 use baseline flows; ATK-05 needs gated G04 + G06. G02/G03 stay as optional advanced variants. |
| DEC-006 | Backup destination. Snapshots are **not backups**. | — | — | CP01 | **DECIDED: existing PBS / E0 / 2026-11-30. BLOCKED 1 Dec: PBS is not yet attached to CLL-RVB.** Attach it before Mon 7 (CP01). Until then, see runbooks/08 §Interim. If neither is ready, CP01 is snapshot-only and the Phase 1 gate records that exception. |
| DEC-010 | Where is the truth? Today the plan exists as 5 PDFs + a Notion export that repeat the same tables (one change = 6 edits). | (a) git repo owned by an **organisation** account, Notion optional read-only view (b) Notion only (c) both editable | (a). Two repos: `northstar-range` (engineers, overseer) and `northstar-instructor` (overseer, deputy, sponsor only: scenarios, flags, procedures). Git cannot restrict a folder, so "restricted `scenarios/`" inside one repo does not work. | Everything | |
| DEC-011 | Secrets vault. No password manager is used. | — | — | Every build | **DECIDED: a secure Google Doc / E0 / 2026-11-30.** Workable if you treat it like a vault — see the guardrails in the row below. |
| DEC-012 | Offline provisioning. "No actual Internet" is approved, but OS updates, Wazuh, Jenkins, Minecraft, Kali tooling all need files from the Internet. | (a) **artifact ISO pipeline** only (b) time-boxed build egress through an allow-list proxy during Phase 1, removed and re-tested before any vulnerable software exists | (a) for anything that touches vulnerable software; (b) is acceptable for plain OS patching **only** if the overseer approves it in writing and isolation is re-tested afterwards. See runbooks/02. | Phase 1 builds | |
| DEC-015 | Host. | — | — | Phase 1 | **REVISED 1 Dec: two-node cluster `CLL-RVB` (`blue` 172.16.0.210, `red` 172.16.0.220), dedicated to the lab, local LVM-thin on each.** Not one host as assumed on 30 Nov. Lab bridges can't span nodes, so placement is per set (DEC-028). No HA for lab VMs. |
| DEC-019 | Internship dates and cohort length. | — | — | Scheduling | **DECIDED: 14-week cohort / E0 / 2026-11-30.** 6 weeks Red + report, flip at week 7, 6 weeks Blue + report. Each intern does both roles. Wazuh retention = 14 weeks + 30 days; account `--expire` = last day. See runbooks/11–12. |

### Decisions from the 30 Nov / 1 Dec answers

| ID | Question | Options | Recommendation | Blocks | Decided / by / date |
|---|---|---|---|---|---|
| DEC-024 | **EternalBlue (MS17-010) target for ATK-05.** | (a) Server 2016 RTM 14393, SMBv1 on (b) **Server 2008 R2 SP1** unpatched, SMBv1 on (c) a Windows 7 SP1 target | **Correction (1 Dec):** last night's note recommended (a). More precisely, the widely used EternalBlue exploit targets Win 7 / 2008 R2. On 2016 the MS17-010 path is a different, *credentialed* variant. **Follow your own EternalBlue notes**: if they used 2008 R2 / Win 7, choose (b). The generator already supports it (template `server2008r2`: SATA + e1000). Confirm a licence for whichever you pick. | ATK-05; media | |

### Vault-in-a-Google-Doc guardrails (DEC-011)

A Doc can work as the vault **only** if it is treated like one. Minimum rules — put them at the top of the Doc:

- **Owned by the institution (Josh / a staff account), not a student.** At least two people can open it; losing one person must not lose the Doc.
- Share to **named people only** — never "anyone with the link", never a whole-domain share. Turn off commenter/viewer link access. Review the share list each cohort.
- The Google **account** holding it has a strong unique password **and 2FA**; the account-recovery options are themselves in the break-glass kit (CONTINUITY §3).
- **This Doc is the one thing not reachable from the lab** — it lives on the real Internet, so it survives the host dying. That is the whole point; keep it that way.
- Entries are **references + secrets** in a table: system, account, purpose, secret, who-owns-recovery, last-changed. Record *dates*, and rotate after anyone leaves (CONTINUITY §2, runbooks/10).
- The break-glass kit still holds the **Proxmox root password, PBS admin, and PBS encryption key** on paper — do not rely solely on an online Doc for the credentials you need when things are on fire.
- Keep it in a **Google Shared Drive** owned by the institution, not in someone's My Drive. When a person's account is removed, files in their My Drive can go with it.
- Use **two Docs**: *Infrastructure secrets* (Proxmox root, PBS, firewalls, Domain Admin/DSRM, Wazuh admin; E0, E0D and Josh only) and *Lab accounts* (fictional users, in-guest and intern accounts; engineers too). Interns never get either.
- In Share settings: turn off "Editors can change permissions and share" and "Viewers and commenters can see the option to download, print, and copy". Use version history as the change log.
- Never paste secrets into chat, email, tickets or this repo, only the Doc row name ("Vault Doc → FW-EDGE01 admin").
- Consider moving to the institution's real password manager before launch if one becomes available; it buys you audit logging and proper secret hygiene the Doc cannot.

## Adopted in registry v2 (already reflected in the files — veto by editing the registry)

| ID | Change | Why | Revert by |
|---|---|---|---|
| DEC-004 | Firewall GUIs listen **only on MGMT (vmbr60)**; OPNsense `LAN` interface = MGMT; new **MGMT-JUMP01** (VM 110) reached only through the Proxmox console. | The handoff never said where firewalls are administered. OPNsense's default puts the GUI + anti-lockout on its `LAN` interface — which would have been the corporate PC network, so the Red team's first target would be the firewall's admin page. vmbr60 was "reserved" with no purpose. | Remove the MGMT NICs and VM 110; pick another admin interface and keep the GUI off exercise zones. |
| DEC-005 | Practice lane gets **PRAC-SIEM01 + PRAC-BLUE01/02** (VMs 430–432). | Week 1–2 Blue tasks (baseline, dashboards, triage) need a SIEM with data. The enterprise SIEM has no agents until Phase 2 and the practice lane has no route to it by design. Without this, the Blue interns are idle for weeks. | Delete VMs 430–432; Blue shadows Red in weeks 1–2 instead. |
| DEC-007 | Wazuh pinned to **4.14.x**; no upgrades mid-cohort. | 5.0 is a release candidate with breaking changes (new agent port 1517, schema, daemon names). | Change `lab.wazuh_version`/`wazuh_ports`. |
| DEC-008 | SOC-SIEM01 **16 GB / 250 GB** (was 12 / 150). | Indexer heap + Sysmon on 9 Windows hosts + a full cohort of retention. Resources are not constrained. | Edit VM 400. |
| DEC-009 | SOC may reach SRV/LAN/DMZ on ICMP, SSH, RDP, WinRM (flows F14–F16). | "SOC to approved investigation endpoints" was undefined. | Delete F14–F16 or narrow the service. |
| DEC-016 | Interns (and engineers) reach VMs **only through the Proxmox web console**, with per-VM roles; no Guacamole/VPN into the lab. | Preserves isolation — there is no network path into the lab at all. Requires interns to reach the Proxmox UI (on-site or institutional VPN). | — |
| DEC-017 | EXT-NOISE01 is **not** enrolled in Wazuh. | It plays "the Internet"; removes the "optional" ambiguity from the 14-agent gate. | Set `wazuh: corp`… and change the gate count. |
| DEC-018 | Single time authority: FW-INT01 (local clock) → DC01 (PDC emulator) → domain members; everything else → nearest firewall. Servers in UTC. | Kerberos fails beyond 5 min skew; SIEM correlation needs one clock. "Approved offline time source" was undefined. | — |
| DEC-020 | Every VM is created with `onboot=0` and `protection=1`; deterministic MACs `02:4E:53:<VMID>:<NIC>`. | A host reboot must never silently start vulnerable targets; protection stops accidental deletion; deterministic MACs make DHCP reservations and rebuilds reproducible. | — |
| DEC-021 | Machine-account password rotation disabled by GPO (lab only). | Restoring the DC or a member from different checkpoints otherwise breaks the domain trust after 30 days. | Remove from NS-Baseline-Observability GPO. |

## Instructor decisions (before Phase 2)

| ID | Question | Recommendation |
|---|---|---|
| DEC-013 | DVWA is used in practice week 1 **and** as the enterprise ATK-01 target, so the enterprise exercise is a rerun. | Use a different app or a custom "Northstar" site for ATK-01, or run DVWA at a higher security level with a different flag path. |
| DEC-014 | Phase 2 is scheduled as one "final configuration meeting", but it contains the firewall matrix, AD promotion, joins, 16 users, GPOs, shares, auditing, three apps, Wazuh + 14 agents and CP02 — strictly in that order. | Make Phase 2 a 3–5 day work block with a 15-minute daily stand-up and the meeting as its *closing* review. |
| DEC-022 | ATK-02 (Log4Shell on Minecraft). | **DECIDED from the instructor's prior lab (notes received 1 Dec):** Ubuntu **20.04.1** (GA kernel held, never updated) + JRE **8u181** + Minecraft **1.8.8**, `online-mode=false`, service user without sandboxing; callbacks over gated **G01** (1389/8000/9999/9001). Target build in runbooks/06, detection in runbooks/07, attack chain and porting notes in the instructor repo (`scenarios/ATK-02.md`). |
| DEC-023 | Gated flows G01–G06: exact callback ports and duration. | Enable only for the scenario window; log the change; disable at reset (a CP03 rollback of the firewalls does this automatically). |
| DEC-028 | **Networks across two nodes.** | **REVISED 2 Dec: Proxmox SDN VXLAN VNets spanning `blue` and `red`** (E1's build choice), so any VM can run on either node. Registry `host.lab_network: sdn-vxlan`; `set_node` is now *suggested* placement (enterprise → blue, practice → red) for load. Build plan: `generated/proxmox/sdn-plan.md`. **Open:** (1) E1 confirms the VNet IDs match the registry `bridge:` names, or E0 renames them in the registry. (2) **MTU**: VXLAN costs 50 bytes, so guests need MTU 1450 or the underlay needs ≥ 1550. Pick one and record it here. Containment: the overseer accepts the VPN + perimeter firewalls as the outer boundary; pveproxy `LISTEN_IP` is still required (SDN bridges get IPv6 link-local). |
| DEC-029 | **Two-node quorum.** If either node is down, the other loses quorum and can't start or change VMs. | Add a **QDevice** (corosync-qnetd on a small third machine, e.g. the PBS server once it exists). Until then, the documented emergency command for a single surviving node is in runbooks/03. |
| DEC-025 | **Minecraft client in an offline lab.** Your notes used a normal 1.8.8 client, which signs in online. Nothing can sign in here. | (a) an open-source scripted client that speaks the 1.8 protocol (e.g. Mineflayer), staged offline with its dependencies, run on EXT-RED (b) licensed accounts + a launcher prepared outside (fragile: needs online sign-in) | (a). It only has to join and send one chat line. **Untested by me**: prove it in Phase 2 before relying on it. |
| DEC-026 | Mid-cohort reset at week 7. | Roll back the exercise range (not the SOC) to CP03 and vary flags and identities. See runbooks/10 §1b. |
| DEC-027 | Red-side tooling in an air-gapped lab: the notes clone repos, `apt install` and build with Maven, which all need the Internet. | Pre-build outside the lab, hash, store in the **instructor** artifact store, deliver on an instructor-only ISO attached to the Red Kali for the scenario window. Includes the JDK, the LDAP-referrer jar and the privilege-escalation build. Build the latter on a matching Ubuntu 20.04 system, the role your Attacker-Ubuntu played, so it runs against the target's libraries. |
