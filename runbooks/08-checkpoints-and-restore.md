# 08 — Checkpoints, backups and restores

| Checkpoint | State | How | Kept |
|---|---|---|---|
| CP01 | Clean OS, firewalls default-deny | `checkpoint.sh CP01 enterprise --cold --backup --apply` | Until CP02 verified |
| CP02 | Functional enterprise, **no training weaknesses** | `checkpoint.sh CP02 enterprise --cold --backup --apply` | For the life of the lab — the rebuild point for new scenarios |
| CP03 | Exercise-ready (weaknesses applied, flags placed, gated flows OFF) | `checkpoint.sh CP03 enterprise --cold --backup --apply` | Reset point for every cohort |
| PRAC-READY | Practice lane ready | `checkpoint.sh PRAC-READY practice --vmstate --backup --apply` | Reset point for practice |

`--cold` shuts the set down in reverse boot order, snapshots, backs up and restarts it in boot order — one consistent
moment for the DC and all members. A checkpoint is **done** only when the backup exists in PBS *and* a restore of it has
been tested.

## PBS

Datastore on separate disks (DEC-006); scheduled **verify** job weekly; prune policy that never removes the latest CP02/CP03
(protect those backups in the PBS UI); monthly off-host sync. Encryption key in vault + break-glass kit.

## Isolated restore test (Phase 3 and monthly)

Prerequisite once: append `generated/proxmox/restore-bridges.northstar` to `/etc/network/interfaces`, `ifreload -a`.

```bash
sudo proxmox/restore-set.sh ad                  # dry run: shows which backups would be used
sudo proxmox/restore-set.sh ad --apply --start  # restores as VMID+9000 on vmbr9xx and boots in order
```
The script refuses to boot if any NIC is still on a live lab bridge. Then, through the Proxmox console of the restored copies:

- [ ] RT-FW-INT01 routes between restored SRV and LAN (ping 10.10.30.10 from a restored PC)
- [ ] Domain logon as a fictional user on a restored PC
- [ ] `nltest /sc_verify:<domain>` succeeds on a restored member
- [ ] DNS resolves internal names; `w32tm /query /status` OK
- [ ] Department share opens; another department's share is denied
- [ ] Record: backup timestamps used, total minutes from start to successful logon → tracker + `systems/CORP-DC01.md`

Clean up: `sudo proxmox/restore-set.sh ad --apply --destroy`.

## Real disaster (a live VM is gone or corrupt)

1. Stop exercises. Note what happened.
2. If the VM still exists: remove protection (`qm set <id> --protection 0`), then
   `qmrestore <volid> <id> --force 1 --storage <vm_storage>`; re-enable protection.
3. For any AD member or the DC, restore the **whole AD set** from the same checkpoint.
4. Run the flow tests for that zone and the host check. Record the time taken.
