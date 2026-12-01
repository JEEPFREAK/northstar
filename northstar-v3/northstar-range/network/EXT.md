# Network EXT

<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->
| | |
|---|---|
| Bridge | vmbr10 |
| Subnet | 10.10.10.0/24 |
| Gateway | 10.10.10.1 |
| Firewall | EDGE |
| Purpose | Simulated Internet: enterprise Red team + Noisemaker |

| Host | Address |
|---|---|
| FW-EDGE01 | 10.10.10.1 |
| EXT-NOISE01 | 10.10.10.30 |
| EXT-RED01 | 10.10.10.21 |
| EXT-RED02 | 10.10.10.22 |

**Flows touching this zone**: F01, F02, F03, F21, F23, G01, G05, G03
<!-- END GENERATED -->

## Notes, changes and test evidence (human-maintained)

| Date | Author | Change / test | Evidence |
|---|---|---|---|
