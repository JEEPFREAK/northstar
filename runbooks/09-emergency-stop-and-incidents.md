# 09 — Emergency stop and incidents

## When to stop (anyone may)

- Any sign of traffic leaving the lab or reaching the Proxmox host/real network.
- A VM appears on the wrong bridge, or a flow test that passed now fails.
- An intern is attacking something outside their scope, or anyone feels unsafe or unsure.

## Steps

1. **Cut:** `sudo proxmox/estop.sh cut all` (lab keeps running, network severed, memory preserved).
   For one suspect VM instead: `sudo proxmox/isolate-vm.sh <vmid>`.
   If a VM must not keep running: `estop.sh cut all --hard`.
2. **Tell** E0 → E0D → SPONSOR. Tell interns to stop and not to reboot anything.
3. **Preserve:** take a snapshot with RAM of affected VMs (`qm snapshot <id> INCIDENT_<date> --vmstate 1`); export
   firewall logs; copy `/var/log/northstar-ops.log`.
4. **Find and fix** the cause; write it below.
5. **Independent retest:** someone other than the fixer runs `host-isolation-check.sh` and the affected flow tests.
6. **Restore** (E0/E0D only): `estop.sh restore all`, or restore affected VMs from checkpoint (runbooks/08).

## Incident note (copy to `tests/evidence/incident-<date>.md`)

```
Date/time (UTC):        Detected by:            Stopped by / how:
What was seen:
Affected VMs/zones:
Evidence preserved (paths/snapshots):
Root cause:
Fix:                    Fixed by:
Retest by / result / evidence:
Resumed by / time:      Lessons / registry or runbook changes:
```
