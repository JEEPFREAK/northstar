# Network DMZ

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| Bridge | vmbr20 |
| Subnet | 10.10.20.0/24 |
| Gateway | 10.10.20.1 |
| Firewall | EDGE |
| Purpose | Public services: web, Minecraft, Jenkins |

| Host | Address |
|---|---|
| FW-EDGE01 | 10.10.20.1 |
| DMZ-WEB01 | 10.10.20.10 |
| DMZ-MC01 | 10.10.20.20 |
| DMZ-DEV01 | 10.10.20.30 |

**Flows touching this zone**: F01, F02, F03, F04, F05, F09, F16, F20, F22, G01, G05, G02
<!-- END GENERATED -->

## Notes, changes and test evidence (human-maintained)

| Date | Author | Change / test | Evidence |
|---|---|---|---|
