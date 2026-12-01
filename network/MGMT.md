# Network MGMT

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| Bridge | vmbr60 |
| Subnet | 10.10.60.0/24 |
| Gateway | none |
| Firewall | none |
| Purpose | Firewall admin GUIs only, reached from MGMT-JUMP01 via Proxmox console. Never routed. |

| Host | Address |
|---|---|
| FW-EDGE01 | 10.10.60.1 |
| FW-INT01 | 10.10.60.2 |
| MGMT-JUMP01 | 10.10.60.10 |

**Flows touching this zone**: F24, F25
<!-- END GENERATED -->

## Notes, changes and test evidence (human-maintained)

| Date | Author | Change / test | Evidence |
|---|---|---|---|
