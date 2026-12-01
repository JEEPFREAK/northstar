# Network SOC

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| Bridge | vmbr50 |
| Subnet | 10.10.50.0/24 |
| Gateway | 10.10.50.1 |
| Firewall | INT |
| Purpose | Wazuh + Blue team desktops |

| Host | Address |
|---|---|
| FW-INT01 | 10.10.50.1 |
| SOC-SIEM01 | 10.10.50.10 |
| SOC-BLUE01 | 10.10.50.21 |
| SOC-BLUE02 | 10.10.50.22 |

**Flows touching this zone**: F08, F09, F10, F11, F12, F13, F14, F15, F16, F18
<!-- END GENERATED -->

## Notes, changes and test evidence (human-maintained)

| Date | Author | Change / test | Evidence |
|---|---|---|---|
