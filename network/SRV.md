# Network SRV

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| Bridge | vmbr30 |
| Subnet | 10.10.30.0/24 |
| Gateway | 10.10.30.1 |
| Firewall | INT |
| Purpose | Servers: DC, file server, legacy |

| Host | Address |
|---|---|
| FW-INT01 | 10.10.30.1 |
| CORP-DC01 | 10.10.30.10 |
| CORP-FS01 | 10.10.30.20 |
| CORP-LEGACY01 | 10.10.30.30 |

**Flows touching this zone**: F06, F07, F08, F10, F14, F17, G06, G02, G04
<!-- END GENERATED -->

## Notes, changes and test evidence (human-maintained)

| Date | Author | Change / test | Evidence |
|---|---|---|---|
