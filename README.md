# Northstar range

An isolated enterprise-in-a-box on Proxmox for a cybersecurity internship: two OPNsense firewalls, an AD
domain, a DMZ with deliberately weak applications, a Wazuh SOC, and a separate practice lane.
Run by four student engineers and an overseer; used by two Red and two Blue interns per cohort.

**Topology diagram:** [`generated/network/topology.md`](generated/network/topology.md) (regenerated from the registry).

**If you are new — or you have just inherited this project — read in this order:**

0. `REVIEW-2026-11-30.md` — why this repo looks the way it does.
1. `CONTINUITY.md` — who has authority, where the keys are, what to do first.
2. `DECISIONS.md` — what was decided, what is still open, and why.
3. `tracker/NORTHSTAR_TRACKER.md` — what is done and what is next.
4. `runbooks/01-build-order.md` — the order things must happen in.

## How this repo works

```
registry/northstar.yaml   ← THE source of truth: networks, VMs, MACs, flows, scenarios
tools/ns.py               ← validates the registry and generates everything below
generated/                ← never edit by hand (bridges, VM creation, firewall plan, tests, tables)
systems/<HOST>.md         ← one per VM: generated header + human build record
network/<ZONE>.md         ← one per network: generated header + human notes
proxmox/                  ← host scripts: isolation check, e-stop, isolate VM, checkpoints, restore test, access
tests/                    ← in-VM flow tests (bash + PowerShell); evidence/ holds results
identity/                 ← AD users/groups/GPO and file-share scripts
runbooks/                 ← how to do each job, step by step
policy/                   ← rules of engagement, scenario manifest template, vault Doc template
tracker/                  ← task tracker (importable into Notion)
assignments/              ← who builds what, when (phase1/, phase2/)
telemetry/                ← Wazuh agent installers, group configs, custom rules, audit rules, Sysmon installer
apps/                     ← Minecraft service, Noisemaker, placeholder company website
instructor/               ← scenario manifests, handouts, flags plan. Engineers may read; interns never get access
```

Change anything about the lab → edit the registry → `python3 tools/ns.py generate` → commit registry +
generated files + docs **in the same commit**, with a reason. `python3 tools/ns.py check` must say `OK`.

## Golden rules

1. **Isolation first.** No vulnerable VM starts until `proxmox/host-isolation-check.sh` and the flow tests pass. Any failed isolation test stops practice and exercises.
2. **No secrets in git.** Vault references only. Firewall `config.xml` exports and credential files contain secrets — they go to the encrypted backup store, never here.
3. **Instructor material stays in the instructor repo.** Interns may be able to read this one.
4. **Snapshots are not backups.** A checkpoint is done when the PBS backup exists *and* a restore of it has been tested.
5. **Nothing in a personal account.** Repos, vault, Notion, licences belong to the institution with at least two owners.
6. **If in doubt, stop the lab** (`proxmox/estop.sh cut all`) and ask. Stopping is always allowed.

## Everyday commands

```bash
python3 tools/ns.py check                          # validate the registry
python3 tools/ns.py generate                       # regenerate everything
sudo proxmox/host-isolation-check.sh               # host audit (on the Proxmox node)
sudo proxmox/estop.sh cut all                      # EMERGENCY STOP
sudo proxmox/isolate-vm.sh <vmid>                  # unplug one VM, keep it running
sudo proxmox/checkpoint.sh CP02 enterprise --cold --backup --apply
sudo proxmox/restore-set.sh ad --apply --start     # isolated restore test
./flowtest.sh run --only DENY                      # inside a VM, Phase 1
```
