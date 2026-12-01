# 00 — Building a VM by hand (first build) without losing the source of truth

The first build is manual so everyone learns what the scripts will later automate. The repo stays the truth with
one rule: **the registry says what to build; you write down what you actually did.**

## The loop for every VM

1. **Open your build sheet**, `generated/buildsheets/<your role>.md`, and the VM's `systems/<HOST>.md`.
2. **Create the VM in the Proxmox GUI** with exactly the sheet's values. The MAC address field matters most: DHCP
   reservations, firewall docs and the isolation check all depend on it.
3. **Install the OS.** Hostname = registry name. Network exactly as the sheet says.
4. **Write it down as you go** in `systems/<HOST>.md`:
   - *Build record*: media file + SHA-256, OS build, install date
   - *Configuration — exact steps actually used*: commands you typed; for GUI work, the click path
   - *Access*: the vault Doc row name for the local admin (never the password)
5. **Ask your deputy to verify** (CONTINUITY.md §1): they open the VM's Hardware tab and compare it with the sheet, then
   log in once. They add a line to *Validation*.
6. **Commit** the doc changes to your branch (`phase1/e1` … `phase1/e4`).

## If reality and the registry disagree

**Stop. Don't "just fix it" in Proxmox.** Raise it at stand-up or with E0. Either the build was wrong (fix the VM) or the
registry was wrong (E0 changes the registry, runs `python3 tools/ns.py generate`, commits; your sheet updates). Never
both disagreeing at once.

## Templates (Windows; optional for Linux)

Building a template is the same loop with VMID 80xx (from `registry/northstar.yaml → templates`) and name
`TEMPLATE-<type>`. Use the first VM of that type's sheet for every other field. Prepare it as in runbooks/05 (Windows) or
runbooks/06 (Linux), then *More → Convert to template*.

Cloning from the GUI: *Right-click template → Clone* → Mode **Full Clone**, the registry VMID, name, pool. **Then fix the
network before first boot**: Hardware → net0 → Edit → set the **bridge and MAC from the sheet** (a clone gets a random
MAC). Then set disk size (Hardware → Disk Action → Resize), cores, memory, and the *After* rows from the sheet.

Ubuntu installs take about 15 minutes, so plain ISO installs are fine for Linux this first time.

## Daily checks that keep it honest

- **E1** runs `sudo proxmox/host-isolation-check.sh` at the end of each build day and posts the summary line. It compares
  every VM's bridge and MAC with the registry, so a typo shows up the same day.
- Nobody starts a **practice-lane** VM until the host check has passed with vmbr70 in place.
